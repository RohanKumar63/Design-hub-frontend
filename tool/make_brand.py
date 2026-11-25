"""Builds the Flaunze wordmark, light wordmark, app icons and splash GIF
from the two source PNGs (white background, no alpha).

usage (from the repo root, needs Pillow + numpy):
  python tool/make_brand.py <wordmark.png> <emblem.png> . <preview-dir>

Writes assets/images/logo_flaunze(.png|_light.png), splash_flaunze.gif,
every Android mipmap icon and every iOS AppIcon size.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

WORD_SRC, EMB_SRC, REPO, PREV = sys.argv[1:5]
os.makedirs(PREV, exist_ok=True)

TEXT = np.array([20, 45, 32.0])
GLOBE = np.array([247, 225, 191.0])
THREAD = np.array([231, 115, 115.0])
NEEDLE = np.array([193, 185, 167.0])
PIN = np.array([134, 46, 43.0])
LIGHT_TEXT = np.array([248, 244, 234.0])  # as the old light wordmark
SPLASH_BG = (0xFE, 0xFC, 0xFF)
ICON_BG = (0xFC, 0xFA, 0xF3)


def unmix_white(rgb, a):
    """Colour that, composited at alpha a over white, gives rgb."""
    a3 = np.clip(a, 1e-3, 1)[..., None]
    return np.clip((rgb - (1 - a3) * 255) / a3, 0, 255)


# ------------------------------------------------------------------ wordmark
src = np.asarray(Image.open(WORD_SRC).convert("RGB")).astype(float)
diff = (255 - src).max(axis=2)
ys, xs = np.where(diff > 12)
pad = 6
x0, x1, y0, y1 = xs.min() - pad, xs.max() + pad + 1, ys.min() - pad, ys.max() + pad + 1
rgb = src[y0:y1, x0:x1]
diff = diff[y0:y1, x0:x1]
H, W = diff.shape

# Globe disc (pale fill plus its soft ring): fully opaque.
gm = np.linalg.norm(rgb - GLOBE, axis=2) < 25
# drop stray pale pixels: keep only solid areas
gm = np.asarray(Image.fromarray((gm * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(7))) > 0
gy, gx = np.where(gm)
cx, cy = (gx.min() + gx.max()) / 2, (gy.min() + gy.max()) / 2
r = max(gx.max() - gx.min(), gy.max() - gy.min()) / 2 + 3
print("globe", cx, cy, r)
yy, xx = np.mgrid[0:H, 0:W]
dist = np.hypot(xx - cx, yy - cy)
disc = np.clip(r + 1 - dist, 0, 1)  # 1 inside, soft 1px edge

alpha = np.maximum(np.clip(diff / 50.0, 0, 1), disc * np.clip(diff / 8.0, 0, 1))
alpha[dist < r - 2] = 1.0
color = unmix_white(rgb, alpha)

word = np.dstack([color, alpha * 255]).astype(np.uint8)
Image.fromarray(word, "RGBA").save(os.path.join(REPO, "assets/images/logo_flaunze.png"), optimize=True)
print("wordmark", W, H)

# Light version: the dark text turns cream, everything else stays.
def nearest(c):
    pal = np.stack([TEXT, GLOBE, THREAD, NEEDLE, PIN])
    d = np.linalg.norm(c[..., None, :] - pal[None, None], axis=3)
    return d.argmin(axis=2), d.min(axis=2)

near, nd = nearest(color)
is_text = (near == 0) & (alpha > 0.02)
light = color.copy()
light[is_text] = LIGHT_TEXT
lw = np.dstack([light, alpha * 255]).astype(np.uint8)
Image.fromarray(lw, "RGBA").save(os.path.join(REPO, "assets/images/logo_flaunze_light.png"), optimize=True)

# Preview both.
pv = Image.new("RGBA", (W, H * 2), (245, 243, 239, 255))
pv.alpha_composite(Image.fromarray(word, "RGBA"), (0, 0))
dark = Image.new("RGBA", (W, H), (40, 40, 40, 255))
dark.alpha_composite(Image.fromarray(lw, "RGBA"))
pv.alpha_composite(dark, (0, H))
pv.save(os.path.join(PREV, "new_wordmarks.png"))

# Layers for the animation: needle, pin, rest.
needle_m = (near == 3) & (alpha > 0.02)  # index 3 = NEEDLE
solid = (np.linalg.norm(color - NEEDLE, axis=2) < 20) & (alpha > 0.95)
cols = np.where(solid.sum(axis=0) > 40)[0]  # the needle is a tall column
rows = np.where(solid[:, cols.min():cols.max() + 1].any(axis=1))[0]
nb = (cols.min() - 4, cols.max() + 5, rows.min() - 4, rows.max() + 5)
print("needle box", nb)
needle_m &= (xx >= nb[0]) & (xx < nb[1]) & (yy >= nb[2]) & (yy < nb[3])
pin_m = (near == 4) & (alpha > 0.02) & (yy < cy)
# the pin's white hole sits inside the pin: keep it with the pin layer
pin_m = np.asarray(Image.fromarray((pin_m * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))) > 0
pin_m &= ~(near == 2)  # never steal the thread
pin_m &= yy < cy - r * 0.2
# inside the pin's box, everything that is not globe or thread is the pin
# (its edge and the rim of its hole)
pb = Image.fromarray((pin_m * 255).astype(np.uint8)).getbbox()
inbox = (xx >= pb[0] - 2) & (xx < pb[2] + 2) & (yy >= pb[1] - 2) & (yy < pb[3] + 2)
pin_m |= (inbox & (alpha > 0.0) & (dist > r + 0.5)) | (inbox & (near == 4))

def layer(mask):
    out = word.copy()
    out[..., 3] = (out[..., 3] * mask).astype(np.uint8)
    return Image.fromarray(out, "RGBA")

L_needle = layer(needle_m)
L_pin = layer(pin_m)
L_rest = layer(~needle_m & ~pin_m)
pin_box = Image.fromarray((pin_m * 255).astype(np.uint8)).getbbox()

# ------------------------------------------------------------------ splash GIF
GW, GH = 540, 960
LOGO_W = 440
s = LOGO_W / W
LH = round(H * s)
def sc(im):
    return im.resize((LOGO_W, LH), Image.LANCZOS)
needle_s, pin_s, rest_s = sc(L_needle), sc(L_pin), sc(L_rest)
ox, oy = (GW - LOGO_W) // 2, (GH - LH) // 2

def ease_out(t):
    return 1 - (1 - t) ** 3
def ease_io(t):
    return 3 * t * t - 2 * t * t * t
def clamp01(t):
    return max(0.0, min(1.0, t))
def with_alpha(im, k):
    if k >= 1:
        return im
    a = np.asarray(im).copy()
    a[..., 3] = (a[..., 3] * k).astype(np.uint8)
    return Image.fromarray(a, "RGBA")

N = 72
frames = []
edge = 36  # soft wipe edge, px
xs_line = np.arange(LOGO_W)[None, :]
for f in range(N):
    fr = Image.new("RGBA", (GW, GH), SPLASH_BG + (255,))
    # 1. needle drops in (frames 0-12)
    t = clamp01(f / 12)
    if t > 0:
        dy = round(-70 * (1 - ease_out(t)))
        fr.alpha_composite(with_alpha(needle_s, ease_out(t)), (ox, oy + dy))
    # 2. the word is stitched in left to right (frames 8-46)
    t = clamp01((f - 8) / 38)
    if t > 0:
        front = -edge + (LOGO_W + 2 * edge) * ease_io(t)
        k = np.clip((front - xs_line) / edge, 0, 1)
        a = np.asarray(rest_s).copy()
        a[..., 3] = (a[..., 3] * k).astype(np.uint8)
        fr.alpha_composite(Image.fromarray(a, "RGBA"), (ox, oy))
    # 3. the pin drops onto the globe with a small bounce (frames 44-58)
    t = clamp01((f - 44) / 14)
    if t > 0:
        # overshoot bounce
        b = 1 - math.cos(t * math.pi * 1.5) * math.exp(-4 * t)
        dy = round(-60 * (1 - b))
        fr.alpha_composite(with_alpha(pin_s, clamp01(t * 2.5)), (ox, oy + dy))
    # needle drawn over the thread at the end too
    if f >= 12:
        fr.alpha_composite(needle_s, (ox, oy))
    frames.append(fr.convert("RGB"))

# one shared palette from the final frame, so nothing flickers
pal = frames[-1].quantize(colors=255, method=Image.Quantize.MEDIANCUT)
qs = [fr.quantize(palette=pal, dither=Image.Dither.NONE) for fr in frames]
durs = [30] * N
gif_path = os.path.join(REPO, "assets/images/splash_flaunze.gif")
# no `loop` → no NETSCAPE block → plays once and holds the last frame
qs[0].save(gif_path, save_all=True, append_images=qs[1:], duration=durs, optimize=False, disposal=1)
with open(gif_path, "rb") as fh:
    print("gif bytes", os.path.getsize(gif_path), "NETSCAPE" in fh.read().decode("latin1"))
strip = Image.new("RGB", (270 * 6, 480), "white")
for k, i in enumerate([0, 8, 20, 34, 50, 71]):
    strip.paste(frames[i].resize((270, 480)), (270 * k, 0))
strip.save(os.path.join(PREV, "new_gif_frames.png"))

# ------------------------------------------------------------------ emblem / icons
e = np.asarray(Image.open(EMB_SRC).convert("RGB")).astype(float)
lum = e.mean(axis=2)
dy_, dx_ = np.where(lum < 90)  # the dark outline ring and figure
ecx = (dx_.min() + dx_.max()) / 2
ecy = (dy_.min() + dy_.max()) / 2
er = max(dx_.max() - dx_.min(), dy_.max() - dy_.min()) / 2 + 0.5
print("emblem centre", ecx, ecy, "r", er)
SS = 4  # supersampled circle mask
size = int(math.ceil(er * 2)) + 4
left, top = int(round(ecx - size / 2)), int(round(ecy - size / 2))
crop = Image.open(EMB_SRC).convert("RGB").crop((left, top, left + size, top + size))
mask = Image.new("L", (size * SS, size * SS), 0)
from PIL import ImageDraw
c = (ecx - left) * SS, (ecy - top) * SS
ImageDraw.Draw(mask).ellipse((c[0] - er * SS, c[1] - er * SS, c[0] + er * SS, c[1] + er * SS), fill=255)
mask = mask.resize((size, size), Image.LANCZOS)
emblem = crop.convert("RGBA")
emblem.putalpha(mask)
emblem.save(os.path.join(PREV, "emblem_cut.png"))

def emblem_on(canvas, frac, bg=None):
    im = Image.new("RGBA", (canvas, canvas), (bg + (255,)) if bg else (0, 0, 0, 0))
    d = round(canvas * frac)
    em = emblem.resize((d, d), Image.LANCZOS)
    im.alpha_composite(em, ((canvas - d) // 2, (canvas - d) // 2))
    return im

res = os.path.join(REPO, "android/app/src/main/res")
for dpi, legacy, fg in [("mdpi", 48, 108), ("hdpi", 72, 162), ("xhdpi", 96, 216), ("xxhdpi", 144, 324), ("xxxhdpi", 192, 432)]:
    d = os.path.join(res, f"mipmap-{dpi}")
    emblem_on(legacy, 0.96).save(os.path.join(d, "ic_launcher.png"), optimize=True)
    emblem_on(legacy, 0.96).save(os.path.join(d, "ic_launcher_round.png"), optimize=True)
    # adaptive foreground: emblem at 61 % (inside the 66 % safe zone)
    emblem_on(fg, 0.61).save(os.path.join(d, "ic_launcher_foreground.png"), optimize=True)

ios = os.path.join(REPO, "ios/Runner/Assets.xcassets/AppIcon.appiconset")
for fn in os.listdir(ios):
    if not fn.endswith(".png"):
        continue
    n = Image.open(os.path.join(ios, fn)).size[0]
    # iOS icons are opaque squares: emblem on cream
    emblem_on(n, 0.92, ICON_BG).convert("RGB").save(os.path.join(ios, fn), optimize=True)

pv = Image.new("RGB", (192 * 3 + 40, 220), (90, 90, 90))
pv.paste(emblem_on(192, 0.96, None).convert("RGBA"), (0, 10), emblem_on(192, 0.96))
fgp = Image.new("RGBA", (432, 432), ICON_BG + (255,))
fgp.alpha_composite(Image.open(os.path.join(res, "mipmap-xxxhdpi/ic_launcher_foreground.png")))
pv.paste(fgp.resize((192, 192)), (212, 10))
pv.paste(Image.open(os.path.join(ios, "Icon-App-1024x1024@1x.png")).resize((192, 192)), (424, 10))
pv.save(os.path.join(PREV, "new_icons.png"))
print("done")
