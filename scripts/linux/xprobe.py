import os
os.environ.setdefault("DISPLAY", ":0")
from Xlib import display, X
d = display.Display()
root = d.screen().root
def walk(win, depth=0):
    try:
        name = win.get_wm_name() or ""
    except Exception as e:
        name = f"<err {e}>"
    try:
        g = win.get_geometry()
        geo = f"x={g.x} y={g.y} w={g.width} h={g.height}"
    except Exception:
        geo = "?"
    if name or depth < 2:
        print("  "*depth + f"{win.id:#x} {name!r} {geo}")
    try:
        kids = win.query_tree().children
    except Exception:
        kids = []
    for k in kids:
        walk(k, depth+1)
walk(root)
