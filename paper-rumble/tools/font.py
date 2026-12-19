"""Create the small bold UI font. Keeps OFL metadata. Needs fonttools."""
import sys
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools import subset
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = Path(__file__).resolve().parents[1]
source = Path(sys.argv[1]) if len(sys.argv)>1 else Path("C:/Windows/Fonts/NotoSansSC-VF.ttf")
font=TTFont(source)
chars=set(chr(i) for i in range(32,127))
chars.update("　，。：；！？、‘’“”「」【】《》（）×＋＊…·—↑←↓→↙↘↗↖─★☆∞♥◆■●○▽△▶◀")
for f in [*(ROOT/"game").rglob("*.gd"), ROOT/"tests"/"capture.gd"]:
    chars.update(c for c in f.read_text(encoding="utf-8") if ord(c)>127)
bad=chars-set(map(chr,font.getBestCmap()))
print("Chars",len(chars),"unsupported","".join(bad))
opts=subset.Options()
opts.name_IDs=["*"]
opts.name_languages=["*"]
opts.layout_features=["kern"]
opts.hinting=False
sub=subset.Subsetter(options=opts)
sub.populate(text="".join(sorted(chars)))
sub.subset(font)
instantiateVariableFont(font, {"wght":730},inplace=True)
for rec in font["name"].names:
    if rec.nameID in [1,2,3,4,6,16,17]:
        name={2:"Bold",17:"Bold",6:"PaperRing-Bold"}.get(rec.nameID,"Paper Ring")
        rec.string=name.encode(rec.getEncoding())
font.save(ROOT/"game/fonts/Interface.ttf")
