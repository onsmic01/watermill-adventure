from pathlib import Path
import sys, json
import numpy as np
from PIL import Image, ImageDraw, ImageFont
out = Path(__file__).resolve().parent
sys.path.insert(0, str(out.parent))
from generate import render

row = render(3, out, 1.15)
original = json.loads((out.parent/'trees.json').read_text(encoding='utf8'))['trees'][3]
assert row == original
images = [Image.open(folder/(row['name']+'.png')) for folder in (out.parent,out)]
a,b = map(np.asarray, images)
assert a.shape == b.shape and np.array_equal(a[:900],b[:900])
x,y=row['root_px']
def width(im):
    return (im[y-385:y-85,:,3]>127).sum(axis=1).mean()
print(width(a),width(b),width(b)/width(a),x,y)
board=Image.new('RGB',(1120,1120),'#e6ebe1')
draw=ImageDraw.Draw(board)
font=ImageFont.truetype('C:/Windows/Fonts/msyh.ttc',28)
for i,im in enumerate(images):
    pic=im.resize((520,round(520*im.height/im.width)),Image.Resampling.LANCZOS)
    board.paste(pic,(20+560*i,16),pic)
    draw.text((280+560*i,1054),['04   高白桦   /   原粗细','04   高白桦   /   加粗 15%'][i],font=font,anchor='ma',fill='#24483d')
board.save(out/'对照.png')
