"""Produce only the glyphs used by the UI from the OFL Noto Sans CJK SC collection."""

from pathlib import Path
from sys import argv

from fontTools import subset
from fontTools.ttLib import TTFont

base = Path(__file__).resolve().parents[1]
source = argv[1] if len(argv) > 1 else "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
font = TTFont(source, fontNumber=2, recalcTimestamp=False)
strings = "".join(p.read_text() for p in (base / "src").rglob("*.gd"))
strings += (base / "art/CREDITS.md").read_text()
chars = {ord(char) for char in strings} | set(range(32, 256))
opts = subset.Options()
opts.name_IDs = ["*"]
opts.name_languages = ["*"]
sub = subset.Subsetter(options=opts)
sub.populate(unicodes=chars)
sub.subset(font)
for entry in font["name"].names:
    if entry.nameID in [1, 3, 4, 6, 16]:
        entry.string = "ZLDeck".encode(entry.getEncoding())
font.save(base / "art/type/ZLDeck.otf")
