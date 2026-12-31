import sys, time, os
os.environ.setdefault("DISPLAY", ":0")
from Xlib import display, X, protocol

# usage: xsend.py WIN_ID MODE RX1 RY1 [RX2 RY2] [STEPS]
#   click: press+release at (RX1,RY1)
#   drag:  press at (RX1,RY1), motion steps to (RX2,RY2), release
#   wheel: RX2 slot = button (4=up,5=down), RY2 slot = count
win_id = int(sys.argv[1], 0)
mode = sys.argv[2]
rx1, ry1 = float(sys.argv[3]), float(sys.argv[4])
rx2 = float(sys.argv[5]) if len(sys.argv) > 5 else rx1
ry2 = float(sys.argv[6]) if len(sys.argv) > 6 else ry1
steps = int(sys.argv[7]) if len(sys.argv) > 7 else 24

d = display.Display()
root = d.screen().root
win = d.create_resource_object("window", win_id)
g = win.get_geometry()
mask = X.ButtonPressMask | X.ButtonReleaseMask | X.ButtonMotionMask | X.PointerMotionMask

def send(ev):
    win.send_event(ev, propagate=False, event_mask=mask)
    d.sync()

def motion(rx, ry, state):
    ex, ey = int(rx * g.width), int(ry * g.height)
    ev = protocol.event.MotionNotify(
        window=win, root=root, child=win,
        root_x=g.x + ex, root_y=g.y + ey, event_x=ex, event_y=ey,
        time=X.CurrentTime, state=state, same_screen=1, detail=0)
    send(ev)

print(f"{mode} win={win_id:#x} geo=({g.x},{g.y},{g.width}x{g.height}) ({rx1},{ry1})->({rx2},{ry2})")
if mode == "wheel":
    btn = int(rx2); count = int(ry2) if len(sys.argv) > 6 else 5
    ex, ey = int(rx1 * g.width), int(ry1 * g.height)
    motion(rx1, ry1, 0)
    time.sleep(0.35)
    for _ in range(count):
        ev = protocol.event.ButtonPress(window=win, root=root, child=win, root_x=g.x+ex, root_y=g.y+ey,
                                        event_x=ex, event_y=ey, time=X.CurrentTime, state=0, same_screen=1, detail=btn)
        send(ev); time.sleep(0.08)
        ev = protocol.event.ButtonRelease(window=win, root=root, child=win, root_x=g.x+ex, root_y=g.y+ey,
                                          event_x=ex, event_y=ey, time=X.CurrentTime, state=0, same_screen=1, detail=btn)
        send(ev); time.sleep(0.15)
    print("wheel sent")
    time.sleep(1.0)
    sys.exit(0)

# hover move (no button), like Windows worker
motion(rx1, ry1, 0)
time.sleep(0.25)
# press
ex, ey = int(rx1 * g.width), int(ry1 * g.height)
evp = protocol.event.ButtonPress(window=win, root=root, child=win, root_x=g.x+ex, root_y=g.y+ey,
                                 event_x=ex, event_y=ey, time=X.CurrentTime, state=0, same_screen=1, detail=1)
send(evp)
time.sleep(0.2)
if mode == "drag":
    for i in range(1, steps + 1):
        mx = rx1 + (rx2 - rx1) * i / steps
        my = ry1 + (ry2 - ry1) * i / steps
        motion(mx, my, 0x100)
        time.sleep(0.035)
    time.sleep(0.2)
    ex, ey = int(rx2 * g.width), int(ry2 * g.height)
else:
    time.sleep(0.1)
evr = protocol.event.ButtonRelease(window=win, root=root, child=win, root_x=g.x+ex, root_y=g.y+ey,
                                   event_x=ex, event_y=ey, time=X.CurrentTime, state=0x100, same_screen=1, detail=1)
send(evr)
print("sent")
time.sleep(1.5)
