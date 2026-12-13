# Vul de hoeken buiten de afgeronde rand (straal ~222 px bij 1024) met het
# groen er net binnen: elk hoekpixel krijgt de kleur van het punt op dezelfde
# straal, iets binnen de rand.
import sys, math
from PIL import Image, ImageDraw, ImageFilter
src, dst = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGB'); W, H = im.size
R = 240 * W / 1024      # iets ruimer dan de echte straal: ook de rand mee
binnen = R - 28 * W / 1024
bron = im.filter(ImageFilter.GaussianBlur(4)); bp = bron.load(); px = im.load()
for cx, cy, sx, sy in ((R, R, -1, -1), (W-1-R, R, 1, -1), (R, H-1-R, -1, 1), (W-1-R, H-1-R, 1, 1)):
    for y in range(int(cy) - int(R) - 1, int(cy) + 1) if sy < 0 else range(int(cy), int(cy) + int(R) + 2):
        for x in range(int(cx) - int(R) - 1, int(cx) + 1) if sx < 0 else range(int(cx), int(cx) + int(R) + 2):
            if not (0 <= x < W and 0 <= y < H): continue
            dx, dy = x - cx, y - cy; d = math.hypot(dx, dy)
            if dx * sx <= 0 or dy * sy <= 0 or d <= R: continue
            qx, qy = cx + dx * binnen / d, cy + dy * binnen / d
            px[x, y] = bp[int(qx), int(qy)]
# Naad iets zachter.
m = Image.new('L', (W, H), 255); ImageDraw.Draw(m).rounded_rectangle((0, 0, W-1, H-1), radius=int(R), fill=0)
m = m.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(4))
im = Image.composite(im.filter(ImageFilter.GaussianBlur(5)), im, m)
im.save(dst); print('klaar')
