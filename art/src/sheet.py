import sys
from PIL import Image
d,o=sys.argv[1:3]
s=Image.new('RGB',(1920,1080))
for i,v in enumerate(['night','day','dusk','eclipse']): s.paste(Image.open(f'{d}/{v}.ppm').resize((960,540)),((i%2)*960,(i//2)*540))
s.save(o,quality=90)
