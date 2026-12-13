# Gebruik: python tool/icoon_hoeken.py <bron.png> build/icoon_vol.png
#          python tool/icoon_maken.py build/icoon_vol.png
# Schrijft assets/app_icon.png, de Android-mipmaps en web/icons + favicon.
# Alle app-icoontjes uit het (hoek-gevulde) bronbeeld van 1024 px.
import sys
from PIL import Image, ImageDraw, ImageFilter
vol = Image.open(sys.argv[1]).convert('RGB'); W = vol.size[0]
# Kleur net binnen de rand (de randen zelf zijn lichter: vignet).
IN = 70 * W // 1024
def gem(pnt):
    cs = [vol.getpixel(q) for q in pnt]; return tuple(sum(c[i] for c in cs) // len(cs) for i in range(3))
BOVEN = gem([(x, IN) for x in range(IN, W - IN, 4)])
ONDER = gem([(x, W - 1 - IN) for x in range(IN, W - IN, 4)])
L = [tuple(int(BOVEN[i] + (ONDER[i] - BOVEN[i]) * y / (W - 1)) for i in range(3)) for y in range(W)]; Rk = L

def achtergrond():
    bg = Image.new('RGB', (W, W)); p = bg.load()
    for y in range(W):
        for x in range(W):
            t = x / (W - 1)
            p[x, y] = tuple(int(L[y][i] * (1 - t) + Rk[y][i] * t) for i in range(3))
    return bg.filter(ImageFilter.GaussianBlur(8))
BG = achtergrond()

# De tekening (kaart, tee, bal) zonder de groene ondergrond: lichte pixels,
# met sluiten zodat de donkere lijnen in de kaart en de rand om de bal meedoen.
helder = vol.convert('L').point(lambda v: 255 if v > 75 else 0)
TEKENING = helder.filter(ImageFilter.MaxFilter(31)).filter(ImageFilter.MinFilter(25)).filter(ImageFilter.GaussianBlur(1.5))

def ingepakt(schaal):
    """Tekening verkleind op een egaal verloop: voor maskers (adaptive, maskable)."""
    s = int(W * schaal)
    klein = vol.resize((s, s), Image.LANCZOS); m = TEKENING.resize((s, s), Image.LANCZOS)
    uit = BG.copy(); o = (W - s) // 2; uit.paste(klein, (o, o), m); return uit

def zet(img, maat, pad): img.resize((maat, maat), Image.LANCZOS).save(pad, optimize=True); print(pad, maat)

vol.save('assets/app_icon.png', optimize=True)
res = 'android/app/src/main/res'
for d, m in (('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)):
    zet(vol, m, f'{res}/mipmap-{d}/ic_launcher.png')
fg = ingepakt(0.66)
for d, m in (('mdpi', 108), ('hdpi', 162), ('xhdpi', 216), ('xxhdpi', 324), ('xxxhdpi', 432)):
    zet(fg, m, f'{res}/mipmap-{d}/ic_launcher_foreground.png')
zet(vol, 192, 'web/icons/Icon-192.png'); zet(vol, 512, 'web/icons/Icon-512.png')
zet(vol, 180, 'web/icons/Icon-apple-180.png'); zet(vol, 48, 'web/favicon.png')
mk = ingepakt(0.74)
zet(mk, 192, 'web/icons/Icon-maskable-192.png'); zet(mk, 512, 'web/icons/Icon-maskable-512.png')
gem = [sum(c[i] for c in L + Rk) // (2 * W) for i in range(3)]
print('achtergrond #%02X%02X%02X' % tuple(gem))

