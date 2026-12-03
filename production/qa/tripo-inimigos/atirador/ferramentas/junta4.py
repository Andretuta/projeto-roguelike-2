import sys
from PIL import Image
base=sys.argv[1]; ims=[Image.open(base+f".{a}.png").convert("RGB") for a in (0,90,180,270)]
w,h=ims[0].size; out=Image.new("RGB",(w*4,h))
for i,a in enumerate(ims): out.paste(a,(i*w,0))
out.save(base)
