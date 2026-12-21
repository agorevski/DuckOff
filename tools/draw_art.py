"""Regenerate the Duck Off pixel art from the project root using Pillow."""

from pathlib import Path
from random import Random
from math import sin, cos, pi
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageColor

OUT = Path("assets/art")
OUT.mkdir(parents=True, exist_ok=True)
INK = "#10142e"
WHITE = "#fffef4"
YELLOW = ("#d66122", "#ff9b0c", "#ffda21", "#fff578")
GOLD = ("#99401d", "#e67a15", "#ffbd15", "#ffef57")
SNOW = ("#748bc3", "#b9d9f2", "#f1fbff", WHITE)
COAL = ("#292049", "#3b3868", "#555987", "#969ed2")
STEEL = ("#353563", "#53699a", "#85acd3", "#d2ffff")
RED = ("#89143c", "#d8243f", "#ff5140", "#ffac67")
PINK = ("#ac256c", "#ed3e83", "#ff8baf", "#ffd6e3")
MINT = ("#1b5989", "#249cb9", "#42f1d8", "#b4ffff")


def clear(size=(64, 64), color=None):
    global canvas, pen
    canvas = Image.new("RGBA", size, color)
    pen = ImageDraw.Draw(canvas)


def oval(color, *bounds):
    pen.ellipse(bounds, color)


def rect(color, *bounds):
    pen.rectangle(bounds, color)


def poly(color, *points):
    pen.polygon(points, color)


def line(color, width, *points):
    pen.line(points, color, width)


def stroke(width=2, color=INK):
    mask = canvas.getchannel("A")
    if width == 2:
        mask = mask.filter(ImageFilter.MaxFilter(3))
    # A cross-shaped last pass softens staircase corners.
    edge = mask.copy()
    for dx, dy in ((-1, 0), (1, 0), (0, 1), (0, -1)):
        edge = ImageChops.lighter(edge, ImageChops.offset(mask, dx, dy))
    border = Image.new("RGBA", canvas.size, color)
    border.putalpha(edge)
    canvas.paste(Image.alpha_composite(border, canvas))


def save(name):
    sprite = canvas.crop(canvas.getbbox())
    n = max(sprite.size)
    square = Image.new("RGBA", (n, n))
    square.paste(sprite, ((n - sprite.width) // 2, (n - sprite.height) // 2))
    square.save(OUT / (name + ".png"))


def shine(x, y, n=3, color=WHITE):
    line(color, 1, x - n, y, x + n, y)
    line(color, 1, x, y - n, x, y + n)
    if n > 2:
        rect(color, x - 1, y - 1, x + 1, y + 1)


def plumage(colors, goose=False):
    dark, shade, base, light = colors
    poly(shade, 10, 32, 17, 36, 30, 35, 35, 45, 19, 46, 13, 42, 10, 36)
    poly(light, 10, 32, 18, 35, 20, 38, 12, 36)
    oval(dark, 13, 31, 47, 52)
    oval(shade, 13, 31, 47, 50)
    oval(base, 14, 31, 46, 47)
    oval(light, 18, 31, 38, 37)
    rect(light, 43, 39, 44, 42)
    if goose:
        poly(shade, 27, 35, 31, 29, 31, 19, 39, 18, 43, 35, 46, 41, 35, 45)
        poly(base, 30, 36, 34, 30, 34, 20, 40, 22, 43, 36, 45, 42, 37, 45)
    # Curled wing
    oval(dark, 16, 35, 34, 46)
    oval(shade, 16, 34, 34, 44)
    oval(base, 16, 33, 33, 42)
    poly(base, 14, 34, 25, 36, 23, 42, 17, 39)
    poly(light, 14, 34, 21, 35, 27, 33, 30, 35, 24, 35, 20, 37, 16, 36)
    line(shade, 2, 16, 39, 20, 41, 24, 41)
    line(light, 1, 19, 42, 22, 43)


def head(colors, y, baby=False):
    dark, shade, base, light = colors
    x = 18 if baby else 23
    oval(dark, x, y, 48, y + 23)
    oval(shade, x, y, 48, y + 21)
    oval(base, x + 1, y, 48, y + 19)
    oval(light, x + 4, y, 44, y + 10)
    oval(base, x + 6, y + 3, 46, y + 17)
    oval(WHITE, x + 5, y + 3, x + 9, y + 5)
    rect(light, x + 3, y + 6, x + 4, y + 8)


def bill(y, open_mouth=False):
    if open_mouth:
        poly(INK, 41, y + 3, 51, y + 3, 54, y + 12, 47, y + 12, 41, y + 8)
        poly("#b21b44", 43, y + 5, 48, y + 5, 51, y + 10, 46, y + 9)
        oval("#ff6374", 45, y + 7, 49, y + 9)
        line(INK, 5, 46, y + 10, 53, y + 12)
        line("#ff641c", 2, 46, y + 10, 53, y + 12)
    else:
        oval(INK, 41, y + 1, 54, y + 9)
        oval("#f44b1c", 43, y + 3, 52, y + 7)
    poly(INK, 40, y + 2, 46, y - 2, 50, y - 1, 52, y + 1, 56, y + 1, 57, y + 4, 54, y + 6, 45, y + 6, 40, y + 4)
    poly("#ff741e", 42, y + 2, 46, y, 49, y, 51, y + 2, 55, y + 2, 54, y + 4, 45, y + 4)
    rect("#ffcf57", 45, y + 1, 49, y + 1)
    rect("#ffad27", 51, y + 2, 54, y + 2)
    rect("#a13728", 48, y + 2, 49, y + 2)


def duck(name):
    clear()
    colors = {"bomb": COAL, "golden": GOLD}.get(name, YELLOW)
    baby = name == "baby"
    plumage(colors)
    head(colors, 13, baby)
    if name in ("duck", "baby"):
        poly(colors[2], 29, 15, 25, 10, 30, 11, 31, 9, 35, 12, 36, 15)
        line(colors[3], 1, 26, 10, 31, 12, 31, 9, 34, 11)
    bill(25)
    oval("#ff924b", 28, 28, 34, 30)
    oval(INK, 33 if baby else 35, 20, 42, 28)
    rect(WHITE, 36, 21, 38, 23)
    rect("#8585b1", 39, 26, 40, 26)
    if name == "chad":
        line(INK, 3, 23, 21, 52, 19)
        poly(INK, 29, 21, 32, 28, 39, 28, 43, 21, 45, 21, 47, 26, 51, 26, 53, 20)
        line("#3a558b", 3, 31, 22, 40, 22)
        for x in [36, 40, 50]:
            line("#76f6ff", 2, x, 21, x - 4, 25)
        shine(32, 21, 2)
        for x, y in [(25, 33), (28, 36), (31, 38), (35, 40), (39, 41), (43, 40), (46, 37)]:
            oval(INK, x - 3, y - 3, x + 3, y + 3)
            oval("#ff9a00", x - 2, y - 2, x + 2, y + 2)
            rect("#fff960", x - 1, y - 2, x + 1, y)
            rect(INK, x, y, x, y)
        oval(INK, 34, 40, 44, 50)
        oval("#ffb411", 35, 41, 43, 49)
        oval("#fff551", 36, 41, 42, 47)
        rect("#d77922", 38, 43, 40, 46)
        shine(36, 42)
    elif baby:
        oval(INK, 38, 25, 52, 37)
        oval(PINK[2], 40, 26, 51, 35)
        oval(PINK[1], 42, 28, 50, 34)
        rect(WHITE, 41, 28, 43, 29)
        oval(INK, 44, 28, 55, 39)
        oval(MINT[2], 45, 29, 54, 38)
        oval(INK, 48, 31, 52, 36)
        rect(WHITE, 48, 29, 51, 30)
    elif name == "golden":
        poly(INK, 21, 7, 29, 10, 33, 3, 39, 9, 46, 5, 44, 17, 25, 19)
        poly(GOLD[2], 24, 10, 30, 12, 33, 6, 38, 12, 44, 8, 42, 15, 26, 17)
        line(GOLD[3], 2, 26, 16, 42, 14)
        poly(RED[1], 31, 13, 34, 10, 37, 13, 34, 16)
        rect(WHITE, 33, 12, 34, 13)
        for x, y in [(22, 7), (33, 4), (45, 6)]:
            oval(GOLD[3], x - 1, y - 1, x + 1, y + 1)
        shine(26, 38, 5)
        shine(18, 31, 2)
        shine(44, 16)
        line(WHITE, 2, 37, 47, 41, 46)
    elif name == "bomb":
        oval(RED[1], 32, 18, 44, 30)
        oval(WHITE, 34, 20, 42, 28)
        rect(RED[1], 38, 21, 41, 26)
        line(INK, 3, 31, 18, 42, 22)
        line(INK, 4, 16, 31, 14, 23, 19, 18)
        line("#ffd275", 2, 16, 31, 14, 23, 19, 18)
        for i, c in [(9, RED[2]), (6, "#ffbc17"), (3, WHITE)]:
            poly(c, 18 - i, 17, 16, 15, 18, 17 - i, 20, 15, 18 + i, 17, 20, 19, 18, 17 + i, 16, 19)
        for y in (30, 37, 44):
            rect(INK, 8, y - 2, 32, y + 7)
            rect(RED[0], 10, y, 31, y + 5)
            rect(RED[2], 11, y, 30, y + 3)
            rect(RED[3], 12, y + 1, 29, y + 1)
            oval(RED[1], 8, y, 13, y + 5)
            rect(RED[0], 10, y + 2, 11, y + 3)
        rect(INK, 16, 29, 27, 50)
        poly("#ffeb5c", 19, 32, 24, 32, 23, 41, 20, 41)
        rect(WHITE, 20, 43, 23, 46)
    stroke()
    save(name)


def goose(name):
    clear()
    angry = name == "angry"
    armor = name == "armored"
    boss = name == "boss"
    karen = name == "karen"
    plumage(COAL if boss else STEEL if armor else SNOW, True)
    if angry:
        poly(RED[1], 15, 39, 8, 34, 5, 27, 11, 29, 9, 16, 17, 23, 17, 12, 22, 18, 29, 5, 33, 14, 43, 8, 40, 22, 29, 37)
        poly("#ff8721", 11, 33, 8, 30, 14, 32, 12, 22, 18, 27, 20, 19, 23, 22, 29, 10, 30, 20, 38, 13, 36, 24, 23, 38)
        poly("#ffeb41", 16, 32, 15, 28, 19, 30, 22, 23, 25, 27, 28, 18, 32, 28, 24, 35)
    if boss:
        poly(WHITE, 29, 28, 42, 27, 40, 47)
        poly(RED[1], 35, 34, 40, 34, 38, 37, 41, 41, 40, 47, 37, 42, 37, 37)
        poly(COAL[2], 25, 30, 29, 29, 38, 46, 26, 40, 29, 37, 24, 36)
        oval(RED[1], 27, 36, 32, 41)
        rect(PINK[2], 28, 37, 30, 38)
    head(SNOW, 10)
    bill(21, not (boss or armor))
    oval(INK, 30, 14, 44, 26)
    oval(RED[2], 32, 15, 43, 25)
    oval(WHITE, 34, 16, 42, 24)
    rect(RED[1], 38, 19, 42, 23)
    rect(INK, 39, 20, 41, 22)
    line(INK, 4, 28, 14, 44, 20)
    if not (armor or boss or karen):
        poly(SNOW[2], 29, 12, 23, 5, 31, 8, 31, 5, 36, 10, 37, 13)
        line(SNOW[1], 1, 25, 7, 29, 11)
        if angry:
            line(RED[1], 2, 27, 13, 44, 19)
            line(RED[1], 2, 45, 19, 49, 15)
    if armor:
        oval(INK, 19, 6, 49, 21)
        oval(STEEL[1], 21, 8, 47, 19)
        oval(STEEL[2], 24, 8, 46, 18)
        poly(STEEL[3], 27, 13, 31, 9, 36, 9, 32, 13)
        poly(INK, 21, 11, 51, 14, 51, 18, 32, 17, 29, 32, 21, 29)
        poly(STEEL[2], 22, 13, 49, 15, 49, 16, 30, 16, 28, 30, 23, 28)
        rect(STEEL[0], 24, 19, 27, 22)
        rect(WHITE, 24, 19, 25, 20)
        line(RED[1], 4, 36, 7, 30, 5, 21, 5, 15, 10, 14, 15)
        line(RED[3], 1, 35, 6, 30, 4, 21, 4, 15, 9)
        for x in [20, 25, 30]:
            rect(STEEL[0], x, 38, x + 1, 40)
            rect(WHITE, x, 38, x + 1, 38)
    if karen:
        poly(INK, 18, 31, 18, 16, 24, 8, 34, 5, 44, 7, 51, 15, 36, 13, 28, 24, 29, 35)
        poly("#ed8229", 20, 30, 20, 16, 25, 9, 34, 6, 44, 8, 49, 14, 35, 12, 26, 24, 27, 33)
        poly("#ffe174", 20, 26, 21, 16, 26, 10, 35, 7, 43, 9, 46, 12, 34, 10, 25, 20)
        line(WHITE, 2, 24, 15, 29, 10, 34, 9)
        line(PINK[0], 3, 27, 17, 32, 24, 40, 26, 45, 19, 50, 16)
        line(PINK[2], 1, 28, 17, 32, 23, 40, 25, 45, 18, 49, 16)
        for x, y in [(29, 34), (32, 36), (36, 37), (40, 36), (44, 34)]:
            oval(PINK[0], x - 2, y - 2, x + 2, y + 2)
            oval(WHITE, x - 1, y - 1, x + 1, y + 1)
    if boss:
        poly(INK, 19, 11, 24, 11, 26, 3, 36, 5, 42, 4, 43, 13, 49, 16, 47, 19, 19, 15)
        poly(COAL[1], 25, 12, 27, 5, 36, 7, 40, 6, 41, 14)
        line(RED[1], 2, 25, 11, 41, 13)
        line(COAL[2], 1, 21, 12, 46, 16)
        line("#b03745", 2, 30, 22, 26, 28)
    stroke()
    save(name)


for kind in ("duck", "chad", "baby", "golden", "bomb"):
    duck(kind)
for kind in ("goose", "angry", "armored", "karen", "boss"):
    goose(kind)


def medal(name, ramp):
    clear()
    oval(ramp[0], 9, 9, 53, 53)
    oval(ramp[2], 9, 9, 53, 50)
    oval(ramp[3], 11, 10, 51, 46)
    oval(ramp[1], 13, 13, 49, 48)
    oval(INK, 14, 15, 48, 47)
    oval("#28325c", 16, 18, 46, 44)
    oval("#384774", 19, 18, 43, 33)
    if name == "magnet":
        pen.arc((20, 20, 42, 42), 0, 180, RED[1], 8)
        pen.arc((20, 20, 42, 40), 0, 180, RED[2], 6)
        for x in (20, 35):
            rect(RED[2], x, 22, x + 7, 31)
            rect("#a4d9ee", x, 21, x + 7, 26)
            rect(WHITE, x, 21, x + 4, 24)
            rect(RED[3], x + 1, 27, x + 2, 32)
        line(RED[3], 2, 24, 35, 27, 37, 30, 37)
    if name == "slow":
        rect(WHITE, 28, 17, 34, 20)
        line(WHITE, 4, 40, 22, 42, 20)
        oval(WHITE, 19, 20, 43, 43)
        oval(MINT[0], 22, 23, 40, 40)
        pen.pieslice((22, 23, 40, 40), 270, 315, MINT[2])
        line(WHITE, 2, 31, 25, 31, 32, 37, 35)
        oval("#ffde33", 29, 30, 33, 34)
    if name == "repel":
        poly(WHITE, 20, 22, 31, 18, 42, 22, 41, 34, 38, 39, 31, 44, 24, 39, 21, 34)
        poly(ramp[0], 23, 24, 31, 21, 39, 24, 38, 34, 36, 37, 31, 40, 26, 37, 24, 34)
        oval(WHITE, 25, 25, 34, 33)
        rect(WHITE, 26, 31, 31, 37)
        rect(INK, 30, 27, 32, 29)
        rect("#ffa615", 33, 30, 37, 32)
        line(INK, 6, 21, 40, 41, 20)
        line("#ff5464", 4, 21, 40, 41, 20)
    if name == "double":
        line(WHITE, 4, 18, 28, 25, 36)
        line(WHITE, 4, 18, 36, 25, 28)
        poly(
            "#ff9e14",
            28,
            25,
            31,
            22,
            40,
            22,
            43,
            25,
            43,
            31,
            33,
            37,
            43,
            37,
            43,
            41,
            28,
            41,
            28,
            35,
            38,
            29,
            38,
            26,
            33,
            26,
            33,
            28,
            28,
            28,
        )
        poly(
            "#fff460",
            28,
            24,
            31,
            21,
            40,
            21,
            43,
            24,
            43,
            30,
            33,
            36,
            43,
            36,
            43,
            39,
            28,
            39,
            28,
            34,
            38,
            28,
            38,
            25,
            33,
            25,
            33,
            27,
            28,
            27,
        )
        rect(WHITE, 31, 21, 40, 22)
    shine(16, 16, 4)
    shine(47, 44, 2)
    stroke()
    save(name)


medal("magnet", PINK)
medal("slow", MINT)
medal("repel", ("#492381", "#7637c2", "#b580ff", "#f4caff"))
medal("double", YELLOW)


def blend(a, b, t):
    return tuple(round(v + (w - v) * t) for v, w in zip(ImageColor.getrgb(a), ImageColor.getrgb(b)))


def pond():
    r = Random(847)
    pick = r.randint
    clear((180, 320))
    stops = [
        (0, "#242456"),
        (20, "#66518e"),
        (37, "#db7797"),
        (52, "#ffae73"),
        (64, "#ffe68b"),
        (65, "#528c9c"),
        (88, "#1c647a"),
        (122, "#10495f"),
        (183, "#0b3d56"),
        (267, "#0b344c"),
        (319, "#081e37"),
    ]
    for (a, c), (b, d) in zip(stops, stops[1:]):
        for y in range(a, b + 1):
            rect(blend(c, d, ((y - a) // 2) * 2 / (b - a)), 0, y, 179, y)
    for i in range(46):
        x, y = pick(0, 179), pick(1, 30)
        shine(x, y, 1 if i % 12 == 0 else 0, r.choice(["#b594c8", "#9488c2", "#ffe1c5"]))
    # Bands of luminous cirrus with peach lower rims
    for x, y, w in [(6, 21, 48), (178, 26, 55), (49, 31, 21), (125, 36, 21), (7, 38, 66), (167, 45, 56)]:
        for i in range(12):
            h = pick(1, 6)
            u = x + pick(-w // 2, w // 2)
            v = y + pick(-4, 2)
            rect("#ffac8b", u - w // 3, v, u + w // 3, v)
            oval("#b76591", u - w // 4, v - h, u + w // 4, v - 1)
            rect("#d77b98", u - w // 3, v - 1, u + w // 3, v - 1)
    for i in range(42):
        x, y = pick(0, 179), pick(34, 53)
        rect("#ffbf91", x, y, x + pick(3, 27), y)
    for radius, tone in [(16, "#ffbe75"), (13, "#ffdb84"), (11, "#fff3b2")]:
        oval(tone, 95 - radius, 53 - radius, 95 + radius, 53 + radius)
    rect("#ffcf7f", 80, 56, 110, 56)
    rect("#ffc377", 80, 59, 110, 60)
    for x, y in [(65, 33), (57, 37), (72, 38)]:
        line("#5c3f70", 1, x - 3, y, x - 1, y, x, y + 2, x + 1, y + 1, x + 3, y + 1)
    poly(
        "#985b82",
        0,
        40,
        21,
        43,
        38,
        50,
        56,
        46,
        72,
        52,
        85,
        60,
        110,
        59,
        133,
        47,
        145,
        50,
        161,
        42,
        179,
        41,
        179,
        65,
        0,
        65,
    )
    poly(
        "#534774",
        0,
        44,
        19,
        46,
        31,
        52,
        42,
        51,
        62,
        58,
        94,
        63,
        119,
        57,
        137,
        52,
        139,
        53,
        156,
        47,
        164,
        49,
        179,
        45,
        179,
        65,
        0,
        65,
    )
    for j, shade in enumerate(["#34406a", "#173858", "#123147"]):
        for x in range(180):
            d = abs(x - 95)
            y = 64 - int(max(0, d - 15) / 5) + j * 4 + int(sin(x / 9 + j) * 2)
            if y > 65:
                continue
            rect(shade, x, y, x, 65)
            if pick(0, 3) == 0:
                h = pick(2, 5) + int(d / 13)
                for dy in range(h):
                    w = dy // 4 + pick(0, 1)
                    rect(shade, x - w, y - h + dy, x + w, y - h + dy)
    # Broken reflected skyline and sunset path
    for y in range(66, 108):
        for i in range(14):
            x = pick(0, 179)
            w = pick(1, 15)
            sample = canvas.getpixel((x, max(0, 130 - y)))
            under = canvas.getpixel((x, y))
            weight = (108 - y) / 64
            fill = tuple(int(a * weight + b * (1 - weight)) for a, b in zip(sample, under))
            rect(fill, x, y, x + w, y)
        if pick(0, 5) > 0:
            x = 95 + pick(-10, 10)
            w = pick(1, 9)
            rect(blend("#ffdf8e", "#20637a", (y - 66) / 41), x - w, y, x + w, y)
    for i in range(500):
        x, y = pick(0, 179), pick(71, 316)
        w = pick(1, 11)
        c = canvas.getpixel((x, y))
        v = pick(-6, 10)
        rect(tuple(max(0, min(255, p + v)) for p in c[:3]), x, y, x + w, y)
    for x, y in [(36, 92), (42, 202), (155, 155), (120, 264), (8, 135), (166, 240), (69, 289)]:
        for n in (5, 10, 17):
            pen.arc((x - n, y - n // 4, x + n, y + n // 4), 20, 143, "#226277")
            pen.arc((x - n, y - n // 4, x + n, y + n // 4), 194, 264, "#256078")
    for x, y, w in [
        (7, 95, 12),
        (22, 101, 8),
        (2, 106, 9),
        (171, 121, 13),
        (157, 125, 8),
        (179, 212, 14),
        (163, 219, 8),
        (1, 254, 19),
        (24, 263, 11),
        (3, 270, 10),
        (140, 295, 15),
        (160, 303, 17),
        (39, 313, 19),
    ]:
        h = w // 3
        oval("#092339", x - w - 2, y - h + 2, x + w + 2, y + h + 3)
        oval("#217977", x - w, y - h, x + w, y + h)
        oval("#15545a", x - w, y - h + 1, x + w, y + h)
        poly("#0d3a50", x, y, x + w, y, x + w, y + h)
        line("#409282", 1, x - w + 2, y - h + 1, x - 1, y - h + 1)
    for x, y in [(7, 95), (171, 121), (24, 263), (140, 295)]:
        for dx in [-5, 5, 0]:
            poly("#d3638d", x, y, x + dx - 2, y - 4, x + dx, y - 7 + abs(dx) // 2, x + dx + 2, y - 3)
            line("#ffa7a3", 1, x + dx, y - 6 + abs(dx) // 2, x, y - 1)
        rect("#ffd891", x - 1, y - 2, x + 1, y - 1)
    for direction, origin in [(1, 0), (-1, 179)]:
        for y, w in [(83, 39), (153, 11), (202, 8), (322, 45)]:
            for i in range(w):
                u = pick(-7, w)
                x = origin + direction * u
                v = y - pick(0, max(1, w - u)) // 2
                h = pick(10, 24) + (w - u) // 2
                tip = x + pick(-8, 9)
                color = r.choice(["#082339", "#0b2a3a", "#0d3743"])
                poly(color, x - 2, v, x - 1, v - h // 2, tip, v - h, x + 2, v - h // 2, x + 2, v)
                line("#155060", 1, tip, v - h, x + direction, v - h // 2)
                if i % 6 == 0:
                    line("#0a2837", 1, x, v, tip, v - h - 7)
                    line("#191f39", 3, tip, v - h - 8, tip, v - h - 3)
                    line("#a65956", 1, tip, v - h - 8, tip, v - h - 5)
            if y < 320:
                for dy, start, end, c in [
                    (0, -4, w + 3, "#092a40"),
                    (1, 5, w + 7, "#2c6872"),
                    (2, -3, w - 2, "#103048"),
                    (3, 3, w + 1, "#0b3046"),
                    (4, w - 3, w + 10, "#2c6872"),
                    (6, 1, w // 2, "#275a6e"),
                ]:
                    line(c, 1, origin + direction * start, y + dy, origin + direction * end, y + dy)
    for x, y in [
        (17, 65),
        (32, 79),
        (166, 60),
        (156, 89),
        (5, 146),
        (164, 193),
        (174, 175),
        (16, 238),
        (26, 283),
        (157, 275),
        (124, 309),
    ]:
        oval("#397475", x - 1, y - 1, x + 1, y + 1)
        rect("#ffe785", x, y, x, y)
    canvas.convert("RGB").save(OUT / "pond.png")


def icon():
    clear((64, 64), "#13627d")
    for i in range(12):
        points = []
        for a in (i * pi / 6, i * pi / 6 + 0.23):
            points.extend((32 + int(50 * cos(a)), 32 + int(50 * sin(a))))
        poly("#1e90a2", 32, 32, *points)
    for size, c in [(29, "#27c1be"), (25, "#4fe2cf")]:
        oval(c, 32 - size, 32 - size, 32 + size, 32 + size)
    for x, y in [(10, 20), (51, 12), (55, 47), (21, 54)]:
        shine(x, y, 3)
    sprite = Image.open(OUT / "duck.png")
    canvas.alpha_composite(sprite, (6, 6))
    canvas.resize((192, 192), Image.Resampling.NEAREST).save(OUT / "icon.png")


pond()
icon()
