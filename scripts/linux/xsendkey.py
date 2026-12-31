import sys, time, os
os.environ.setdefault("DISPLAY", ":0")
from Xlib import display, X, XK, protocol

# usage: xsendkey.py WIN_ID KEYSYM_NAME COUNT
win_id = int(sys.argv[1], 0)
name = sys.argv[2]
count = int(sys.argv[3]) if len(sys.argv) > 3 else 1
keysym = XK.string_to_keysym(name)
d = display.Display()
win = d.create_resource_object("window", win_id)
root = d.screen().root
codes = list(d.keysym_to_keycodes(keysym))
kc = codes[0][0]
print(f"key {name} keysym={keysym} keycode={kc} x{count}")
mask = X.KeyPressMask | X.KeyReleaseMask
for _ in range(count):
    ev = protocol.event.KeyPress(window=win, root=root, child=win, root_x=0, root_y=0,
                                 event_x=0, event_y=0, time=X.CurrentTime, state=0, same_screen=1, detail=kc)
    win.send_event(ev, propagate=False, event_mask=mask); d.sync(); time.sleep(0.12)
    ev = protocol.event.KeyRelease(window=win, root=root, child=win, root_x=0, root_y=0,
                                   event_x=0, event_y=0, time=X.CurrentTime, state=0, same_screen=1, detail=kc)
    win.send_event(ev, propagate=False, event_mask=mask); d.sync(); time.sleep(0.25)
print("sent")
time.sleep(1.0)
