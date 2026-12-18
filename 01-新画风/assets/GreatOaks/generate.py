"""Large oak sprite studies in the Meadow_03 palette, all heights in Rowan units."""
from pathlib import Path
import json
from PIL import Image, ImageDraw, ImageFont
import numpy as np

here = Path(__file__).resolve().parent
library = (here.parent/'Meadow_03'/'generate.py').read_text(encoding='utf8')
exec(library.split('def export(')[0])
view=V([[1,0],[0,-.65],[0,.76]])
X=rad(0)
bark=V([112.,91.,73.])
scale=176
# name, projected height, clearance, trunk radius, trunk x at successive joints,
# fork height and hand placed foliage lobes (x relative to fork, height, radius).
specs=[
 ('穹顶',11.35,2.66,.33,[0,.08,.03,-.09,-.18],2.46,
 [(-1.63,.56,.91),(-.91,.19,1.04),(.22,0,1.07),(1.46,.47,1.05),(-1.1,1.89,.96),(.78,1.84,1.1),(-.27,2.65,1.03)]),
 ('双峰',11.12,2.62,.34,[0,-.18,-.12,.07,.32],1.43,
 [(-1.83,1,.88),(-1.36,2.3,1.05),(-.74,.58,.89),(.18,.04,.89),(1.34,1,1.1),(1.78,2.93,.98),(2.09,1.67,.86)]),
 ('右展',10.92,2.69,.295,[0,.22,.67,1.06,1.24],2.25,
 [(-1.4,.13,.91),(-.55,.8,.9),(.43,1.66,1.06),(.68,.04,.95),(1.65,1.12,1.1),(2.46,1.98,.95),(1.23,2.52,.87)]),
 ('层伞',10.75,2.58,.36,[0,.04,-.13,-.14,-.04],2.28,
 [(-2.31,.46,.84),(-1.42,.74,1.04),(-.42,.94,1.07),(.85,.75,1.05),(2.13,.56,.96),(-.56,2.45,.91),(.48,2.43,.96)]),
 ('弯月',11.44,2.68,.31,[0,.19,-.22,-.88,-1.02],2.56,
 [(-1.93,.24,.95),(-1.32,1.62,1.04),(-.66,2.82,1.02),(.32,2.09,1.01),(.3,.76,1.04),(1.48,.05,.82)]),
 ('三杈',11.52,2.57,.37,[0,-.1,.03,.13,.23],1.65,
 [(-2.09,.38,1.02),(-1.5,1.13,.89),(-.37,1.07,.96),(-.35,2.94,1.1),(.71,1.78,.87),(1.67,.05,1.01),(2.18,.81,.88)]),
 ('高脊',11.97,2.70,.30,[0,-.06,-.12,.14,.14],2.6,
 [(-1.24,.62,.88),(-.49,.15,.95),(.72,.49,1.06),(1.22,1.74,.85),(-.78,2.18,1.02),(.05,3.11,1.04),(.46,3.87,.75)]),
 ('横枝',10.89,2.64,.35,[0,-.14,-.37,-.26,-.29],1.97,
 [(-2.51,.0,.8),(-1.68,.31,.91),(-.48,1.47,1.07),(.64,.72,1.14),(1.8,.83,.96),(.01,2.62,1.03),(1.27,2.16,.93)]),
 ('偏峰',11.62,2.61,.32,[0,.18,.39,.12,-.25],2.1,
 [(-1.7,1.77,1.03),(-1.18,3.1,1.06),(-.75,.02,1.04),(-.07,1.69,1.05),(.83,1.17,.91),(1.82,.8,1.05),(1.17,.05,.76)]),
 ('老桩双冠',11.33,2.66,.39,[0,-.21,-.24,-.04,.42],1.24,
 [(-1.97,.03,1.02),(-1.72,1.23,.96),(-.94,.57,.92),(.31,1.96,1.04),(.99,3.11,1.02),(1.76,1.81,1.11),(1.7,.53,.85)])]

def oak(i):
    global faces,tint
    name,height,gap,w,curve,fork,groups=specs[i]
    R.seed(9367+i)
    tint=V([4,5,6])
    faces=[]
    stem=4.52
    def axis(h):
        return X*np.interp(h,[0,1.05,2.2,3.31,stem],curve)+Y*h
    base=axis(fork)
    # Core and peripheral sprays; preserve the same pointed strokes and wind direction.
    for x,y,r in groups:
        for k in range(5):
            d=rad(T*k/4+.29*i)
            offset=(.53*r*d if k<4 else O)
            a=base[0]+x+offset[0]
            z=offset[2]+U(-.19,.19)
            c=V([a,y+.54*z+(.46 if k==4 else U(-.23,.19)),z])
            mass(c,r*U(.77,.99),r*U(.80,1.08),2.46-.23*x+.25*y-.51*z,0)
    xyz=V([f[:3] for f in faces])
    screen=-(xyz@view)[...,1]/.65
    bottom=screen.min()
    factor=(height-gap)/(screen.max()-bottom)
    xyz[:,:,1]+=(factor-1)*screen+gap-bottom*factor
    faces=[(*points,f[3]) for points,f in zip(xyz,faces)]
    for k in range(7):
        rod(axis(w*1.85),rad(k*T/7+.21*i)*w*U(1.92,2.42),w*.69,.009,bark)
    for j in range(10):
        rod(axis(j*stem/10),axis((j+1)*stem/10),w*(1-.064*j),w*(.956-.064*j),bark)
    for k,(x,y,r) in enumerate(groups):
        start=axis(fork+min(.88,.24*y))
        end=X*(base[0]+x)+Y*(gap+(y-bottom)*factor)
        elbow=start+X*(x*(.39+.19*sin(k+i)))+Y*(.58+.27*cos(k+i)+abs(x)*.24)
        if abs(x)<.5: elbow=axis(min(fork+1.43,stem))
        rod(start,elbow,w*.64,w*.43,bark)
        rod(elbow,end,w*.46,.043,bark)
    p=V([f[:3] for f in faces])
    coords=p@view*(scale/.65)
    anchor=32-coords.min((0,1))
    size=np.ceil(coords.max((0,1))+anchor+32).astype(int)
    img=Image.new('RGBA',tuple(size*2))
    draw=ImageDraw.Draw(img)
    for n in np.argsort(p.mean(1)@V([0,.76,.65])):
        draw.polygon(((coords[n]+anchor)*2).flatten().tolist(),tuple(faces[n][3].clip(0,255).astype(int)))
    img=img.resize(tuple(size),Image.Resampling.LANCZOS)
    key=f'{i+1:02}_{name}'
    img.save(here/(key+'.png'))
    print(key,size,flush=True)
    return dict(name=key,root_px=anchor.round().astype(int).tolist(),stem_H=stem,clear_H=gap,height_H=height)

if __name__=='__main__':
    trees=[oak(i) for i in range(len(specs))]
    (here/'trees.json').write_text(json.dumps(dict(H=2.986,pixels_per_H=scale,trees=trees),ensure_ascii=False,indent=2)+'\n',encoding='utf8')
