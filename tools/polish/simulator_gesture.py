"""Measure two simultaneous simulated fingers in a foreground Safari tab.

Requires AXe, the rotation XCTest target and the local device_server.py.
Example: python3 tools/polish/simulator_gesture.py iphone UDID Landscape
"""
import json
import math
import os
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
name, device, orientation = sys.argv[1:4]
run = f"{name}-{orientation.lower()}-{time.time_ns()}"
output = ROOT / "shots/polish/device" / (run + "-touch.json")

def read():
    return json.loads(output.read_text()) if output.exists() else {}

def wait_for(matches, seconds=15):
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        sample = read()
        if matches(sample):
            return sample
        time.sleep(.15)
    raise RuntimeError("Timed out waiting for foreground Safari touch telemetry")

def xctest(method):
    subprocess.run(["xcodebuild", "-quiet", "test-without-building", "-xctestrun",
                    os.environ["POLISH_ROTATION_TEST"], "-destination", "id=" + device,
                    "-parallel-testing-enabled", "NO", "-only-testing:RotateTests/Rotation/test" + method],
                   check=True, stdout=subprocess.DEVNULL)

def axe(args):
    cmd = [os.environ["POLISH_AXE"], *map(str, args), "--udid", device]
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode and args[0] == "tap":
        time.sleep(.5)
        result = subprocess.run(cmd, capture_output=True, text=True)
    return result

xctest(orientation)
url = (os.environ.get("POLISH_WEB", "http://127.0.0.1:8972") + "/measure.html?polish-qa&touch&notitle"
       "&server=off&weather=off&time=2026-12-02T12:15&gestures&measurement=" + run)
subprocess.run(["xcrun", "simctl", "openurl", device, url], check=True)
sample = wait_for(lambda s: s.get("visible") == "visible" and
                  ((s["frame"][0] > s["frame"][1]) == (orientation == "Landscape")), 140)
w, h = sample["frame"]
# AXe can report a portrait digitizer while Safari is landscape. Three known
# taps determine the transform, including rotation and the browser chrome.
x, y = int(min(w * .31, 265)), int(min(h * .55, 245))
raw = [(x,y),(x+34,y),(x,y+34)]
observed = []
for px, py in raw:
    previous = len(read()["events"])
    axe(["tap", "-x", px, "-y", py]).check_returncode()
    calibration = wait_for(lambda s: len(s.get("events",[])) > previous and s["events"][-1][0] == "touchend")
    observed.append(calibration["events"][-1][1:])
(ax,ay),(bx,by),(cx,cy) = observed
dx, dy, ex, ey = bx-ax, by-ay, cx-ax, cy-ay
det = dx*ey-dy*ex
if abs(det) < 100:
    raise RuntimeError("Safari did not receive three distinct calibration taps")
def raw_point(u,v):
    rx, ry = w*u-ax, h*v-ay
    screen_x = x+34*(rx*ey-ry*ex)/det
    screen_y = y+34*(dx*ry-dy*rx)/det
    if orientation == "Landscape":
        # AXe taps are oriented; its paired swipes reach the simulator's native
        # portrait digitizer. XCTest selected landscapeLeft. Translate the
        # oriented screen position back to that digitizer before the swipe.
        return [min(calibration["screenSize"])-screen_y, screen_x]
    return [screen_x, screen_y]
start = calibration["game"]
coords = raw_point(.17,.65) + raw_point(.56,.5) + raw_point(.17,.48) + raw_point(.68,.5)
flags = ["-x", "-y", "--x2", "--y2", "--end-x", "--end-y", "--end-x2", "--end-y2"]
args = ["gesture", "two-finger-swipe"]
for flag, value in zip(flags, coords):
    args.extend([flag, round(value)])
method = "AXe two-finger swipe"
if axe([*args, "--duration", 1]).returncode:
    if orientation != "Landscape":
        raise RuntimeError("Simulator refused the paired swipe")
    method = "XCTest game canvas pinch and rotate"
    xctest("TwoFingerLandscape")
time.sleep(1)
end = read()
game = end["game"]
distance = math.dist(start["xy"], game["xy"])
yaw = abs(math.remainder(game["yaw"] - start["yaw"], math.tau))
released = game["stick"] == 0
passed = end["peak"] >= 2 and distance > .10 and yaw > .02 and released
print(json.dumps(dict(device=name, orientation=orientation, viewport=[w,h], method=method,
                      peak=end["peak"], movement=round(distance,3), yaw=round(yaw,3),
                      released=released, passed=passed)), flush=True)
sys.exit(0 if passed else 1)
