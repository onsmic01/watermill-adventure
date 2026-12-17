import numpy as np, random as R, math, struct,json
from math import sin,cos,pi,sqrt
from PIL import Image,ImageDraw
V=np.array
U=R.uniform
T=2*pi
Y=V([0,1.,0])
O=Y*0
wind=V([.72,0,-.69])
def rad(t):return V([cos(t),0,sin(t)])
pal=V([[21,54,50],[37,75,64],[62,101,79],[91,130,95],[132,164,112],[183,203,143],[215,222,158]])
def green(v):
 v=max(.01,min(5.99,v));i=int(v);return pal[i]+(v-i)*(pal[i+1]-pal[i])+tint
def tri(a,b,c,k):faces.append((a,b,c,k))
def blade(a,b,w,k,side=None,arc=0):
 d=b-a
 if side is None:side=rad(math.atan2(d[2],d[0])+pi/2)
 mid=a+d*.42+Y*arc
 l=mid-side*w;r=mid+side*w
 tri(a,l,b,k);tri(a,b,r,k*.936)
def rod(a,b,w,h,k):
 d=b-a;u=rad(math.atan2(d[2],d[0])+pi/2);v=np.cross(d,u);v/=np.linalg.norm(v)
 def off(i):return cos(i*T/7)*u+sin(i*T/7)*v
 for i in range(7):
  p,q=off(i),off(i+1);col=k*(.88-.17*p[0]+.15*p[1])
  tri(a+w*p,b+h*p,a+w*q,col);tri(b+h*p,b+h*q,a+w*q,col)
wood=V([105,88,70])
def flower(p,s,color=V([244,244,220])):
 for i in range(5):
  d=rad(i*T/5+.3);u=rad(i*T/5+.3+pi/2);k=color*U(.9,1.04)
  c=p+d*s*.57+Y*s*.16
  for j in range(7):
   def pt(t):return c+((d+Y*.28)*.49*cos(t)+u*.37*sin(t))*s
   tri(c,pt(T*j/7),pt(T*(j+1)/7),k)
 for j in range(8):tri(p+Y*s*.4,p+rad(T*j/8)*s*.31+Y*s*.2,p+rad(T*(j+1)/8)*s*.31+Y*s*.2,V([234,177,58]))
def mass(c,r,h,light,kind):
 for j in range(76):
  t=U(0,T);z=U(-.87,1);d=rad(t)*sqrt(1-z*z)
  base=c+d*r*.81+Y*h*z*.79
  val=light+z*1.42-d[0]*.98-d[2]*.26+U(-.5,.46)
  drift=wind*.55+d*.74+Y*(z*.48+.19)
  if kind==1:drift=wind*.32+d*.54-Y*(1.55-z*1.23)
  if kind==2:drift=wind*.55+d*.47+Y*.96
  for i in range(8):
   a=base+(rad(U(0,T))*.145+Y*U(-.11,.11))*r
   b=a+(drift+rad(U(0,T))*.32+Y*U(-.2,.2))*r*U(.33,.69)
   blade(a,b,r*U(.065,.155)*( .62 if kind==1 else 1),green(val+U(-.32,.36)),arc=r*.065)
  if kind==3 and z>.2 and R.random()<.075:flower(base+drift*r*.48+Y*r*.175,r*.105)
def export(name):
 P=V([x[:3] for x in faces]);C=V([x[3] for x in faces]).clip(0,255)
 p=P.reshape(-1,3).astype('<f4');c=np.repeat((C/255)**2.2,3,0).astype('<f4')
 raw=p.tobytes()+c.tobytes()
 doc=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0,name=name)],meshes=[dict(primitives=[dict(attributes=dict(POSITION=0,COLOR_0=1),material=0)])],materials=[dict(doubleSided=True,pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=1))],buffers=[dict(byteLength=len(raw))],bufferViews=[dict(buffer=0,byteOffset=i*p.nbytes,byteLength=p.nbytes) for i in range(2)],accessors=[dict(bufferView=i,componentType=5126,count=len(p),type='VEC3',min=a.min(0).tolist(),max=a.max(0).tolist()) for i,a in enumerate([p,c])])
 js=json.dumps(doc).encode();js+=b' '*(-len(js)%4)
 pack=struct.pack
 open(name+'.glb','wb').write(pack('<4s4I',b'glTF',2,len(js)+len(raw)+28,len(js),0x4e4f534a)+js+pack('<I4s',len(raw),b'BIN\0')+raw)
 if g>1:P=P@rot
 xy=P@V([[1,0],[0,-.65],[0,.76]])
 lo=xy.min((0,1));hi=xy.max((0,1));xy=(xy-(lo+hi)/2)*1840/max(hi-lo)+1024
 im=Image.new('RGBA',(2048,2048));draw=ImageDraw.Draw(im)
 for i in np.argsort(P.mean(1)@V([0,.76,.65])):
  draw.polygon(xy[i].flatten().tolist(),tuple(C[i].astype(int)))
 im=im.resize((768,768),Image.Resampling.LANCZOS);im.save(name+'.png')
 return im
from PIL import ImageFont
from pathlib import Path
import zipfile
X=rad(0);Z=rad(pi/2)
def pt(x,y,z=0):return V([x,y,z],float)
W=pt(151,116,82);B=pt(112,91,73);rope=pt(205,177,126);S=pt(145,150,140)
def quad(a,b,c,d,k):tri(a,b,c,k);tri(c,d,a,k)
def beam(a,b,w,h,k):
 v=b-a
 u=np.cross(v,Z if abs(v[2])<np.linalg.norm(v)*.9 else X);u/=np.linalg.norm(u)
 z=np.cross(v,u);z/=np.linalg.norm(z)
 off=[u*w*i/2+z*h*j/2 for i,j in [(1,1),(-1,1),(-1,-1),(1,-1)]]
 for c in [a,b]:quad(*[c+d for d in off],k*1.19)
 n=max(1,int(np.linalg.norm(v)*12))
 for i in range(4):
  l=off[i-1];r=off[i];d=l+r;col=k*(.93+np.dot(d,pt(-.16,.25,-.05))/np.linalg.norm(d))
  for j in range(n):
   p=a+v*j/n;q=p+v/n
   quad(p+l,p+r,q+r,q+l,col)
def rock(o,r,k,n=9):
 rings=[]
 for y,w in [(0,.88),(.42,1),(.88,.78),(1,.42)]:
  ring=[o+(rad(T*i/n+.22*y)*w*U(.86,1.13)+Y*y*U(.94,1.05))*r for i in range(n)]
  if rings:
   for i in range(n):
    c=k*(.73+y*.27-.15*cos((i-.5)*T/n))*U(.92,1.09)
    quad(rings[-1][i-1],rings[-1][i],ring[i],ring[i-1],c)
  rings.append(ring)
 for i in range(n):
  tri(ring[i-1],ring[i],o+Y*r[1]*1.04,k*U(1.1,1.19))
  tri(rings[0][i-1],rings[0][i],o,k*.6)
def trunk(a,b,w,k):
 rod(a,b,w,w*.75,k)
 for i in range(5):rod(a+Y*w*1.8,a+rad(i*T/5)*w*2.1,w*.64,.018,k)
def trees(i):
 global tint
 tint=V([(-11,-6,4),(6,9,1),(-8,1,5),(12,4,-4),(7,0,-5),(4,5,6)][i])
 if i==0:
  trunk(O,Y*5.7,.155,B)
  for j in range(10):
   y=1.23+j*.46;r=(6.2-y)*.376
   for m in range(9):
    d=rad(m*T/9+j*2.4);u=np.cross(d,Y);a=Y*y;end=a+(d-Y*.32)*r*U(.76,1.12)
    rod(a,end,.046,.009,B)
    for l in range(48):
     t=U(0,1);p=a+(end-a)*t+u*U(-.24,.24)*r*(1-t)
     blade(p,p+(d*.62+u*U(-.47,.47)+Y*U(-.3,.63))*max(.48,r*.47),.085*max(1,r),green(1.25+t*1.6+.11*j-d[0]*.82+U(-.58,.65)),arc=.08)
  mass(Y*5.65,.385,.73,3,2);return
 if i==1:
  for m in range(3):
   a=rad(m*T/3)*.24;d=rad(m*T/3)*.87;b=a+d+Y*[4.55,3.45,3.85][m]
   trunk(a,b,.092,pt(209,205,181))
   for j in range(14):
    p=a+(b-a)*U(.04,.74);rod(p,p+Y*.052,.094,.095,B)
   for j in range(5):
    p=a+(b-a)*(.63+j*.088);q=p+rad(j*2.4+m)*(.83-j*.12)+Y*.51
    rod(p,q,.05,.012,S);mass(q,.48,.62,2.18+j*.24,2)
  return
 a=O
 for j in range(5):
  b=pt(([.19,.26,.36,.08][i-2])*j+sin(j*1.6)*.22,(j+1)*.53,.1*sin(j))
  rod(a,b,.322-.043*j,.298-.043*j,B);a=b
  if not j:trunk(O,b,.3,B)
 for j in range(10):
  d=rad(j*2.4);p=a-Y*.075;q=p+d*U(.73,1.85)+Y*U(.14,1.13)
  if i==2:q=pt(1.5+d[0]*2.13,3.2+d[2]*.54+U(-.23,.32),d[2]*1.22)
  if i==4:q+=X*1.23+d*.43
  m=p+(q-p)*.58-Y*.35
  rod(p,m,.112,.075,B);rod(m,q,.079,.033,B)
  if i==5:
   for l in range(4):
    f=q+rad(l*2.4)*U(.29,.77)+Y*U(.36,1.25)
    rod(q,f,.045,.01,B)
    if (j+l)%6==0:mass(f,.42,.32,2.64,0)
   continue
  mass(q,[.9,1,.93][i-2],[.32,.91,.54][i-2],2.5-d[0]*.56,0)
  if i==3:
   for l in range(12):
    e=rad(U(0,T));c=q+e*.97+Y*U(-.37,.46)
    rod(q,c,.016,.011,B);rock(c,pt(.092,.17,.092),pt(186,73,43),7)
def tuft(o,s,num=55):
 for _ in range(num):
  d=rad(U(0,T));a=o+d*U(0,.14)*s
  blade(a,a+(d*U(.18,.55)+Y*U(.24,.89)+wind*.26)*s,U(.018,.051)*s,green(U(1.4,4.25)-d[0]*.54),arc=.085*s)
def plant(i):
 if i==0:
  for j in range(8):
   p=rad(j*2.4)*U(.06,.6);q=p+Y*U(.55,.96)+wind*.2
   rod(p,q,.025,.013,green(1.2));mass(q,.42,.38,2.36,0)
   for l in range(4):
    a=q+rad(l*2.4)*.38+Y*.28
    for d in (0,2,4):rock(a+rad(d)*.051,pt(.039,.079,.039),pt(164,66,52),6)
 elif i in [1,2]:
  for j in range(10):
   p=rad(j*2.4)*U(.07,.5);tuft(p,.61,19);q=p+Y*U(.49,.92)+wind*U(.08,.3)
   rod(p,q,.011,.007,green(3))
   if i==1:
    for m in range(9):
     a=q+Y*.03*m+rad(m*2.4)*.044
     rock(a,pt(.048,.09,.048)*(1-m*.047),pt(129,121,172)+m*4,6)
   else:flower(q,.098,pt(255,204,85))
 elif i==3:
  for j in range(7):
   p=rad(j*2.4)*(.16*j)+Y*(j*.009);sz=U(.23,.41)
   for l in range(18):
    def edge(t):return p+rad(.3+t*.321+j)*sz+Y*.02
    tri(p,edge(l),edge(l+1),green(2.8+sin(j)+U(-.15,.15)))
   if j in [0,4]:
    for l in range(15):
     d=rad(l*2.4);blade(p,p+d*.17+Y*U(.1,.24),.058,pt(247,205,196)+U(-12,13),arc=.04)
    rock(p+Y*.13,pt(.058,.09,.058),rope)
 elif i==4:
  for j in range(6):
   a=rad(j*2.4)*U(.04,.39);b=a+Y*U(1.6,3.05)+wind*U(.09,.42)
   rod(a,b,.048,.036,green(2.5))
   for l in range(1,8):
    p=a+(b-a)*l/8;rod(p,p+Y*.033,.051,.05,green(4))
    if l<4:continue
    q=p+rad(l*2.4+j)*.46+Y*.16;rod(p,q,.02,.006,green(2))
    for k in range(17):
     d=rad(k*2.4);blade(q,q+d*U(.19,.51)+wind*.2-Y*U(-.25,.34),.048,green(U(1.8,4.7)),arc=.056)
 else:
  for j in range(5):
   p=rad(j*2.4)*U(.14,.5);h=U(.21,.59)
   rod(p,p+Y*h,.048,.031,rope*1.16);rock(p+Y*h,pt(.45,.34,.45)*h,pt(185,101,57),11);tuft(p,.31,20)
def fence(i):
 for x in (-1.5,0,1.5):
  p=X*x;h=1.18 if i!=5 else .87
  if i==5:
   for j in range(4):rock(p+Y*.21*j,pt(.23,.23,.2),S*(1+.1*j),7)
  else:
   beam(p,p+Y*h,.153,.152,B if i!=3 else W)
   for t in [.35,.88] if i in (0,2,3) else [.95]:
    for m in range(3):
     a=p+Y*(t+m*.032);rod(a,a+Y*.03,.118,.119,rope*U(.84,1.02))
 for j in [-1.5,0]:
  def f(t,y,z=0):return pt(j+t,y,z)
  if i==2:
   for y in [.39,.93]:
    def cord(t):return f(t*1.5,y-.24*sin(t*pi),.052)
    for m in range(20):rod(cord(m/20),cord((m+1)/20),.026,.026,rope)
  elif i==4:
   for m in range(7):
    x=.14+m*.21;beam(f(x,.05),f(x+U(-.07,.07),U(.73,1.13)),.15,.068,W*U(.76,1.24))
   for y in [.26,.65]:beam(f(0,y,.09),f(1.5,y,.09),.094,.075,B)
  elif i==3:
   for m in range(6):
    x=.125+m*.25;rod(f(x,.27),f(x,1.05),.03,.024,green(2.53))
   for y in [.28,.88]:rod(f(0,y,.063),f(1.5,y,.063),.068,.064,green(3.65))
  elif i==5:
   for m in range(3):
    for l in range(3):rock(f(.35+l*.405,m*.185),pt(.264,.21,.146),S*U(.79,1.07),7)
   beam(f(-.1,.89),f(1.6,.89),.12,.21,B)
  else:
   for y in [.34,.93]:beam(f(-.07,y,.09),f(1.57,y,.09),.13,.071,W)
   if i==1:
    for y in [.28,.89]:beam(f(0,y),f(1.5,1.17-y),.097,.057,W*.88)
def props(i):
 if i==0:
  for j in range(6):
   p=rad(j*2.4)*(.22*j);s=1-j*.13;rock(p,pt(.94,.94,.69)*s,S*U(.8,1.1))
   if j%2==0:tuft(p+Z*.74*s,.73)
  tuft(pt(-.73,0,.54),.78);tuft(pt(.78,0,.49),.61)
 elif i==1:
  for j in range(6):
   p=pt((j-2.5)*.58,0,.16*sin(j*3.5));rock(p,pt(.28,.157,.43)*U(.88,1.11),S*U(.82,1.19))
 elif i==2:
  for x in [-.88,.88]:
   for z in [-.23,.23]:beam(pt(x,0,z),pt(x,.49,z),.14,.14,B)
   beam(pt(x,.43,-.36),pt(x,.43,.36),.11,.15,B)
   beam(pt(x,.31,-.27),pt(x,1,-.45),.09,.11,B)
  for z in [-.23,0,.23]:beam(pt(-1.14,.54,z),pt(1.14,.54,z),.096,.211,W*U(.9,1.12))
  for y in [.76,.966]:beam(pt(-1.14,y,-.359),pt(1.14,y,-.359),.17,.078,W)
 elif i==3:
  beam(O,Y*1.95,.14,.14,B)
  for d,y in [(1,1.66),(-1,1.26)]:
   p=pt(.81*d,y,.111);beam(pt(-.17*d,y,.111),p,.27,.084,W)
   left=p+Y*.135;right=p-Y*.135;tip=p+X*d*.26
   for off in (Z*.042,-Z*.042):tri(left+off,right+off,tip+off,W*.93)
   for a in [left,right]:quad(a-Z*.042,a+Z*.042,tip+Z*.042,tip-Z*.042,W*(1.18 if a is left else .76))
   for l in [-1,1]:rock(pt(.025*d,y+l*.068,.158),pt(.024,.035,.024),B)
  tuft(O,.47)
 elif i==4:
  for z in [-.61,.61]:
   beam(pt(-1.94,.26,z),pt(1.94,.26,z),.22,.19,B)
   for x in [-1.79,0,1.79]:beam(pt(x,0,z),pt(x,1.2,z),.13,.13,B)
   beam(pt(-1.94,1.16,z),pt(1.94,1.16,z),.112,.156,W)
  for j in range(17):
   x=(j-8)*.223;beam(pt(x,.4,-.74),pt(x,.4,.74),.096,.21,W*U(.79,1.17))
 else:
  for j in range(10):
   p=rad(j*T/10)*.66
   for l in range(3):rock(p+Y*.205*l,pt(.247,.218,.223),S*U(.8,1.12),7)
  for x in [-.66,.66]:beam(pt(x,0),pt(x,1.93),.14,.14,B)
  rod(pt(-.88,1.26),pt(.88,1.26),.077,.077,W)
  rod(Y*.62,Y*1.26,.022,.022,rope)
  for d in [-1,1]:
   for j in range(1,6):
    p=pt(0,2.21-j*.107,d*(j-.5)*.17);beam(p-X*1.02,p+X*1.02,.127,.21,green(1.69+.19*j))
  beam(pt(-1.07,2.25),pt(1.07,2.25),.129,.14,W)
def font(n):return ImageFont.truetype('C:/Windows/Fonts/msyh.ttc',n)
names='云杉 白桦丛 平顶松 野果树 风弯树 萌芽老树 红莓灌木 蓝紫花穗 金盏野花 睡莲 青竹 林地小菇 双横木栏 交叉牧栏 垂绳护栏 竹篱 错落木栅 矮石栏 岩石草丛 涉水踏石 木长椅 岔路木牌 溪上木桥 石砌水井'.split()
pages=[]
for g,title in enumerate(['山坡与林缘','草甸与浅水','短栏与篱笆','河谷与驿道']):
 board=Image.new('RGB',(1440,1040),'#e6ebe1');dr=ImageDraw.Draw(board)
 dr.text((55,36),'风吹原    /    '+title,font=font(34),fill='#24483d')
 dr.text((1380,47),'DAYLIGHT     /     0'+str(g+1),font=font(21),anchor='ra',fill='#476657')
 dr.line((55,106,1385,106),'#aabeb0',2)
 for i in range(6):
  idx=g*6+i;R.seed(909+idx);faces=[];tint=O
  [trees,plant,fence,props][g](i)
  key='%02d'%(idx+1)+'_'+names[idx]
  if g>1:
   t=.34;rot=V([[cos(t),0,sin(t)],[0,1,0],[-sin(t),0,cos(t)]])
   # Rotate just the preview, keeping modular geometry aligned to X.
  im=export(key).resize((375,375),Image.Resampling.LANCZOS)
  x=240+480*(i%3);y=122+450*(i//3)
  board.paste(im,(x-187,y),im)
  dr.text((x,y+380),key.replace('_','   '),anchor='ma',font=font(24),fill='#24483d')
 board.save(str(g+1)+'.png');pages.append(board)
a=Image.new('RGB',(1440,2080))
for i,b in enumerate(pages):a.paste(b.resize((720,520)),((i%2)*720,(i//2)*520))
a.crop((0,0,1440,1040)).save('总览.png')
