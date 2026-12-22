"""Generate the bonus cast with Pillow, using the project's duck and goose bases."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[1] / "assets" / "art"
INK, WHITE = "#10142e", "#fffef4"
PINK, ROSE = "#ff619e", "#a52863"
CYAN, TEAL = "#67fdf0", "#127a99"
GOLD, LEMON = "#ffac19", "#fff574"
PURPLE, LILAC = "#7241cf", "#d996ff"
STEEL, GRAY = "#bde4ff", "#5775a9"
duck = Image.open(OUT / "duck.png").convert("RGBA")
goose = Image.open(OUT / "goose.png").convert("RGBA")


def start(base=duck):
    global art, draw, oval, box, poly
    art = Image.new("RGBA", (76, 72))
    if base:
        art.alpha_composite(base, (8, 14))
    draw = ImageDraw.Draw(art)
    oval, box, poly = draw.ellipse, draw.rectangle, draw.polygon


def line(color, width, *points):
    draw.line(points, color, width)


def star(x, y, color=WHITE):
    box((x - 1, y - 1, x + 1, y + 1), color)
    line(color, 1, x - 3, y, x + 3, y)
    line(color, 1, x, y - 3, x, y + 3)


def save(name):
    mask = art.getchannel("A").filter(ImageFilter.MaxFilter(3))
    sprite = Image.new("RGBA", art.size, INK)
    sprite.putalpha(mask)
    sprite.alpha_composite(art)
    sprite = sprite.crop(mask.getbbox())
    size = max(sprite.size)
    square = Image.new("RGBA", (size, size))
    square.paste(sprite, ((size - sprite.width) // 2, (size - sprite.height) // 2))
    square.save(OUT / (name + ".png"))


def influencer():
    start()
    for x, y in [(24, 22), (35, 19), (45, 23)]:
        for dx, dy in [(-3, 0), (3, 0), (0, 3), (0, -3)]:
            oval((x + dx - 3, y + dy - 3, x + dx + 3, y + dy + 3), PINK, ROSE)
        oval((x - 2, y - 2, x + 2, y + 2), LEMON)
    line(INK, 3, 33, 35, 36, 32, 41, 34)
    oval((27, 36, 33, 39), PINK)
    line(INK, 5, 26, 55, 65, 37)
    line(STEEL, 2, 26, 54, 65, 36)
    draw.rounded_rectangle((57, 17, 71, 40), 3, PINK, INK, 2)
    oval((60, 20, 64, 24), INK)
    box((61, 21, 62, 22), CYAN)
    poly((60, 29, 62, 27, 64, 29, 66, 27, 68, 29, 64, 34), WHITE)
    star(56, 15)
    save("influencer")


def crypto():
    start()
    poly((21, 30, 21, 21, 32, 11, 47, 17, 51, 29), TEAL, INK)
    line(CYAN, 3, 23, 26, 32, 18, 37, 22, 43, 17)
    line(INK, 4, 21, 30, 54, 27)
    oval((9, 35, 36, 62), GOLD, INK, 2)
    oval((13, 39, 32, 58), "#b25311", LEMON, 2)
    for x in (20, 24):
        line(LEMON, 2, x, 41, x, 56)
    for y in (43, 48):
        draw.rounded_rectangle((18, y, 28, y + 6), 2, outline=LEMON, width=2)
    star(13, 40)
    save("crypto")


def grandma():
    start(goose)
    oval((11, 6, 32, 25), GRAY, INK, 2)
    oval((14, 8, 28, 20), STEEL)
    line(ROSE, 4, 14, 23, 29, 16)
    for x, y in [(20, 27), (26, 21), (34, 19), (42, 22)]:
        oval((x - 7, y - 6, x + 7, y + 6), STEEL, GRAY, 2)
        oval((x - 4, y - 4, x + 2, y - 1), WHITE)
    line(ROSE, 3, 21, 32, 55, 32)
    for x in [37, 50]:
        oval((x - 7, 25, x + 7, 39), CYAN, INK, 2)
        oval((x - 1, 31, x + 2, 36), INK)
        line(WHITE, 2, x - 5, 32, x - 2, 28)
    for x, y in [(22, 41), (27, 45), (33, 48), (39, 49), (45, 47)]:
        oval((x - 3, y - 3, x + 3, y + 3), WHITE, ROSE)
    save("grandma")


def wizard():
    start()
    poly((19, 24, 30, 4, 45, 7, 35, 10, 48, 23), PURPLE, INK, 2)
    poly((25, 19, 31, 6, 39, 7, 33, 9, 32, 18), LILAC)
    line(GOLD, 4, 22, 19, 44, 18)
    oval((12, 20, 55, 27), PURPLE, INK, 2)
    star(32, 14, LEMON)
    line(INK, 6, 25, 58, 11, 31)
    line(GOLD, 3, 25, 58, 11, 31)
    poly((10, 22, 13, 29, 20, 31, 14, 35, 14, 42, 9, 37, 3, 40, 5, 33, 2, 28, 8, 29), CYAN, TEAL)
    star(10, 32)
    save("wizard")


def gym():
    start(goose)
    line(INK, 9, 20, 28, 50, 24)
    line("#ed334f", 6, 20, 28, 50, 24)
    line(WHITE, 2, 21, 27, 49, 23)
    line(INK, 3, 30, 28, 40, 32)
    oval((8, 36, 33, 58), STEEL, INK, 2)
    oval((11, 38, 30, 52), WHITE)
    oval((14, 39, 23, 42), STEEL)
    box((3, 32, 30, 37), STEEL, INK)
    for x in (4, 22):
        box((x, 23, x + 7, 45), GRAY, INK, 2)
        box((x + 2, 25, x + 4, 29), STEEL)
    oval((11, 29, 22, 40), STEEL, INK, 2)
    box((14, 31, 19, 34), WHITE)
    save("gym")


def pinata():
    start()
    for y, color, dark in [(21, CYAN, TEAL), (28, PINK, ROSE), (35, LEMON, GOLD),
                           (42, LILAC, PURPLE), (49, CYAN, TEAL), (56, PINK, ROSE)]:
        for x in range(9, 49, 6):
            if art.getpixel((x + 3, y))[3] and not (x >= 33 and 28 <= y <= 40):
                poly((x, y, x + 6, y, x + 5, y + 8, x + 3, y + 6, x, y + 8), color, dark)
    for x, color in [(22, PINK), (34, CYAN)]:
        poly((x, 22, x - 4, 8, x + 8, 15, x + 7, 23), color, INK)
        line(WHITE, 2, x + 1, 15, x + 4, 19)
    star(16, 48)
    save("pinata")


def ufo():
    start(False)
    oval((13, 8, 61, 55), TEAL, INK, 2)
    oval((16, 10, 58, 50), CYAN)
    art.alpha_composite(duck.resize((32, 32), Image.Resampling.NEAREST), (21, 14))
    line(WHITE, 3, 19, 27, 22, 21, 27, 17)
    oval((10, 38, 64, 60), PURPLE, INK, 2)
    oval((4, 33, 70, 54), GRAY, INK, 2)
    oval((8, 35, 66, 47), STEEL)
    oval((17, 35, 57, 40), TEAL)
    for x, y in [(13, 42), (24, 46), (37, 47), (50, 46), (61, 42)]:
        oval((x - 4, y - 3, x + 4, y + 3), PINK if x == 37 else LEMON, INK)
    star(54, 17)
    save("ufo")


def slipper():
    start(False)
    draw.rounded_rectangle((8, 24, 53, 46), 11, ROSE, INK, 2)
    draw.rounded_rectangle((10, 25, 51, 41), 8, PINK)
    oval((15, 28, 38, 38), ROSE)
    oval((27, 16, 57, 43), PINK, INK, 2)
    oval((31, 19, 54, 37), "#ffaece")
    for x in (33, 44):
        draw.rounded_rectangle((x, 8, x + 7, 23), 4, PINK, INK)
        box((x + 3, 12, x + 4, 20), WHITE)
        box((x + 2, 27, x + 4, 30), INK)
    oval((39, 31, 43, 34), ROSE)
    save("slipper")


if __name__ == "__main__":
    for render in (influencer, crypto, grandma, wizard, gym, pinata, ufo, slipper):
        render()
