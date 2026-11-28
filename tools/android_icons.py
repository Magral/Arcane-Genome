from pathlib import Path
from PIL import Image
import sys, zipfile, io
root = Path("assets/icons")
sizes = dict(zip(("ldpi","mdpi","hdpi","xhdpi","xxhdpi","xxxhdpi"), (36,48,72,96,144,192)))
if len(sys.argv)==1:
    with Image.open(root/"arcane.png") as im:
        im.load()
        for n in sizes.values():
            im.convert("RGBA").resize((n,n), Image.Resampling.NEAREST).save(root/f"arcane_{n}.png")
else:
    with zipfile.ZipFile(sys.argv[1]) as apk:
        for density,n in sizes.items():
            names=[x for x in apk.namelist() if x.startswith("res/drawable-"+density) and x.endswith("/icon.png")]
            assert len(names)==1, (density,names)
            with Image.open(io.BytesIO(apk.read(names[0]))) as actual, Image.open(root/f"arcane_{n}.png") as expected:
                assert actual.size==(n,n), (density,actual.size)
                assert actual.convert("RGBA").tobytes()==expected.convert("RGBA").tobytes(), density
            print(f"{density}: {n}x{n}, pixels verified")
