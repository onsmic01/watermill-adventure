"""Windfield · render six taller, denser 2D sprites with the Meadow_03 primitives."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import json
import numpy as np

here = Path(__file__).resolve().parent
# Load the library drawing definitions only, skipping its GLB exporter and batch runner.
source = (here.parent/'Meadow_03'/'generate.py').read_text(encoding='utf-8')
exec(source.split('def export(')[0])
X = rad(0)
B = V([112.,91.,73.])
H = 2.986
scale = 176
view = V([[1,0],[0,-.65],[0,.76]])
names = ['阔冠古橡','迎风松','河岸垂柳','高白桦','双杈野果树','层峰云杉']
heights = [4.48,4.31,4.49,4.53,4.43,4.53]
gaps = [2.65,2.69,2.56,2.70,2.60,2.63]

def build(i, stem_factor=1.):
    global faces, tint
    R.seed(4189+i)
    tint = V([(4,5,6),(-8,1,5),(0,4,2),(6,9,1),(12,4,-4),(-11,-6,4)][i])
    bark = V([209.,205.,181.]) if i==3 else B
    width = [.275,.183,.212,.108,.216,.16][i]
    top = heights[i]
    dx = [-.15,1.36,-.39,.18,.06,0][i]
    faces = []
    def tuft(x,y,z,r,h,light,kind=0):
        mass(V([x,y,z]),r,h,light,kind)
    if i==5:
        for j in range(14):
            r=1.56-.104*j
            for k in range(12):
                d=rad(T*k/12+2.4*j)
                a=Y*(.315*j)
                end=a+(d-Y*.32)*r*U(.76,1.12)
                rod(a,end,.032,.008,B)
                for _ in range(65):
                    t=U(0,1)
                    p=a+(end-a)*t+np.cross(d,Y)*U(-.24,.24)*r*(1-t)
                    blade(p,p+(d*.62+np.cross(d,Y)*U(-.47,.47)+Y*U(-.3,.63))*max(.32,r*.47),.062*max(1,r),green(1.25+t*1.6+.11*j-d[0]*.82+U(-.58,.65)),arc=.046)
        tuft(0,4.12,0,.33,.68,3,2)
    else:
        for j in range([25,21,24,19,21][i]):
            d=rad(2.4*j)
            if i==0:
                x,y,z=d[0]*1.47,.28*d[2]+U(-.27,.34),d[2]*.82
                if j>=13: x,y,z=d[0]*.94,.98+U(-.26,.3),d[2]*.48
                if j>=21: x,y,z=d[0]*.45-.27,1.83+U(-.2,.23),d[2]*.32
                r,h,kind=U(.78,1.02),.94,0
            if i==1:
                band=j//7
                x,y,z=[-1.32,.82,.19][band]+d[0]*.87,band*1.28+U(-.08,.09),d[2]*.16
                r,h,kind=.64,.32,0
            if i==2:
                x,y,z=d[0]*1.29,U(-.23,.18),d[2]*.68
                if j>11: x,y,z=d[0]*.93,.86,d[2]*.53
                if j>19: x,y,z=d[0]*.41,1.48,d[2]*.25
                r,h,kind=.705,.82,1
            if i==3:
                x,y,z=d[0]*(.97-.044*j),j*.218,d[2]*.26
                r,h,kind=U(.39,.55),.71,2
            if i==4:
                x,y,z=(-1.09 if j%2 else .97)+d[0]*.63,(.83 if j%2 else 0)+U(-.27,.29)+max(0,j-12)*.163,d[2]*.42
                r,h,kind=.78,.86,0
            c=V([x,y,z])
            mid=c*.6-Y*(.33 if i!=3 else .04)
            rod(-Y*.38,mid,.091 if i!=3 else .044,.049,bark)
            rod(mid,c,.052,.018,bark)
            tuft(x,y,z,r,h,2.58-.53*d[0]+.19*y,kind)
            if i==4:
                for k in range(5):
                    e=rad(U(.3,2.85))
                    p=c+e*.81-Y*U(.2,.58)
                    rod(c,p,.011,.007,B)
                    for l in range(8):
                        a,b=p+rad(T*l/8)*.059,p+rad(T*(l+1)/8)*.059
                        col=V([186.,73.,43.])*(.92-.19*cos(T*l/8))
                        tri(a,b,p+Y*.083,col)
                        tri(b,a,p-Y*.096,col*.79)
    # Calibrate lowest leaf and main stem separately in projected character heights.
    foliage=V([f[:3] for f in faces if f[3][1]>f[3][0]])
    lift=gaps[i]+(foliage@view)[...,1].max()/.65
    faces=[(a+X*dx+Y*lift,b+X*dx+Y*lift,c+X*dx+Y*lift,k) for a,b,c,k in faces]
    def axis(t):
        bend=[.105,.19,.22,.035,.12,.016][i]
        return X*(dx*t+sin(t*2*pi)*bend)+Y*t*top
    for j in range(6):
        rod(Y*width*2,rad(j*T/6+.3)*width*2.26,width*.72,.009,bark)
    width *= stem_factor
    for j in range(9):
        a,b=axis(j/9),axis((j+1)/9)
        rod(a,b,width*(1-.068*j),width*(.955-.068*j),bark)
        if i==3:
            for t in [.18,.75]:
                p=a+(b-a)*t
                rod(p,p+Y*U(.016,.043),width*(1.02-.068*j),width*(1.01-.068*j),B)
    if i==5:
        rod(axis(.85),Y*(lift+4.13),width*.59,.018,bark)
    else:
        rod(axis(.68),X*dx+Y*(lift-.36),width*.56,width*.39,bark)
        if i in [0,1,2,4]:
            for side in [-1,1]:
                a=axis((gaps[i]-.12)/top)
                b=a+X*side*(.52 if i!=1 else .36)+Y*(.58 if side>0 else .41)
                c=X*(dx+side*[1.21,.88,.79,0,.94][i])+Y*(lift+(1.26 if i==1 and side>0 else .0))
                rod(a,b,width*.63,width*.44,bark)
                rod(b,c,width*.47,.037,bark)
    return lift

def render(i, output=here, stem_factor=1.):
    lift=build(i, stem_factor)
    P=V([f[:3] for f in faces])
    xy=P@view*(scale/.65)
    low=xy.min((0,1))
    size=np.ceil(xy.max((0,1))-low+64).astype(int)
    origin=32-low
    im=Image.new('RGBA',tuple(size*3))
    draw=ImageDraw.Draw(im)
    for j in np.argsort(P.mean(1)@V([0,.76,.65])):
        draw.polygon(((xy[j]+origin)*3).flatten().tolist(),tuple(faces[j][3].clip(0,255).astype(int)))
    im=im.resize(tuple(size),Image.Resampling.LANCZOS)
    key=f'{i+1:02}_{names[i]}'
    im.save(output/(key+'.png'))
    assert im.getbbox()[0]>20 and im.getbbox()[1]>20
    print(key,im.size,round(lift,2))
    return dict(name=key,root_px=origin.round().astype(int).tolist(),stem_H=heights[i],clear_H=gaps[i])

if __name__=='__main__':
    rows=[render(i) for i in range(6)]
    (here/'trees.json').write_text(json.dumps(dict(H=H,pixels_per_H=scale,trees=rows),indent=2,ensure_ascii=False)+'\n',encoding='utf-8')
