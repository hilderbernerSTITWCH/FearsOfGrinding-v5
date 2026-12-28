"""Setzt aus den Renderings (tools/make_art.gd) und gezeichneten Formen die Bilder in assets/art/ zusammen."""
import math, random, sys
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps

SRC = sys.argv[1] if len(sys.argv) > 1 else "/tmp/art"
OUT = sys.argv[2] if len(sys.argv) > 2 else "assets/art"
W, H = 512, 676
rng = random.Random(1922)


def noise(img, amount):
    n = Image.effect_noise(img.size, 48).convert("RGB")
    return Image.blend(img, ImageChops.overlay(img, n), amount)


def vignette(img, strength=0.75):
    m = Image.radial_gradient("L").resize(img.size)
    m = m.point(lambda v: int(min(255, max(0, v - 90) * 1.7 * strength)))
    return Image.composite(Image.new("RGB", img.size, (0, 0, 0)), img, m)


def band(img, top=(8, 6, 6), line=(190, 160, 90)):
    """Dunkler Streifen unten für die Beschriftung, dünner Rahmen ringsum."""
    w, h = img.size
    grad = Image.new("L", (1, h), 0)
    for y in range(h):
        k = (y / h - 0.70) / 0.09
        grad.putpixel((0, y), int(255 * min(1, max(0, k))))
    img = Image.composite(Image.new("RGB", img.size, top), img, grad.resize(img.size))
    d = ImageDraw.Draw(img)
    d.rectangle([14, 14, w - 15, h - 15], outline=line, width=4)
    d.rectangle([24, 24, w - 25, h - 25], outline=line, width=1)
    return img


def paper(img):
    """Abgenutztes Papier: Flecken, Knicke, matte Farben."""
    img = ImageEnhance.Color(img).enhance(0.86)
    img = noise(img, 0.14)
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(14):
        x, y, r = rng.randint(0, img.width), rng.randint(0, img.height), rng.randint(4, 30)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(60, 40, 20, rng.randint(8, 26)))
    y = img.height // 2 + rng.randint(-60, 60)
    d.line([0, y, img.width, y + rng.randint(-8, 8)], fill=(255, 245, 220, 30), width=2)
    return img


def crop_fit(name, box):
    img = Image.open(f"{SRC}/{name}.png").convert("RGB")
    w, h = img.size
    img = img.crop((int(box[0] * w), int(box[1] * h), int(box[2] * w), int(box[3] * h)))
    return ImageOps.fit(img, (W, H), Image.LANCZOS)


def save(img, name):
    img.convert("RGB").save(f"{OUT}/{name}.jpg", quality=88)


def sparks(img, col, n, rmax=3, seed=3):
    r = random.Random(seed)
    layer = Image.new("RGB", img.size, (0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(n):
        x, y, s = r.randint(0, img.width), r.randint(0, int(img.height * 0.75)), r.uniform(0.6, rmax)
        d.ellipse([x - s, y - s, x + s, y + s], fill=col)
    img = ImageChops.screen(img, layer.filter(ImageFilter.GaussianBlur(3)))
    return ImageChops.screen(img, layer)


def glow(img, xy, r, col):
    layer = Image.new("RGB", img.size, (0, 0, 0))
    ImageDraw.Draw(layer).ellipse([xy[0] - r, xy[1] - r, xy[0] + r, xy[1] + r], fill=col)
    return ImageChops.screen(img, layer.filter(ImageFilter.GaussianBlur(r * 0.55)))


def behind(img, backdrop, thresh=26):
    """Legt einen Hintergrund hinter die Figur (fast schwarzer Renderhintergrund wird ersetzt)."""
    bg = img.getpixel((4, 4))
    diff = ImageChops.difference(img, Image.new("RGB", img.size, bg)).convert("L")
    mask = diff.point(lambda v: 255 if v > thresh else int(v * 255 / thresh)).filter(ImageFilter.GaussianBlur(0.8))
    return Image.composite(img, backdrop, mask)


# ---------------------------------------------------------------- Familienfotos (Sepia)
for i in range(6):
    g = Image.open(f"{SRC}/foto{i}.png").convert("L")
    w, h = g.size
    g = g.crop((int(w * 0.16), int(h * 0.04), int(w * 0.84), int(h * 0.74)))
    g = ImageOps.fit(g, (384, 480), Image.LANCZOS)
    g = ImageEnhance.Contrast(g).enhance(1.18).filter(ImageFilter.GaussianBlur(0.9))
    img = ImageOps.colorize(g, black=(28, 18, 10), white=(226, 206, 168), mid=(128, 104, 76))
    img = vignette(noise(img, 0.3), 0.9)
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(7):
        x = rng.randint(0, 384)
        d.line([x, rng.randint(0, 200), x + rng.randint(-12, 12), rng.randint(250, 480)], fill=(240, 225, 190, rng.randint(20, 60)), width=1)
    if i in (1, 4):  # ausgekratzte Augen
        for _ in range(130):
            x, y = 192 + rng.randint(-46, 46), 189 + rng.randint(-9, 9)
            d.line([x, y, x + rng.randint(-14, 14), y + rng.randint(-8, 8)], fill=(235, 220, 185, 190), width=1)
    d.rectangle([0, 0, 383, 479], outline=(214, 196, 158), width=14)
    save(img, f"foto{i}")

# ---------------------------------------------------------------- Ladenplakate
# Feuerdämon
img = crop_fit("m_daemon", (0.0, 0.03, 0.84, 0.86))
back = Image.new("RGB", (W, H), (20, 2, 0))
back = glow(back, (260, 520), 260, (210, 70, 0))
back = glow(back, (260, 230), 170, (120, 20, 0))
d = ImageDraw.Draw(back)
for k in range(38):
    x = rng.randint(-20, W)
    top = rng.randint(200, 430)
    sway = rng.randint(-40, 40)
    col = rng.choice([(150, 30, 0), (220, 80, 0), (255, 140, 20), (110, 10, 0)])
    d.polygon([(x - 26, H), (x + sway * 0.3, (H + top) // 2), (x + sway, top), (x + 18, (H + top) // 2 + 40), (x + 30, H)], fill=col)
back = back.filter(ImageFilter.GaussianBlur(7))
img = behind(img, back, 18)
img = sparks(img, (255, 170, 60), 120)
save(band(paper(img)), "drache")

# Die große Frau
img = crop_fit("m_frau", (0.06, 0.02, 0.94, 0.86))
back = Image.new("RGB", (W, H), (2, 8, 7))
back = glow(back, (256, 190), 190, (40, 90, 70))
d = ImageDraw.Draw(back)
for k in range(17):
    x = k * 34 + rng.randint(-12, 12)
    d.polygon([(x, rng.randint(40, 160)), (x - rng.randint(18, 34), H), (x + rng.randint(18, 34), H)], fill=(1, 4, 4))
img = behind(img, back.filter(ImageFilter.GaussianBlur(2)), 12)
save(band(paper(img), line=(110, 160, 130)), "frau")

# Eiskönigin mit Krone aus Eis
img = crop_fit("m_koenigin", (0.06, 0.2, 0.94, 1.0))
back = Image.new("RGB", (W, H), (3, 12, 34))
back = glow(back, (256, 230), 210, (40, 110, 200))
d = ImageDraw.Draw(back, "RGBA")
for k in range(26):
    a = k / 26 * math.tau
    x, y = 256 + math.cos(a) * 150, 240 + math.sin(a) * 150
    ln = rng.randint(70, 190)
    d.polygon([(x - math.sin(a) * 9, y + math.cos(a) * 9), (x + math.cos(a) * ln, y + math.sin(a) * ln),
               (x + math.sin(a) * 9, y - math.cos(a) * 9)], fill=(150, 210, 255, 130))
img = behind(img, back, 16)
# Haaransatz finden: oberste helle Zeile in der Bildmitte
px = img.load()
top = 90
for y in range(30, 400):
    if sum(px[256, y]) > 300:
        top = y
        break
d = ImageDraw.Draw(img, "RGBA")
for k, (dx, hh) in enumerate([(-62, 34), (-32, 58), (0, 88), (32, 58), (62, 34)]):
    bx, by = 256 + dx, top + 22 + abs(dx) // 5
    d.polygon([(bx - 15, by), (bx, by - hh), (bx + 15, by)], fill=(205, 238, 255, 235), outline=(255, 255, 255, 255))
    d.line([(bx, by - hh), (bx, by)], fill=(120, 180, 235, 200), width=2)
img = sparks(img, (220, 240, 255), 160, 2.6, 8)
save(band(paper(img), line=(150, 200, 240)), "koenigin")

# Das Krabbelding
img = crop_fit("m_krabbler", (0.02, 0.0, 0.98, 0.95))
back = glow(Image.new("RGB", (W, H), (16, 9, 0)), (256, 300), 240, (150, 90, 0))
d = ImageDraw.Draw(back)
for k in range(24):
    a = k / 24 * math.tau
    d.polygon([(256, 300), (256 + math.cos(a) * 700, 300 + math.sin(a) * 700),
               (256 + math.cos(a + 0.11) * 700, 300 + math.sin(a + 0.11) * 700)], fill=(120, 30, 0) if k % 2 else (60, 14, 0))
img = behind(img, back, 14)
save(band(paper(img), line=(230, 180, 60)), "krabbler")


def card(motif, angle, pos, canvas):
    c = Image.open(f"{OUT}/{motif}.jpg").resize((190, 251), Image.LANCZOS).convert("RGBA")
    m = Image.new("L", c.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, c.width - 1, c.height - 1], 16, fill=255)
    c.putalpha(m)
    ImageDraw.Draw(c).rounded_rectangle([0, 0, c.width - 1, c.height - 1], 16, outline=(240, 205, 110), width=7)
    c = c.rotate(angle, expand=True, resample=Image.BICUBIC)
    sh = Image.new("RGBA", c.size, (0, 0, 0, 0))
    sh.putalpha(c.getchannel("A").point(lambda v: int(v * 0.65)))
    xy = (pos[0] - c.width // 2, pos[1] - c.height // 2)
    canvas.paste((0, 0, 0), (xy[0] + 10, xy[1] + 14), sh.getchannel("A").filter(ImageFilter.GaussianBlur(8)))
    canvas.paste(c, xy, c)


# Turnier: Kartenfächer
img = glow(Image.new("RGB", (W, H), (26, 6, 34)), (256, 260), 230, (120, 40, 140))
card("frau", 20, (150, 270), img)
card("krabbler", -20, (362, 270), img)
card("drache", 0, (256, 240), img)
img = sparks(img, (255, 210, 110), 70, 2.8, 5)
save(band(paper(img)), "turnier")

# Vermisst
paper_bg = Image.new("RGB", (W, H), (205, 190, 156))
photo = Image.open(f"{SRC}/m_kind.png").convert("L")
w, h = photo.size
photo = ImageOps.fit(photo.crop((int(w * 0.14), int(h * 0.1), int(w * 0.86), int(h * 0.8))), (368, 400), Image.LANCZOS)
photo = ImageOps.colorize(ImageEnhance.Contrast(photo).enhance(1.25), black=(20, 14, 8), white=(222, 208, 176))
paper_bg.paste(noise(photo, 0.3), (72, 62))
d = ImageDraw.Draw(paper_bg, "RGBA")
d.rectangle([72, 62, 439, 461], outline=(40, 28, 16), width=5)
for x, a in [(84, -28), (428, 28)]:
    d.line([x - 32, 62 + a, x + 32, 62 - a], fill=(150, 130, 90, 190), width=26)
d.ellipse([350, 420, 410, 470], outline=(110, 10, 6, 150), width=6)
save(band(paper(paper_bg), top=(52, 34, 22), line=(70, 50, 30)), "vermisst")


# ---------------------------------------------------------------- Schule
def base(c0, c1):
    img = Image.new("RGB", (W, H), c0)
    return glow(img, (256, 250), 260, c1)


img = base((24, 30, 70), (80, 90, 190))
d = ImageDraw.Draw(img)
for x, y, col in [(150, 190, (225, 60, 60)), (260, 140, (250, 190, 40)), (370, 200, (60, 170, 110)), (210, 290, (60, 140, 230)), (320, 310, (220, 90, 180))]:
    d.line([(x, y + 60), (256, 470)], fill=(230, 230, 230), width=2)
    d.ellipse([x - 48, y - 60, x + 48, y + 60], fill=col)
    d.ellipse([x - 26, y - 40, x - 6, y - 14], fill=tuple(min(255, v + 70) for v in col))
    d.polygon([(x - 9, y + 72), (x, y + 56), (x + 9, y + 72)], fill=col)
save(band(paper(img)), "schulfest")

img = base((16, 40, 32), (50, 120, 90))
d = ImageDraw.Draw(img)
for i in range(6):
    for j in range(6):
        d.rectangle([112 + i * 48, 290 + j * 28, 159 + i * 48, 317 + j * 28], fill=(225, 215, 190) if (i + j) % 2 else (40, 32, 26))
d.ellipse([222, 130, 290, 198], fill=(240, 235, 215))
d.polygon([(232, 190), (280, 190), (306, 370), (206, 370)], fill=(240, 235, 215))
d.rounded_rectangle([190, 360, 322, 400], 14, fill=(240, 235, 215))
d.rectangle([215, 190, 297, 212], fill=(240, 235, 215))
d.rectangle([250, 92, 262, 134], fill=(240, 235, 215))
d.rectangle([236, 104, 276, 116], fill=(240, 235, 215))
save(band(paper(img)), "ag")

img = base((120, 60, 0), (235, 150, 20))
d = ImageDraw.Draw(img)
d.pieslice([96, 150, 416, 500], 180, 360, fill=(30, 80, 190))
d.rounded_rectangle([86, 318, 440, 356], 18, fill=(18, 48, 120))
for x in (170, 235, 300):
    d.rounded_rectangle([x, 195, x + 34, 290], 17, fill=(12, 30, 80))
d.line([(130, 356), (240, 450), (330, 356)], fill=(30, 20, 14), width=12)
save(band(paper(img)), "helm")

img = base((60, 12, 30), (150, 40, 80))
d = ImageDraw.Draw(img)
for y in range(170, 400, 50):
    d.line([(50, y), (462, y)], fill=(230, 210, 170), width=2)
for x, y in [(120, 320), (200, 270), (290, 370), (370, 220)]:
    d.ellipse([x - 28, y - 20, x + 28, y + 20], fill=(250, 240, 215))
    d.line([(x + 26, y), (x + 26, y - 120)], fill=(250, 240, 215), width=8)
    d.line([(x + 26, y - 120), (x + 58, y - 88)], fill=(250, 240, 215), width=12)
save(band(paper(img)), "chor")


# ---------------------------------------------------------------- Supermarkt-Angebote
def burst(d, x, y, r, col):
    pts = []
    for k in range(36):
        rr = r if k % 2 == 0 else r * 0.76
        pts.append((x + math.cos(k / 36 * math.tau) * rr, y + math.sin(k / 36 * math.tau) * rr))
    d.polygon(pts, fill=col)


def bottle(d, x, col, cap):
    d.rounded_rectangle([x - 58, 200, x + 58, 450], 34, fill=col)
    d.polygon([(x - 56, 225), (x - 22, 150), (x + 22, 150), (x + 56, 225)], fill=col)
    d.rectangle([x - 22, 112, x + 22, 156], fill=col)
    d.rounded_rectangle([x - 27, 88, x + 27, 122], 8, fill=cap)
    d.rectangle([x - 58, 280, x + 58, 370], fill=(245, 240, 230))
    d.rounded_rectangle([x - 38, 190, x - 22, 440], 8, fill=tuple(min(255, v + 60) for v in col))


for i, (c0, c1, col, cap) in enumerate([((20, 70, 140), (80, 150, 220), (232, 236, 240), (40, 90, 200)), ((10, 90, 110), (60, 180, 200), (140, 205, 235), (240, 240, 240)),
                                        ((110, 8, 8), (220, 40, 30), (52, 16, 10), (210, 20, 20)), ((150, 90, 0), (240, 180, 30), (232, 130, 20), (60, 130, 40))]):
    img = base(c0, c1)
    d = ImageDraw.Draw(img)
    burst(d, 380, 150, 100, (250, 215, 30))
    burst(d, 380, 150, 62, (210, 30, 20))
    bottle(d, 200, col, cap)
    save(band(paper(img), line=(255, 230, 120)), f"angebot{i}")

# ---------------------------------------------------------------- Kartenrücken / Boosterfront
for name, motif in [("karte0", "drache"), ("karte1", "koenigin"), ("karte2", "frau"), ("karte3", "krabbler")]:
    img = Image.open(f"{OUT}/{motif}.jpg").crop((36, 36, 476, 470)).resize((192, 228), Image.LANCZOS)
    full = Image.new("RGB", (192, 268), (18, 12, 10))
    full.paste(img, (0, 20))
    d = ImageDraw.Draw(full)
    d.rectangle([0, 0, 191, 267], outline=(225, 188, 96), width=9)
    d.rectangle([9, 9, 182, 30], fill=(225, 188, 96))
    d.rectangle([9, 236, 182, 258], fill=(60, 40, 24))
    for k in range(5):
        x = 60 + k * 18
        d.polygon([(x, 240), (x + 4, 246), (x, 254), (x - 4, 246)], fill=(240, 205, 110))
    save(full, name)
print("fertig")
