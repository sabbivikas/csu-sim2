"""Regression tests with synthetic evidence isolated from the reviewer's captures."""
import contextlib
import io
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from PIL import Image

import measurements as qa


class Reports(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.pck = self.root / 'index.pck'
        self.pck.write_bytes(b'test only')
        self.sha = qa.digest(self.pck)
        self.out = self.root / 'measurements.json'
        self.out.write_text('previous report')
        self.base = self.root / ('1' * 32)
        self.retry = self.root / ('2' * 32)
        self.chrome = self.root / 'desktop'
        self.desktop_retry = self.root / 'desktop-rerun'
        self.profiles = qa.profiles()
        # Small highly compressible images. Identical bytes are fine for schema tests.
        for size in [(64, 32), (1280, 720)]:
            Image.new('RGB', size).save(self.root / f'{size[0]}.jpg')
        self.views = qa.read(qa.ROOT / 'tools/life/views.json')
        self.make_chrome(self.chrome, self.views)
        for device in qa.DEVICES:
            for scene in qa.SCENES:
                self.mobile(self.base, device, scene)

    def save(self, path, data):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(data))

    def event(self, profile):
        return next(g["id"] for g in qa.fixtures().values() if g["date"] == profile["time"][:10]
                    and g["venue"] == profile["venue"] and g["team"] == profile["team"])

    def make_chrome(self, folder, views):
        rows = []
        folder.mkdir()
        for view in views:
            shots = [{'name':s['shot']} for s in qa.steps(view) if 'shot' in s]
            row = {'name':view['name'], 'time':view['time'], 'errors':[], 'shots':shots}
            for shot in shots:
                os.link(self.root/'1280.jpg', folder / (shot['name']+'.jpg'))
            if view['name'] in qa.SCENES:
                p = self.profiles[view['name']]
                event = self.event(p)
                shots[-1]['components'] = {
                    'arenas':dict(room='seat',admitted=True,has_ticket=True,players=2,fans=5,event_id=event),
                    'event_streets':dict(venue=p['venue'],phase='arriving',event_id=event)}
                sample = dict(fps=60, renderedFps=58, frames=480, elapsedMs=8000, p95ms=18,
                              drawCalls=100, triangles=2000, engineFps=[58])
                row.update(fps1=sample, fps4=sample)
            rows.append(row)
        self.save(folder/'chrome.json', dict(started='fixture', chrome='test', cpu='test', ramGiB=8,
                                             pckSha256=self.sha, views=rows))

    def mobile(self, folder, device, scene, **changes):
        from urllib.parse import urlencode
        p = self.profiles[scene]
        seat = p['room'] == 'seat'
        arena = dict(room=p['room'], team=p['team'], venue=p['venue'], event_id=self.event(p),
                     admitted=seat, has_ticket=seat, action='gate', section='upper', players=4, fans=12)
        quality = dict(quality='auto', cap=0.68, scale=0.68, lod=6, shadows=False, phone=True,
                       camera_far=650, stream_radius=130, msaa=0)
        row = dict(device=device, view=scene, run=folder.name, indexPckSha256=self.sha, deviceModel=device,
                   runtime='com.apple.CoreSimulator.SimRuntime.iOS-26-5', userAgent='Safari', touchPoints=5,
                   query=urlencode({k:p[k] for k in ('at','yaw','time')})+'&server=off&notitle=&life-inspect=',
                   viewport=[32,16], canvas=dict(width=32,height=16,cssWidth=32,cssHeight=16,
                     devicePixelRatio=2,viewport=[1440,720],drawingBuffer=[32,16]),
                   quality=quality, qualityBefore=quality, components={'arenas':arena},
                   frames=dict(fps=60, count=240, elapsedMs=4000, p95ms=18), drawCalls=40,
                   engine=dict(firstFrame=100, lastFrame=310, drawn=210, elapsedUs=4200000),
                   renderedFps=50, engineStats={'p95_ms':23,'draw_calls':40,'primitives':2000})
        if seat:
            row.update(ticket=dict(event=arena['event_id'],section='upper',completedBefore=0,completedAfter=2),
                       steps=[{'checkpoint':s['shot']} for s in p['steps'] if 'shot' in s])
        row.update(changes)
        path = folder/device/(scene+'.json')
        self.save(path,row)
        if not path.with_suffix('.jpg').exists():
            os.link(self.root/'64.jpg', path.with_suffix('.jpg'))
        return path

    def generate(self, *args):
        argv = ['measurements.py','--pck',str(self.pck),'--chrome',str(self.chrome),'--mobile-run',str(self.base),
                '--output',str(self.out),*map(str,args)]
        with patch.object(sys,'argv',argv), contextlib.redirect_stdout(io.StringIO()):
            qa.main()
        return qa.read(self.out)

    def test_ui_retries_and_all_metrics(self):
        original = self.mobile(self.base,'iphone','browns_inside',error='ticket scan timed out')
        failed = qa.read(original)
        del failed['frames']
        self.save(original,failed)
        self.mobile(self.retry,'iphone','browns_inside')
        source = self.chrome/'chrome.json'
        initial = qa.read(source)
        initial['views'][-1]['error'] = 'button timed out'
        self.save(source,initial)
        self.make_chrome(self.desktop_retry, self.views[-1:])
        result = self.generate('--mobile-run',self.retry,'--chrome',self.desktop_retry)
        self.assertEqual(len(result['simulators']),14)
        row = next(r for r in result['simulators'] if r['device']=='iphone' and r['view']=='browns_inside')
        self.assertEqual([a['status'] for a in row['attempts']],['failed','selected'])
        self.assertEqual([row['rafFps'],row['renderedFps'],row['rafP95Ms'],row['engineRollingP95Ms']], [60,50,18,23])
        self.assertEqual(row['screenPixels'],[64,32])
        self.assertEqual(row['canvas']['viewport'],[1440,720])
        self.assertEqual(row['qualityBefore'],row['quality'])
        self.assertEqual([a['status'] for a in result['chromeAttempts'][self.views[-1]['name']]],['failed','selected'])

    def test_incompatible_supplements(self):
        for field, change in [
            ('PCK',{'indexPckSha256':'another'}), ('device',{'deviceModel':'iphone test 2'}),
            ('duration',{'frames':dict(fps=60,count=480,elapsedMs=8000,p95ms=18),
                         'engine':dict(firstFrame=100,lastFrame=510,drawn=410,elapsedUs=8200000)}),
            ('viewport',{'viewport':[35,16]}), ('drawn delta',{'renderedFps':73}),
            ('background',{'backgrounded':True}), ('floor',{'fpsGate':{'passed':False,'minimum':60}})]:
            with self.subTest(field=field):
                self.mobile(self.retry,'iphone','browns_inside',**change)
                with self.assertRaises(ValueError):
                    qa.mobile_matrix([self.base,self.retry], self.sha,None)
        path = self.mobile(self.retry,'iphone','browns_inside')
        row = qa.read(path)
        row['quality']['lod'] = 9
        self.save(path,row)
        with self.assertRaisesRegex(ValueError,'quality'):
            qa.mobile_matrix([self.base,self.retry],self.sha,None)

    def test_incomplete_is_atomic(self):
        path = self.base/'ipad/rocket_inside.json'
        path.unlink()
        with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
            self.generate()
        self.assertEqual(self.out.read_text(),'previous report')

    def test_first_valid_sample_wins(self):
        self.mobile(self.retry,'iphone','browns_outside',renderedFps=55,
                    engine=dict(firstFrame=100,lastFrame=331,drawn=231,elapsedUs=4200000))
        rows = qa.mobile_matrix([self.base,self.retry], self.sha,4)
        self.assertEqual(rows[0]['renderedFps'],50)
        self.assertEqual(rows[0]['attempts'][1]['status'],'alsoPassed')

    def test_device_runs_can_be_sequential(self):
        for scene in qa.SCENES:
            self.mobile(self.retry,'ipad',scene)
        # An iPhone-only run followed by an iPad-only run is one attempt per row.
        import shutil
        shutil.rmtree(self.base/'ipad')
        rows = qa.mobile_matrix([self.base,self.retry],self.sha,4)
        self.assertTrue(all(len(r['attempts'])==1 for r in rows))

    def test_settled_sample_history_and_navigation_sidecars(self):
        for path in self.base.glob('*/*.json'):
            row = qa.read(path)
            row['frames'].update(count=480, elapsedMs=8000)
            row['engine'].update(lastFrame=510, drawn=410, elapsedUs=8200000)
            row['engineStats'].update(chunks=20,fetched_bytes=600000)
            sample = dict(stable=True, elapsedMs=8000, renderedFps=50, rafFps=60, p95ms=18,
                          settled=dict(chunks=20,fetchedBytes=600000,waitMs=2500))
            row['samples'] = [{**sample,'stable':False},sample]
            self.save(path,row)
        self.save(self.base/'iphone/rocket_inside.next.json',{'url':'/finished'})
        self.save(self.base/'iphone/rocket_inside.finished.json',{'done':True})
        report = self.generate('--mobile-seconds',8,'--require-settled')
        self.assertEqual(len(report['simulators']),14)
        self.assertEqual(len(report['simulators'][0]['samples']),2)
        row['samples'][-1]['stable'] = False
        self.save(path,row)
        with self.assertRaisesRegex(ValueError,'stable interval'):
            qa.mobile_matrix([self.base],self.sha,8,True)

    def test_missing_chrome_throttle_and_screenshot(self):
        file = self.chrome/'chrome.json'
        record = qa.read(file)
        first = record['views'][0]
        sample = first.pop('fps4')
        self.save(file, record)
        with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
            self.generate()
        first['fps4'] = sample
        self.save(file, record)
        (self.chrome/(first['shots'][0]['name']+'.jpg')).unlink()
        with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
            self.generate()
        self.assertEqual(self.out.read_text(),'previous report')


if __name__ == '__main__':
    unittest.main()
