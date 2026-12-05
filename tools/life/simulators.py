"""Run game-day views sequentially on two booted Apple simulators against the local test server."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import time
from urllib.parse import urlencode

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT/'shots/life/mobile'

def sim(*args):
    return subprocess.check_output(['xcrun', 'simctl', *args], text=True)


def check(device, kind, base, view):
    params = {'device': kind, 'at': ','.join(map(str, view['at'])), 'yaw': view['yaw'], 'time': view['time']}
    target = OUT/(kind+'.json')
    started = time.time()
    sim('openurl', device['udid'], base+'/mobile.html?'+urlencode(params))
    try:
        for _ in range(180):
            if target.is_file() and target.stat().st_mtime >= started:
                break
            time.sleep(1)
        else:
            raise RuntimeError(f'Simulator did not send a new measurement: {kind}')
        result = json.loads(target.read_text())
        if 'error' in result or result['components']['arenas']['venue'] != view['venue']:
            raise RuntimeError(str(result))
        sim('io',device['udid'],'screenshot','--type=jpeg',str(OUT/(kind+'.jpg')))
        result.update(deviceModel=device['name'],runtime=device['runtime'],indexPckSha256=hashlib.sha256((ROOT/'build/web/index.pck').read_bytes()).hexdigest())
        target.write_text(json.dumps(result,indent=2)+'\n')
        print(kind, device['name'], result['frames'], flush=True)
    finally:
        # Leave this local playtest page idle before measuring the next simulator.
        sim('openurl',device['udid'],base+'/finished')


if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--iphone',required=True,help='UDID of a booted iPhone')
    parser.add_argument('--ipad',required=True,help='UDID of a booted iPad')
    args=parser.parse_args()
    devices={d['udid']:{**d,'runtime':runtime} for runtime,group in json.loads(sim('list','devices','booted','-j'))['devices'].items() for d in group}
    OUT.mkdir(parents=True,exist_ok=True)
    base='http://127.0.0.1:18473'
    check(devices[args.iphone], 'iphone', base, {'at':[-1928,-327],'yaw':1.1,'time':'2026-12-06T12:35','venue':'browns'})
    check(devices[args.ipad], 'ipad', base, {'at':[-1181,614],'yaw':-2.05,'time':'2026-12-06T17:15','venue':'rocket'})
