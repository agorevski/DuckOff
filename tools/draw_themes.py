"""Render the five unlockable 180 x 320 arcade backgrounds with Pillow."""

from math import cos, pi, sin, sqrt
from pathlib import Path
from random import Random

from PIL import Image, ImageColor, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'assets' / 'art'
canvas = Image.new('RGB', (180, 320))
draw = ImageDraw.Draw(canvas)
rng = Random()
rand = rng.randint
pick = rng.choice


def mix(a, b, t):
    a, b = [ImageColor.getrgb(c) if isinstance(c, str) else c for c in (a, b)]
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def line(c, *points, w=1):
    draw.line(points, fill=c, width=w)


def box(c, *points):
    draw.rectangle(points, fill=c)


def poly(c, *points):
    draw.polygon(points, fill=c)


def dot(c, x, y, r=0, h=None):
    if not r:
        draw.point((x, y), fill=c)
    else:
        h = r if h is None else h
        draw.ellipse((x-r, y-h, x+r, y+h), fill=c)


def gradient(*stops):
    for (a, c), (b, d) in zip(stops, stops[1:]):
        for y in range(a, b):
            line(mix(c, d, (y-a)//2*2/(b-a)), 0, y, 179, y)


def sea(top, colors, reflection=90, glow='#ffb692'):
    gradient((top, colors[0]), (top+30, colors[1]), (175, colors[2]), (320, colors[3]))
    for _ in range(990):
        x = rand(0, 179)
        y = top + int(rng.random()**2 * (319-top))
        base = canvas.getpixel((x, y))
        light = pick(['#ffffff', '#030824'])
        t = rand(1, 8) / (42 + 2*(y-top))
        line(mix(base, light, t), x, y, x+rand(1, 14), y)
    for i in range(100):
        k = int(rng.random()**2*48)
        x = reflection+rand(-14, 14)+rand(-k, k)//3
        y = top+k
        t = (1-k/48)**2 * rng.uniform(.25, .95)
        line(mix(canvas.getpixel((x, y)), glow, t), x-5, y, x+rand(-3, 9), y)
    for _ in range(15):
        x, y = rand(4, 175), rand(110, 309)
        for i in range(3):
            r = rand(4, 13)
            a = mix(canvas.getpixel((x, y)), '#a8ffff', .09)
            draw.arc((x-r, y-i*2, x+r, y+4), 105, 205, fill=a)


def clouds(c, d):
    for _ in range(30):
        x, y = rand(-10, 180), rand(16, 53)
        r = rand(4, 20)
        dot(c, x, y, r, rand(1, 3))
        line(d, x-r-3, y+1, x+r+4, y+1)


def hills(base, color, height):
    for x in range(180):
        y = base - int(height*(.53+.24*sin(x*.11)+.19*sin(x*.23)+.06*cos(x*.7)))
        line(color, x, y-rand(0, 2), x, base)


def koi():
    gradient((0, '#3b3261'), (35, '#eb7d84'), (66, '#ffd694'))
    clouds('#e08596', '#ffb490')
    dot('#fff4be', 110, 39, 14)
    poly('#71527d', 10, 65, 43, 49, 63, 30, 72, 30, 88, 46, 126, 65)
    poly('#ae6990', 67, 32, 72, 30, 88, 46, 126, 65, 84, 57)
    poly('#ffcea7', 50, 42, 63, 30, 72, 30, 84, 42, 73, 37, 74, 41,
         67, 35, 59, 44, 61, 38)
    hills(65, '#633560', 12)
    hills(67, '#342342', 7)
    sea(67, ['#a15c7c', '#472956', '#291f40', '#161531'], 110)
    for x in (94, 124):
        box('#631e39', x-2, 36, x+2, 68)
        box('#e75138', x-1, 36, x+1, 63)
        line('#ff9360', x+1, 38, x+1, 62)
        box('#311832', x-3, 62, x+3, 68)
        for k in range(16):
            u = x+rand(-2, 2)
            line('#6e3350', u-2, 69+k, u+2, 69+k)
    box('#87273b', 86, 42, 132, 45)
    box('#fc683d', 86, 42, 132, 43)
    box('#831f36', 106, 33, 112, 44)
    box('#de952f', 108, 36, 110, 41)
    for y, c in [(36, '#9e2538'), (34, '#f45a39'), (32, '#271831'), (30, '#271831')]:
        line(c, 79, y-3, 93, y, 125, y, 139, y-3, w=2)
    for x, y, s in [(0, 80, 1), (180, 99, -1), (180, 309, -1), (0, 332, 1)]:
        branch = '#25142b'
        line(branch, x, y, x+s*8, y-38, x+s*35, y-60, w=8)
        for i in range(14):
            u, v = x+rand(0, 52)*s, y-rand(49, 82)
            line(branch, x+s*9, y-39, u, v, w=2)
            dot('#702049', u, v, 10, 7)
            for _ in range(24):
                a, b = u+rand(-10, 10), v+rand(-8, 4)
                dot(pick(['#af3060', '#db4971', '#ff8495', '#ffb8af']), a, b, rand(0, 2))
    for x, y in [(12, 97), (170, 120), (26, 310), (156, 294)]:
        stone = '#211932'
        dot(stone, x, y, 18, 5)
        box(stone, x-4, y-21, x+4, y)
        box('#58405d', x-2, y-16, x, y-3)
        box(stone, x-7, y-26, x+7, y-16)
        for u in [-3, 3]:
            box('#f9683d', x+u-2, y-24, x+u+2, y-19)
            box('#ffdf81', x+u-1, y-24, x+u+1, y-20)
        poly(stone, x-12, y-25, x, y-34, x+12, y-25)
        line('#87546b', x-11, y-26, x-1, y-33, x+9, y-27)
        dot(stone, x, y-34, 2)
        line('#714460', x-9, y-17, x+9, y-17)
    for x, y, s in [(12, 163, 1), (165, 219, -1), (49, 294, 1)]:
        def fish(color, *points):
            poly(color, *[(x+s*u, y+v) for u, v in points])
        fish('#91536a', (-4, -4), (-9, -7), (-7, 0), (6, 2), (10, 0), (4, -5))
        fish('#cb978b', (-4, -11), (0, -14), (4, -12), (6, -5), (4, 3),
             (-1, 10), (-3, 15), (1, 21), (-4, 19), (-8, 20), (-5, 14),
             (-4, 7), (-5, -4))
        dot('#da493e', x, y-10, 3)
        dot('#b33a45', x+s, y-3, 4)
        dot('#ae3441', x-s*2, y+6, 2)
        for u in [-4, 4]:
            dot('#1a162d', x+u, y-9)
    for _ in range(85):
        x, y = pick([0, 180])+rand(-47, 47), rand(36, 310)
        line(pick(['#fe93ab', '#ae466d']), x, y, x+2, y-1)


def space():
    gradient((0, '#28144d'), (67, '#241853'), (138, '#100e2c'), (256, '#080c20'), (320, '#302372'))
    for _ in range(1950):
        x = rand(0, 179)
        y = int(84-.4*x+10*sin(x/20)+rng.gauss(0, 15))
        if 0 <= y < 320:
            color = mix(canvas.getpixel((x, y)), pick(['#ec398f', '#6933fd', '#289abf']), .09)
            dot(color, x, y, rand(1, 6), rand(1, 4))
    for _ in range(460):
        x, y = rand(0, 179), rand(0, 319)
        t = .75 if x < 15 or x > 164 or y < 85 else .26
        color = mix('#181535', pick(['#97deff', '#ffe1ef', '#d2a1ff']), rng.random()*t)
        dot(color, x, y)
        if rand(0, 12) == 0:
            line(color, x-1, y, x+1, y)
            line(color, x, y-2, x, y+2)
            dot(mix(color, '#ffffff', t), x, y)
    for x, y, size in [(35, 61, 9), (148, 33, 5), (92, 42, 25)]:
        for i in range(-size, size+1):
            for j in range(-size, size+1):
                u, v = i/size, j/size
                d = 1-u*u-v*v
                if d < 0:
                    continue
                light = min(1, max(0, sqrt(d)*.65-u*.74-v*.6))
                band = int((j+i*.34+3*d)/2)%10
                col = '#69fcfa' if size < 10 else ['#ffcf77', '#ffab71', '#ff7e78', '#f47489',
                                                   '#ff9474', '#ffd488', '#ffb078', '#ffc68d',
                                                   '#eb648e', '#ff9969'][band]
                dot(mix('#3e2466', col, int(light*6)/6), x+i, y+j)
    for r, c in [(35, '#9142b2'), (37, '#e898f2'), (38, '#ffd8ea'), (39, '#faa0c1'),
                 (40, '#c67ada'), (42, '#7b72da'), (45, '#faa5da')]:
        for k in range(500):
            a = k*pi/250
            i, j = round(r*cos(a)), round(.23*r*sin(a)-.36*r*cos(a))
            if sin(a) > 0 or i*i+j*j > 625:
                dot(c, 92+i, 42+j)
    for x in range(180):
        y = round(287+.0028*(x-122)**2)
        for j in range(320-y+7):
            c = ['#392775', '#4d39a1', '#635aea', '#87ceff', '#dbfcff', '#5ec8fe',
                 '#2e91e8', '#3663ce', '#313690', '#28216e', '#251958'][min(10, j)]
            if j > 10 and sin(x*.13+j*.52)+cos(x*.11-j*.32)+rng.uniform(-.3,.3) > .85:
                c = '#1a1445'
            dot(c, x, y+j-6)
    for x, y, r in [(6, 97, 12), (25, 88, 4), (174, 167, 8), (166, 181, 3),
                    (13, 270, 5), (1, 284, 12), (164, 315, 18)]:
        points = [(x+int(r*cos(k*.78)), y+int(r*sin(k*.78))) for k in range(8)]
        poly('#19122f', *points)
        poly('#68528f', *points[3:], (x+3, y-1), (x-3, y+3))
        line('#b485b7', *points[4:7])
        dot('#332255', x-r//3, y-r//3, r//4, r//5)


def swamp():
    gradient((0, '#101429'), (40, '#427574'), (67, '#bfe984'))
    clouds('#49817b', '#729c76')
    for r, c in [(20, '#8cb776'), (17, '#b6e480'), (15, '#efffa8')]:
        dot(c, 68, 43, r)
    for x, y, r in [(60, 40, 3), (74, 50, 4), (69, 48, 2), (75, 36, 1)]:
        dot('#d4f592', x, y, r)
    hills(67, '#376460', 13)
    hills(67, '#203b42', 8)
    dark = '#111529'
    for x, y, r in [(106, 48, 10), (124, 43, 9), (113, 33, 6)]:
        box(dark, x-r, y, x+r, 65)
        poly(dark, x-r-3, y, x+2, y-15, x+r+3, y)
        line('#273339', x-r-3, y, x+2, y-15)
        for i in (-3, 2):
            box('#e77330', x+i, y+2, x+i+1, y+6)
            line('#ffe66c', x+i, y+2, x+i, y+5)
        line(dark, x+2, y-18, x+2, y-13)
    for x in (103, 126):
        line('#3f3b47', x-4, 64, x-4, 55, x, 51, x+4, 55, x+4, 64)
        box('#cc5932', x-2, 56, x+2, 60)
        line('#ffbb58', x-1, 56, x-1, 60)
        line(dark, x, 56, x, 61)
    for x, y in [(47, 39), (57, 32), (75, 45)]:
        line('#203542', x-4, y, x-1, y+1, x, y+3, x+1, y+1, x+4, y)
    sea(68, ['#416657', '#143c3c', '#0d292b', '#080f20'], 68, '#b9eb7a')
    for x, y, s in [(1, 92, 1), (178, 105, -1), (-7, 307, 1), (188, 326, -1)]:
        for i in range(8):
            u, v = x+rand(4, 41)*s, y-rand(55, 113)
            line(dark, x, y-33, x+s*12, v+15, u, v, u+5*s, v-13, w=3)
            line(dark, x, y-18, x+s*rand(12, 38), y+rand(-1, 1), w=3)
            for j in range(6):
                a = u+rand(-12, 12)
                line(pick(['#162631', '#233839']), a, v, a, v+rand(6, 34))
                dot('#153234', a, v, 8, 5)
                dot('#0c1925', a, v-3, 7, 6)
        poly(dark, x-s*15, y, x-s*8, y-134, x+s*16, y-111,
             x+s*5, y-73, x+s*13, y-48, x+s*7, y-29, x+s*19, y)
        line('#273039', x+s*14, y-5, x+s*4, y-28, x+s*9, y-48, x+s*3, y-60)
        for u in [4, 9]:
            line('#fbd268', x+s*u, y-38, x+s*(u+1), y-39)
        dot(dark, x, y, 28, 5)
        for _ in range(16):
            u, v = x+rand(0, 31)*s, y+rand(-4, 4)
            line('#335449', u, v, u+6, v)
    for x, y in [(18, 131), (162, 151), (38, 278), (141, 295)]:
        dot('#23534c', x, y, 7, 8)
        dot('#58af8c', x, y, 4, 5)
        poly('#a4ebae', x-3, y+2, x-2, y-3, x+3, y-10, x+1, y-4, x+3, y+2, x, y+4)
        for u in [-1, 1]:
            line(dark, x+u, y-1, x+u, y+1)
    for _ in range(95):
        x, y = pick([0, 180])+rand(-45, 45), rand(32, 319)
        dot('#465c3b', x, y, 1)
        dot('#f6f67c', x, y)


def beach():
    gradient((0, '#332671'), (28, '#d04989'), (55, '#ff9666'), (66, '#ffe682'))
    clouds('#b7447b', '#ff9468')
    dot('#ffb847', 85, 55, 22)
    dot('#fff599', 85, 55, 19)
    for y in [52, 56, 59, 61, 64]:
        line('#ff9165', 65, y, 105, y)
    poly('#754271', 99, 65, 121, 56, 131, 55, 143, 41, 155, 54, 180, 61, 180, 66)
    poly('#392958', 0, 49, 24, 51, 48, 61, 68, 65, 0, 65)
    sea(65, ['#319dab', '#0a616e', '#063953', '#0b2d47'], 85, '#ffdd64')
    for x, y in [(120, 36), (113, 32), (128, 29)]:
        line('#4e2352', x-4, y, x-1, y, x, y+2, x+2, y, x+4, y)
    for x, y in [(115, 67), (51, 72)]:
        poly('#481f4c', x-7, y, x+7, y, x+4, y+3, x-4, y+3)
        poly('#ffdea1', x, y-14, x, y-1, x-6, y-1)
        poly('#f5726f', x+2, y-10, x+2, y-1, x+6, y-1)
    for x in range(180):
        y = round(300 - .004*(x-90)**2 + 5*sin(x*.09)+sin(x*.4))
        for k in range(-9, 55):
            c = ['#11465a', '#1a6172', '#228b97', '#51acac', '#b7d7ba',
                 '#f5edd0', '#efac80', '#d58372', '#c36c65', '#9e5063'][min(9, (k+9)//2)]
            if k > 10 and rand(0, 14) == 0:
                c = pick(['#ce736c', '#7e445e'])
            dot(c, x, y+k+rand(0, 1) if -3 < k < 4 else y+k)
    for x, y, s in [(25, 27, 1), (159, 34, -1), (9, 275, 1), (179, 264, -1)]:
        trunk = '#201939'
        line(trunk, x-s*29, y+86, x-s*19, y+42, x-s*9, y+14, x, y, w=7)
        line('#753453', x-s*26, y+86, x-s*16, y+42, x-s*6, y+14, x, y)
        for dx, dy in [(-37, -3), (-32, 18), (18, -12), (32, -5), (40, 12), (18, 25), (-11, 25)]:
            for i in range(30):
                t = i/30
                u, v = x+int(s*dx*t), y+int(dy*t-10*sin(pi*t))
                h = round(sin(pi*t)*rand(4, 11))
                line('#122639', u, v, u+int(dx*s*.09), v+h, w=2)
                line('#175052', u, v, u+1, v+h//3)
        for u in [-3, 0, 3]:
            dot('#431f38', x+u, y+rand(0, 4), 3)
    for x, y in [(0, 311), (163, 314), (177, 302)]:
        for _ in range(12):
            u, v = x+rand(-26, 26), y-rand(2, 23)
            poly('#132437', x, y+12, u, v, u+6, v+3, x+5, y+12)
            line('#167274', x, y+8, u, v)
        for i in range(5):
            dot('#fc4467', x+round(5*cos(i*1.26)), y+round(5*sin(i*1.26)), 4)
        dot('#ffd777', x, y, 3)
    for x, y in [(35, 305), (127, 317)]:
        poly('#ff834d', *[(x+int(r*cos(i*pi/5)), y+int(r*sin(i*pi/5)))
                          for i, r in enumerate([10, 4]*5)])
        dot('#ffce78', x, y, 2)


def tub():
    for y in range(-15, 65, 24):
        for x in range(-6, 180, 24):
            c = pick(['#707fba', '#6878ac', '#738bc0'])
            box('#434977', x, y, x+23, y+23)
            box('#b7cde2', x+1, y+1, x+22, y+22)
            box(c, x+2, y+3, x+22, y+22)
            line('#879dce', x+3, y+9, x+9, y+3)
    sea(64, ['#4eacd0', '#225085', '#182f58', '#192545'], 86, '#90cbfb')
    for u, c in [(0, '#535a95'), (2, '#8699be'), (5, '#e5f5f5'), (8, '#b2dbef'),
                 (10, '#7da3c9'), (12, '#506994'), (14, '#2d5480')]:
        draw.rounded_rectangle((u-9, 50+u, 188-u, 328-u), radius=30, outline=c, width=3)
    for x, y, c in [(19, 30, '#eb759f'), (36, 37, '#f8b54d'), (150, 26, '#45b1a9')]:
        box('#3b426f', x-3, y-6, x+3, y+4)
        box('#ffcfa6', x-3, y-5, x+3, y-3)
        draw.rounded_rectangle((x-8, y, x+8, 53), radius=4, fill=c, outline='#453660')
        line('#fff5d5', x-5, y+3, x-5, y+8)
        dot('#ffeac1', x, 44, 5)
        dot(c, x, 44, 3)
    for x in [67, 111]:
        dot('#444373', x, 47, 9)
        dot('#a0bee0', x, 46, 7)
        box('#deefff', x-8, 42, x+8, 45)
        box('#deefff', x-2, 36, x+2, 51)
        dot('#fc586e' if x == 67 else '#347add', x, 44, 3)
    for r, c in [(14, '#343c65'), (12, '#d7eaf9'), (10, '#768bad')]:
        dot(c, 89, 42, r)
    for x, w, c in [(81, 16, '#313c63'), (82, 14, '#6074a4'), (83, 10, '#9dbfd9'),
                    (84, 3, '#e2fcff'), (91, 2, '#7794bc')]:
        box(c, x, 37, x+w, 62)
        dot(c, x+w//2, 37, w//2, 4)
    box('#374c75', 80, 58, 98, 65)
    box('#c6e5ee', 81, 59, 97, 61)
    box('#76b5d4', 84, 66, 94, 79)
    for x in (84, 86, 93):
        line('#d2f7fc', x, 66, x, 81)
    for r in (10, 17, 25):
        draw.ellipse((89-r, 81-r//4, 89+r, 81+r//4), outline='#6eb6ce')
    for x, y, w, h in [(89, 80, 10, 2), (12, 64, 30, 9), (162, 68, 30, 10),
                       (3, 104, 8, 18), (175, 147, 6, 24), (3, 247, 7, 18),
                       (17, 309, 27, 12), (152, 315, 31, 10), (177, 286, 11, 21)]:
        balls = [(x+rand(-w, w), y+rand(-h, h), rand(3, 8)) for _ in range(36)]
        for offset, c in [(5, '#5085b4'), (3, '#90c5e6'), (1, '#b7e6ef'), (-2, '#d4f0ff')]:
            for u, v, r in balls:
                dot(c, u, v+offset, r)
        for u, v, r in balls[::2]:
            dot('#b8dcf3', u, v-2, r//2)
            dot('#edfaff', u, v-3, r//2)
    for _ in range(55):
        x, y = pick([0, 179])+rand(-33, 33), rand(77, 319)
        r = rand(2, 7)
        for a, b, c in [(0, 360, '#5577ad'), (30, 96, '#cc95d7'), (182, 275, '#8cdef9')]:
            draw.arc((x-r, y-r, x+r, y+r), a, b, fill=c)
        dot('#d1fbff', x-r//2, y-r//2, int(r > 4))
    draw.rounded_rectangle((123, 292, 152, 307), radius=7, fill='#bd5482')
    draw.rounded_rectangle((123, 290, 152, 303), radius=6, fill='#fa87ab')
    draw.rounded_rectangle((126, 292, 149, 301), radius=5, outline='#ffd0cf')
    line('#fff3dc', 128, 293, 136, 293)


if __name__ == '__main__':
    for seed, scene in enumerate((koi, space, swamp, beach, tub)):
        rng.seed(seed)
        scene()
        canvas.save(OUT / (scene.__name__ + '.png'))
