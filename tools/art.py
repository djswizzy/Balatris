"""Rebuild original art from the repository root with Python + Pillow."""

from PIL import Image, ImageDraw
from math import sin, cos, pi
from random import Random

rng = Random(633)
ink = "#191634"
gold = "#ffcb64"
white = "#fff2ce"
mint = "#66f4ce"


def canvas(w, h):
    global im, d
    im = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(im)


def save(name):
    im.save("art/" + name + ".png")


def poly(p, c, outline=None):
    d.polygon(p, c, outline)


def rect(x, y, w, h, c):
    d.rectangle((x, y, x + w - 1, y + h - 1), c)


def disk(x, y, r, c, o=None):
    d.ellipse((x - r, y - r, x + r, y + r), c, o)


def star(x, y, r, c=white):
    poly(
        [
            (x, y - r),
            (x + 1, y - 1),
            (x + r - 1, y),
            (x + 1, y + 1),
            (x, y + r),
            (x - 1, y + 1),
            (x - r + 1, y),
            (x - 1, y - 1),
        ],
        c,
    )


def radial(x, y, r, n, angle=-pi / 2):
    return [
        (
            round(x + cos(angle + 2 * pi * j / n) * r),
            round(y + sin(angle + 2 * pi * j / n) * r),
        )
        for j in range(n)
    ]


def face(x, y):
    for k in (-1, 1):
        rect(x + k * 6 - 1, y - 2, 3, 5, ink)
        rect(x + k * 6 - 1, y - 2, 1, 1, white)
        rect(x + k * 9 - 1, y + 3, 3, 2, "#fb7569")
    d.line((x - 2, y + 3, x, y + 5, x + 2, y + 3), ink)


def cat():
    # ears, cheeks and a gold crescent
    for k in [-1, 1]:
        poly([(30 + k * 20, 16), (30 + k * 18, 38), (30 + k * 4, 26)], ink)
        poly([(30 + k * 18, 21), (30 + k * 15, 34), (30 + k * 9, 26)], "#ce6884")
    d.ellipse((11, 23, 49, 48), ink)
    for k in (-1, 1):
        poly(
            [
                (30 + k * 17, 32),
                (30 + k * 23, 36),
                (30 + k * 17, 36),
                (30 + k * 22, 41),
                (30 + k * 10, 43),
            ],
            ink,
        )
        x = 30 + k * 9
        disk(x, 35, 5, gold)
        disk(x, 34, 4, "#ffe793")
        rect(x - 1, 30, 3, 9, ink)
        rect(x - 2, 31, 2, 2, "white")
        rect(x + k * 3 - 2, 41, 4, 1, "#e56c76")
        d.line((30 + k * 15, 38, 30 + k * 24, 35), white)
        d.line((30 + k * 15, 39, 30 + k * 23, 41), white)
    poly([(28, 38), (32, 38), (30, 40)], "#ff9282")
    d.line((26, 41, 28, 42, 30, 40, 32, 42, 34, 41), white)
    disk(30, 28, 3, gold)
    disk(31, 26, 3, ink)
    poly(
        [
            (11, 25),
            (17, 21),
            (26, 8),
            (39, 5),
            (46, 11),
            (36, 11),
            (40, 21),
            (49, 25),
            (42, 26),
            (21, 26),
        ],
        "#423577",
        ink,
    )
    poly([(17, 23), (26, 9), (39, 6), (28, 12), (23, 22)], "#7265bc")
    poly([(19, 20), (39, 17), (40, 20), (17, 23)], "#ff7762")
    star(30, 19, 4, gold)
    star(44, 12, 4, white)
    poly([(19, 46), (30, 48), (41, 46), (37, 51), (23, 51)], "#ff685d", ink)
    disk(30, 50, 3, gold, ink)
    rect(30, 50, 1, 2, ink)


def draw_symbol(i):
    if i == 0:
        cat()
    if i == 1:
        for x, y in radial(30, 29, 22, 12):
            p = radial(x, y, 5, 4)
            poly(p, gold, ink)
        disk(30, 29, 16, "#ff784d", ink)
        disk(30, 27, 14, gold)
        face(30, 28)
    if i == 2:
        disk(30, 28, 17, "#b965f3", ink)
        disk(29, 26, 15, "#f795b6")
        d.arc((14, 16, 44, 34), 5, 155, "#ffcd91", 4)
        d.arc((14, 8, 44, 26), 5, 155, "#ffcd91", 3)
        for m, col, t in [(0, ink, 8), (1, gold, 5), (1, white, 2)]:
            d.arc((3 + m, 19 + m, 57 - m, 39 - m), -26, 202, col, t)
        star(45, 15, 5)
    if i == 3:
        poly([(4, 30), (30, 8), (56, 30), (30, 52)], gold, ink)
        poly([(8, 30), (30, 12), (52, 30), (30, 48)], ink)
        poly(
            [
                (9, 30),
                (18, 23),
                (30, 20),
                (42, 23),
                (51, 30),
                (42, 37),
                (30, 40),
                (18, 37),
            ],
            white,
        )
        disk(30, 30, 10, mint, ink)
        disk(30, 30, 6, ink)
        star(33, 26, 4)
    if i == 4:
        poly(
            [
                (30, 49),
                (10, 29),
                (10, 19),
                (16, 13),
                (24, 13),
                (30, 19),
                (36, 13),
                (44, 13),
                (50, 19),
                (50, 29),
            ],
            "#d24161",
            ink,
        )
        poly(
            [
                (30, 43),
                (13, 27),
                (13, 20),
                (18, 15),
                (23, 15),
                (30, 22),
                (37, 15),
                (43, 15),
                (48, 21),
                (48, 26),
            ],
            "#ff786c",
        )
        star(21, 22, 6)
        star(40, 29, 3)
    if i == 5:
        d.rounded_rectangle((18, 29, 42, 49), 8, white, ink)
        d.rounded_rectangle((23, 29, 37, 36), 3, "#dc9973")
        face(30, 40)
        poly(
            [
                (8, 31),
                (9, 21),
                (20, 12),
                (30, 9),
                (40, 12),
                (51, 21),
                (52, 31),
                (45, 34),
                (15, 34),
            ],
            "#e44857",
            ink,
        )
        for x, y, r in [(16, 25, 4), (30, 16, 6), (44, 25, 4), (29, 29, 2)]:
            disk(x, y, r, white)
    if i == 6:
        disk(30, 26, 18, "#d4b995", ink)
        disk(30, 24, 16, white)
        rect(19, 35, 23, 12, ink)
        for x in range(21, 41, 5):
            rect(x, 35, 4, 10, white)
        for x in [22, 38]:
            disk(x, 28, 6, ink)
            star(x, 28, 4, "#ff866a")
        poly([(30, 33), (27, 37), (33, 37)], ink)
    if i == 7:
        disk(29, 29, 19, white, ink)
        disk(29, 29, 17, gold)
        disk(36, 23, 16, bg)
        star(37, 24, 8)
        star(48, 16, 4, mint)
        star(19, 34, 4)
    if i == 8:
        poly([(7, 23), (17, 12), (43, 12), (53, 23), (30, 48)], mint, ink)
        for p, c in [
            ([(8, 23), (21, 23), (30, 46)], "#2586b0"),
            ([(21, 23), (30, 13), (39, 23)], white),
            ([(39, 23), (52, 23), (30, 46)], "#3558ac"),
            ([(21, 23), (39, 23), (30, 46)], "#56bbef"),
        ]:
            poly(p, c)
        star(19, 20, 6)
    if i == 9:
        disk(30, 34, 16, white, ink)
        rect(22, 13, 17, 16, white)
        rect(20, 11, 21, 5, ink)
        rect(23, 9, 15, 5, "#d68153")
        d.chord((16, 20, 44, 48), -18, 198, "#9961e6")
        disk(28, 38, 3, "#e49fff")
        disk(35, 23, 2, "#ac75f3")
        star(20, 30, 5)
    if i == 10:
        poly(
            [(31, 7), (46, 7), (34, 25), (47, 25), (20, 53), (26, 32), (13, 32)],
            gold,
            ink,
        )
        poly([(32, 9), (42, 9), (22, 29), (17, 29)], white)
        star(43, 37, 5)
    if i == 11:
        poly(
            [(8, 15), (21, 27), (30, 11), (39, 27), (52, 15), (46, 44), (14, 44)],
            gold,
            ink,
        )
        rect(14, 39, 33, 4, "#e17747")
        for x, y in [(9, 15), (30, 11), (51, 15)]:
            disk(x, y, 3, white, ink)
        poly(radial(30, 31, 6, 4), "#fa5664", ink)
        star(20, 30, 4)
        star(40, 30, 4)


palette = [
    "1e909a",
    "bd4b58",
    "4e49ac",
    "458696",
    "973c6e",
    "388775",
    "674d9b",
    "304993",
    "436099",
    "903987",
    "bd5547",
    "ab4277",
]
for i in range(12):
    canvas(61, 61)
    bg = "#" + palette[i]
    rect(0, 0, 61, 61, bg)
    for j in range(24):
        poly(
            [
                (30, 30),
                radial(30, 30, 51, 48)[2 * j],
                radial(30, 30, 51, 48)[2 * j + 1],
            ],
            tuple(int(c * 0.88) for c in im.getpixel((30, 0))[:3]),
        )
    disk(30, 29, 26, bg, gold)
    disk(30, 29, 23, bg)
    for j in range(60):
        x, y = rng.randrange(61), rng.randrange(61)
        if (x - 30) ** 2 + (y - 30) ** 2 > 18**2:
            star(x, y, rng.choice([1, 1, 1, 2, 3]), rng.choice([white, gold, mint]))
    draw_symbol(i)
    for x in [4, 56]:
        for y in [4, 56]:
            star(x, y, 4, gold)
    save("joker%d" % i)
    if i == 0:
        im.resize((488, 488), Image.Resampling.NEAREST).resize((512, 512)).save(
            "art/icon.png"
        )
# Chunky custom beveled lettering with stepped gold inlay and extruded red sides
letters = {
    "B": ["111110", "110011", "110011", "111110", "110011", "110011", "111110"],
    "A": ["011110", "110011", "110011", "111111", "110011", "110011", "110011"],
    "L": ["1100", "1100", "1100", "1100", "1100", "1100", "1111"],
    "T": ["111111", "111111", "001100", "001100", "001100", "001100", "001100"],
    "R": ["111110", "110011", "110011", "111110", "111100", "110110", "110011"],
    "I": ["1111", "0110", "0110", "0110", "0110", "0110", "1111"],
    "S": ["011111", "110000", "110000", "011110", "000011", "000011", "111110"],
}
from PIL import ImageFilter

canvas(222, 50)
x = 5
for n, l in enumerate("BALATRIS"):
    y = 4 + [6, 3, 1, 0, 0, 1, 3, 6][n]
    for row, line in enumerate(letters[l]):
        for col, v in enumerate(line):
            if v == "1":
                rect(x + col * 4, y + row * 4, 4, 4, white)
    x += 4 * len(line) + 5
mask = im.getchannel("A")
canvas(222, 50)
for shift, expand, col in [
    (6, 7, ink),
    (4, 7, ink),
    (0, 7, ink),
    (5, 5, "#9f3457"),
    (3, 5, "#e05050"),
    (1, 5, "#ff8852"),
    (0, 3, "#62274a"),
    (1, 1, "#ec8543"),
    (0, 1, gold),
    (-2, 1, "#ffe098"),
    (-5, 1, white),
]:
    border = mask.filter(ImageFilter.MaxFilter(expand))
    if shift < 0:
        from PIL.ImageChops import multiply, offset

        border = multiply(mask, offset(mask, 0, shift))
        shift = 0
    im.paste(col, (0, shift, 222, 50 + shift), border)
for y in range(1, 45):
    for x in range(222):
        if mask.getpixel((x, y)) and not mask.getpixel((x, y - 1)):
            rect(x, y, 1, 1, "#ffffff")
save("logo")
