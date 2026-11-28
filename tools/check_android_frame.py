from PIL import Image
import sys
im = Image.open(sys.argv[1]).convert("RGB")
w,h=im.size
im=im.crop((int(w*.1),int(h*.15),int(w*.9),int(h*.85)))
pixels=list(im.getdata())
bright=sum(max(p)>35 for p in pixels)/len(pixels)
colors=len(set(pixels))
print(f"visible fraction={bright:.3f}, unique colors={colors}")
assert bright > .10 and colors > 100, "Black or uniform game frame"
