"""Rasterize a weathered waystone in the fixed 42 degree meadow view."""
from pathlib import Path
here = Path(__file__).resolve().parent
source = (here.parent/'Meadow_03'/'generate.py').read_text(encoding='utf8')
exec(source.split('def export(')[0])
exec(source[source.index('X=rad(0);Z='):source.index('def trunk(')])
exec(source[source.index('def tuft('):source.index('def plant(')])
R.seed(7804)
tint=O
faces=[]
a=42*pi/180
b=.28
# 160 texels per projected world unit. Root is (560, 1120).
im=Image.new('RGBA',(2240,3040))
draw=ImageDraw.Draw(im)
def screen(x,y,z):
    return (1120+320*x,2240+320*(sin(a)*z-cos(a)*y))
def place(x,y,d=.69):
    return pt(x*cos(b)-d*sin(b)-y*.046,y,x*sin(b)+d*cos(b))
def p(x,y,d=.69): return screen(*place(x,y,d))
def poly(nodes,c):
    draw.polygon([p(*v) for v in nodes],c)
def mark(line,c,w):
    draw.line([p(*v) for v in line],c,width=round(320*w),joint='curve')
def cut(line,w=.052):
    mark([(x,y-.046) for x,y in line],'#c1c2aa',w*.84)
    mark(line,'#59665d',w)
def chips():
    for face in sorted(faces,key=lambda v: V(v[:3]).mean(0)@pt(0,sin(a),cos(a))):
        draw.polygon([screen(*q) for q in face[:3]],tuple(face[3].clip(0,255).astype(int)))
    faces.clear()
def moss(x,y,d,w,h,depth,light,n):
    for j in range(n):
        u=U(-1,1)
        size=U(.13,.29)*w**.44
        q=place(x+u*w,y+U(-.07,.06),d+U(-depth,depth)*(1-u*u)**.5)
        rock(q,pt(size,h*U(.49,1.12),size*.8),green(light+U(-.65,.56)),7)
        if j%5==0: tuft(q+Y*h*.5,.34,10)
def stone(x,y,d,w,h,depth,value):
    rock(place(x,y,d),pt(w,h,depth),S*value,8)
# Chipped shoulder, a deep notch and a long broken crown.
rim=[(-1.99,.18),(-1.91,2.12),(-1.75,2.34),(-1.88,2.66),(-1.84,5.97),
     (-1.65,6.42),(-1.21,6.64),(-.94,6.61),(-.52,7.1),(.35,7.26),
     (.54,7.09),(.51,6.76),(.91,6.64),(1.02,6.39),(1.48,6.32),
     (1.81,5.83),(1.86,4.2),(1.63,3.85),(1.87,3.45),(1.94,.32)]
for i in range(4,len(rim)-1):
    l,r=rim[i:i+2]
    c=['#bdc0ac','#d0cdb3','#b5b8a5','#c3c6b3'][i%4] if i<15 else ['#717b73','#5e6d69','#68766e','#515e5c'][i%4]
    poly([l,(*l,-.7),(*r,-.7),r],c)
    if i in [5,8,11,14,16,18]:poly([l,(*r,-.7),r],'#a4ad9b' if i<15 else '#596860')
poly(rim,'#a1a797')
poly([rim[0],rim[1],(-1.02,2.82),(.16,2.26),(1.83,3.49),rim[-1]],'#919d91')
poly([rim[3],rim[4],rim[5],rim[6],(-.86,5.2),(-1.15,3.4)],'#b4b9a5')
poly([rim[8],rim[9],(.43,6.62),(-.9,5.87)],'#b7bbaa')
poly([rim[14],rim[15],rim[16],rim[17],(1.18,4.16),(.66,5.8)],'#8c988c')
for i,(l,r) in enumerate(zip(rim,rim[1:])):
    q=(l[0]*.89,l[1]*.94+.17)
    t=(r[0]*.91,r[1]*.93+.2)
    poly([l,r,t,q],('#c4c7af' if i%3 else '#b5baa7') if i<10 else ('#79877d' if i%2 else '#889389'))
# A worn recessed border and a four-point wind rose carved into the slab.
cut([(-1.44,1.16),(-1.44,2.04)])
cut([(-1.44,2.79),(-1.44,5.59),(-.86,6.14),(.18,6.14)])
cut([(.98,5.99),(1.39,5.57),(1.39,4.42)])
cut([(1.39,3.27),(1.39,1.41)])
def polar(t,r):return (sin(t)*r,4.51+cos(t)*r)
for k in range(4):
    t=k*pi/2
    cut([polar(t+j*.1,.85) for j in range(3,14)],.071)
    tip=polar(t,1.34 if k%2==0 else 1.18)
    left=polar(t-.45,.42)
    right=polar(t+.45,.42)
    poly([tip,left,(0,4.51)],'#56665c')
    poly([tip,right,(0,4.51)],'#cdd0b6')
    mark([tip,right,(0,4.51),left,tip],'#68776a',.039)
poly([polar(k*pi/2,.21) for k in range(4)],'#465c52')
# Fragments of inscription and cracks with a sunlit lip.
for row in range(3):
    y=2.72-row*.42
    for k in range(7):
        if (row,k) in [(1,1),(2,0),(2,5),(2,6)]: continue
        x=-1.14+.34*k
        nick=U(-.15,.04)
        strokes=[[(0,-.18),(0,.1),(.16,nick),(.19,-.17)],
                 [(0,.07),(.1,-.14),(.21,.09)],[(0,.09),(.17,.07),(.03,-.16)],
                 [(.1,-.18),(.1,.09),(.21,-.02),(0,-.05)],
                 [(0,.07),(.21,-.17)],[(0,-.09),(.09,.09),(.19,-.09),(0,-.09)]]
        cut([(x+i,y+j) for i,j in strokes[(k*5+row*2)%6]],.044)
for line in [[(.54,7.08),(.28,6.33),(.37,6.04),(.14,5.68),(.26,5.34)],
             [(1.82,4.15),(1.18,3.66),(.95,3.71),(.57,3.15),(.17,3.09)],
             [(-1.85,2.29),(-1.32,2.49),(-1.18,2.29),(-.87,2.18),(-.61,1.58)],
             [(-1.31,2.5),(-1.15,2.91),(-.84,3.15)]]:
    cut(line,.04)
    poly([line[0],line[1],(line[0][0]-.14,line[0][1]-.14)],'#55605a')
for j in range(36):
    x,y=U(-1.54,1.48),U(.7,5.84)
    w=U(.025,.086)
    poly([(x-w,y),(x+w,y+.04),(x,y-w)],R.choice(['#89958b','#b5baa5','#78877e']))
# Broken plinth, exposed rubble and moss cushions.
poly([(-2.25,.06,1.02),(-2.17,.82,1.02),(1.96,.91,1.02),(2.19,.09,1.02)],'#79857d')
poly([(-2.17,.82,1.02),(-1.94,1.06,.68),(1.93,1.04,.68),(1.96,.91,1.02)],'#b7bca8')
poly([(1.96,.91,1.02),(2.22,.73,-.64),(2.3,.04,-.61),(2.19,.09,1.02)],'#596b64')
for x,y,d,w,h,z in [(-1.96,.04,.84,.8,1.1,.63),(1.87,0,1.1,.67,.75,.72),
    (2.46,0,.2,.58,.48,.54),(-1.27,0,1.39,.69,.64,.53),(-2.69,0,1.2,.31,.44,.42),
    (.71,0,1.4,.53,.4,.33),(-.57,0,1.57,.32,.36,.21)]:
    stone(x,y,d,w,h,z,U(.81,1.12))
chips()
for args in [(-.35,7.12,.05,.64,.26,.63,4.55,42),(-1.24,6.47,.17,.55,.29,.58,4.18,38),
             (-1.57,6.15,.65,.28,.31,.16,3.9,20),(1.14,6.31,.11,.44,.16,.52,3.74,24),
             (-1.8,1.02,1.02,.63,.27,.35,3.7,36),(-.86,.93,1.0,.5,.18,.17,3.69,22),
             (1.39,.88,.92,.55,.24,.21,3.46,27),(2.19,.48,.48,.41,.19,.35,3.16,18)]:
    moss(*args)
for x,y,length in [(-1.64,6.34,1.49),(-1.38,6.5,.79),(-.84,6.54,.53),(-.52,7.12,.43),
                   (1.26,6.35,.62),(1.44,6.29,1.17),(-1.74,1.12,.72),(1.57,1.01,.5)]:
    for j in range(18):
        t=j/18
        q=place(x+U(-.14,.14)*(1-t)+.05*sin(7*t),y-t*length,.78 if y>2 else 1.15)
        rock(q,pt(.18,.18,.11)*(1-t*.69),green(3.95-t*1.62+U(-.55,.47)),6)
for x,d in [(-2.44,.74),(-2.18,1.48),(-1.5,1.8),(-.82,1.6),(.98,1.64),(2.25,1.45),(2.59,.65)]:
    tuft(place(x,.02,d),U(.62,1.12),35)
chips()
im.resize((1120,1520),Image.Resampling.LANCZOS).save(here.parent.parent/'windfield/play/game/waystone.png')
