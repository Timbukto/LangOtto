import sys, os
os.environ.setdefault("DISPLAY", ":0")
from Xlib import display, X
from PIL import Image

# usage: ximg.py WIN_ID OUT.png  — capture a window's pixels directly (works cross-desktop)
win_id = int(sys.argv[1], 0)
out = sys.argv[2]
d = display.Display()
win = d.create_resource_object("window", win_id)
g = win.get_geometry()
print("geo:", g.x, g.y, g.width, g.height, "depth:", g.depth)
raw = win.get_image(0, 0, g.width, g.height, X.ZPixmap, 0xffffffff)
print("img: depth:", raw.depth, "bytes:", len(raw.data))
img = Image.frombytes("RGBX", (g.width, g.height), raw.data)
img = img.convert("RGB")
img.save(out)
print("saved", out, img.size)
