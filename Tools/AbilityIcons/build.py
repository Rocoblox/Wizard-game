"""Build ability icons for the 2-Element crafts.

    python Tools/AbilityIcons/build.py                  all
    python Tools/AbilityIcons/build.py Fireball IceWall only those
    python Tools/AbilityIcons/build.py --sheet Fire     only spells with that Element, plus a sheet
Output: out/<SpellId>.png (+ .svg); sheets out/_sheet_<name>.png (names under each icon).
"""
import io
import pathlib
import re
import sys

import resvg_py
from PIL import Image, ImageDraw, ImageFont

import forms
import specials
from fxlib import MATERIALS

HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE / "out"
BOOK = HERE.parent.parent / "src" / "server" / "Data" / "SpellBook.luau"
ELEMENTS = ["Fire", "Frost", "Lightning", "Wind", "Earth", "Water", "Shadow", "Light"]
MOVES = ["Strike", "Push", "Beam", "Orb", "Wall", "Rain", "Hook", "Dash"]


def read_book():
    s = BOOK.read_text(encoding="utf-8")
    s = s[: s.index("SpellBook.Recipes")]
    out = {}
    for m in re.finditer(r"\n\t(\w+) = \{(.*?)(?=\n\t\w+ = \{|\n\}\n)", s, re.S):
        blk = m.group(2)
        if "Shelved" in blk:
            continue
        pieces = re.findall(r'"(\w+)"', re.search(r"Pieces = \{([^}]*)\}", blk).group(1))
        if len(pieces) != 2:
            continue
        out[m.group(1)] = (re.search(r'Name = "([^"]*)"', blk).group(1), pieces)
    return out


def make(sid, pieces):
    if hasattr(specials, sid):
        return getattr(specials, sid)()
    elems = [p for p in pieces if p in ELEMENTS]
    moves = [p for p in pieces if p in MOVES]
    if len(elems) == 1 and len(moves) == 1:
        return forms.FORMS[moves[0]](MATERIALS[elems[0]]()).render()
    raise KeyError(f"no icon recipe for {sid} {pieces}")


def render(sid, pieces):
    svg = make(sid, pieces)
    (OUT / f"{sid}.svg").write_text(svg, encoding="utf-8")
    png = bytes(resvg_py.svg_to_bytes(svg_string=svg, width=512, height=512))
    (OUT / f"{sid}.png").write_bytes(png)
    return Image.open(io.BytesIO(png)).convert("RGBA")


def sheet(items, name, cols=4, cell=300):
    pad, lab = 16, 40
    rows = (len(items) + cols - 1) // cols
    im = Image.new("RGBA", (cols * (cell + pad) + pad, rows * (cell + lab + pad) + pad), (22, 24, 36, 255))
    dr = ImageDraw.Draw(im)
    try:
        font = ImageFont.truetype("arialbd.ttf", 22)
        small = ImageFont.truetype("arial.ttf", 15)
    except OSError:
        font = small = ImageFont.load_default()
    for i, (title, sub, icon) in enumerate(items):
        x = pad + (i % cols) * (cell + pad)
        y = pad + (i // cols) * (cell + lab + pad)
        im.alpha_composite(icon.resize((cell, cell), Image.LANCZOS), (x, y))
        dr.text((x + cell / 2, y + cell + 12), title, fill=(240, 240, 250), font=font, anchor="mm")
        dr.text((x + cell / 2, y + cell + 32), sub, fill=(170, 175, 200), font=small, anchor="mm")
    im.convert("RGB").save(OUT / f"_sheet_{name}.png", quality=92)


def main():
    OUT.mkdir(exist_ok=True)
    book = read_book()
    args = sys.argv[1:]
    name = "all"
    if args and args[0] == "--sheet":
        name = args[1]
        groups = {
            "elem_moves": lambda p: len([x for x in p if x in ELEMENTS]) == 1,
            "elem_elem": lambda p: all(x in ELEMENTS for x in p),
            "move_moves": lambda p: all(x in MOVES for x in p),
        }
        test = groups.get(name, lambda p: name in p)
        ids = [k for k, (_, p) in book.items() if test(p)]
    else:
        ids = args or list(book)
    items = []
    for sid in ids:
        title, pieces = book[sid]
        items.append((title, " + ".join(pieces), render(sid, pieces)))
        print("icon", sid)
    for page in range(0, len(items), 16):
        sheet(items[page:page + 16], f"{name}_{page // 16 + 1}" if len(items) > 16 else name)


main()
