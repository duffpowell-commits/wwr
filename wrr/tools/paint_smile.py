"""Duff's smile: a patch over his own painted face, for when they celebrate (scripts/party.gd). python3 tools/paint_smile.py [folder for pictures]
Draws his face straight on from models/duff.glb, raises the brows, swaps the shut mouth for a grin, and puts what changed back
where the model's texture keeps it. Writes models/duff_smile.png: the same layout as his texture, see-through wherever nothing changed."""
import io, json, struct, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
GLB = ROOT / "models/duff.glb"
b=open(GLB,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[20+n+8:]
def acc(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]
    t={5126:np.float32,5123:np.uint16,5125:np.uint32,5121:np.uint8}[a['componentType']]; c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
    o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',0)
    if st and st!=np.dtype(t).itemsize*c:
        return np.stack([np.frombuffer(B,t,c,o+k*st) for k in range(a['count'])])
    return np.frombuffer(B,t,a['count']*c,o).reshape(a['count'],c)
p=j['meshes'][0]['primitives'][0]
V=acc(p['attributes']['POSITION']).astype(float); UV=acc(p['attributes']['TEXCOORD_0']).astype(float); T=acc(p['indices']).reshape(-1,3).astype(int)
v=j['bufferViews'][j['images'][0]['bufferView']]; TEX=np.asarray(Image.open(io.BytesIO(B[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']])).convert('RGB')).astype(float)
def raster(P2,att,W,H,depth=None):
    """P2 Nx2 pixel coords per vertex, att Nxk; returns image of att and z"""
    k=att.shape[1]; out=np.zeros((H,W,k)); z=np.full((H,W),-1e9)
    for t in T:
        q=P2[t]; x0=max(int(np.floor(q[:,0].min())),0); x1=min(int(np.ceil(q[:,0].max()))+1,W); y0=max(int(np.floor(q[:,1].min())),0); y1=min(int(np.ceil(q[:,1].max()))+1,H)
        if x1<=x0 or y1<=y0: continue
        d=(q[1,0]-q[0,0])*(q[2,1]-q[0,1])-(q[2,0]-q[0,0])*(q[1,1]-q[0,1])
        if abs(d)<1e-9: continue
        X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5)
        a=((q[1,0]-X)*(q[2,1]-Y)-(q[2,0]-X)*(q[1,1]-Y))/d; c=((q[2,0]-X)*(q[0,1]-Y)-(q[0,0]-X)*(q[2,1]-Y))/d; e=1-a-c
        m=(a>=-.001)&(c>=-.001)&(e>=-.001)
        if not m.any(): continue
        zz=a*depth[t[0]]+c*depth[t[1]]+e*depth[t[2]] if depth is not None else np.zeros_like(a)
        zs=z[y0:y1,x0:x1]; m&=zz>zs
        zs[m]=zz[m]; out[y0:y1,x0:x1][m]=(a[...,None]*att[t[0]]+c[...,None]*att[t[1]]+e[...,None]*att[t[2]])[m]
    return out,z
def sample(img,u,v):
    H,W=img.shape[:2]; x=np.clip(u*W-.5,0,W-1.001); y=np.clip(v*H-.5,0,H-1.001); x0=x.astype(int); y0=y.astype(int); fx=(x-x0)[...,None]; fy=(y-y0)[...,None]
    return img[y0,x0]*(1-fx)*(1-fy)+img[y0,x0+1]*fx*(1-fy)+img[y0+1,x0]*(1-fx)*fy+img[y0+1,x0+1]*fx*fy

# ---------------------------------------------------------------- his face, straight on: 900 px = 32 cm
topy=V[:,1].max(); cx=float(np.median(V[V[:,1]>topy-.32][:,0])); W=H=900; mpp=.32/H
P=np.stack([(V[:,0]-cx)/mpp+W/2,(topy-V[:,1])/mpp],1)
img,z=raster(P,UV,W,H,V[:,2])
F=sample(TEX,img[...,0],img[...,1]); F[z<-1e8]=255

# ---------------------------------------------------------------- the smile
FACE=F.copy(); Z=z; CX=cx
Y,X=np.mgrid[0:H,0:W].astype(float)
def g(cx,cy,sx,sy): return np.exp(-((X-cx)/sx)**2-((Y-cy)/sy)**2)
def soft(a,lo,hi): t=np.clip((a-lo)/(hi-lo),0,1); return t*t*(3-2*t)
def bil(F,x,y):
    x=np.clip(x,0,W-1.01); y=np.clip(y,0,H-1.01); a=x.astype(int); b=y.astype(int); u=(x-a)[...,None]; v=(y-b)[...,None]
    return F[b,a]*(1-u)*(1-v)+F[b,a+1]*u*(1-v)+F[b+1,a]*(1-u)*v+F[b+1,a+1]*u*v
def blur(A,r): return np.asarray(Image.fromarray(np.clip(A,0,255).astype('uint8')).filter(ImageFilter.GaussianBlur(r))).astype(float)
# 1. the frown lines between his brows go: skin from either side, smoothed
m=np.clip(1.25*np.exp(-((X-489)/26)**4-((Y-462)/62)**4),0,1)[...,None]
L=bil(F,X*0+452,Y*0+400); R=bil(F,X*0+528,Y*0+400)
sk=(L+R)/2; up=bil(F,X,Y*0+405); dn=bil(F,X*0+489,Y*0+540); k=soft(Y,405,540)[...,None]
F=F*(1-m)+(up*(1-k)+dn*k)*m
# 2. warp: where each point is fetched from
dx=np.zeros((H,W)); dy=np.zeros((H,W))
for s,cx in ((1,355),(-1,612)):   # inner ends of the brows up a lot, the outer ends hardly
    t=np.clip((X-(cx-100))/200,0,1); t=t if s>0 else 1-t
    lift=6+46*t**1.3-10*np.sin(np.pi*t)*-1
    down=np.clip((536-Y)/62,0,1); over=soft(Y,300,400)  # nothing under 536 moves: his eyes stay his
    dy+=lift*np.exp(-((X-cx)/128)**6)*down*over
for cx in (365,612): dy+=6*g(cx,590,60,22)      # lower lids push up: he means it
F=bil(F,X+dx,Y+dy)
# 3. the mouth: shut one painted out with the skin and beard round it, then a grin
MX=492
SS=4
def poly(pts,col,blur_=0):
    im=Image.new('L',(W*SS,H*SS),0); ImageDraw.Draw(im).polygon([(x*SS,y*SS) for x,y in pts],fill=255)
    im=im.resize((W,H),Image.LANCZOS)
    if blur_: im=im.filter(ImageFilter.GaussianBlur(blur_))
    return np.asarray(im)[...,None]/255.
def curve(x0,x1,f,n=60): 
    xs=np.linspace(x0,x1,n); return [(x,f((x-MX)/((x1-x0)/2))) for x in xs]
hw=126; cy=752     # half its width; the height of the corners
top=lambda u: cy+26*(1-u*u)+ (4*np.exp(-(u/.12)**2))
bot=lambda u: cy+82*(1-abs(u)**2.2)
upl=lambda u: cy-3+(8+2*np.exp(-(u/.10)**2)-6*np.exp(-((abs(u)-.24)/.16)**2))*(1-u**4)
lol=lambda u: cy+4+ (102)*(1-abs(u)**2.1)
beard=np.array([150,92,52.]); 
def lay(F,mask,col): return F*(1-mask)+np.asarray(col)*mask
# take the old lips out: stretch the beard and chin round them
src=bil(F,X,np.where(Y<800,730-(Y-730)*.35,860+(860-Y)*.0)); 
old=poly(curve(376,608,lambda u:742-6*u*u)+curve(376,608,lambda u:806-10*u*u)[::-1],0,5)
skin=np.array([222,136,82.]); F=lay(F,old,blur(src,6)*.5+skin*.5)
# cheeks: a fold from each side of his nose, round the corners of the grin
for s in (-1,1):
    im=Image.new('L',(W,H),0); d=ImageDraw.Draw(im)
    pts=[(MX+s*(70+80*np.sin(a*1.35)),690+100*a) for a in np.linspace(0,1,24)]; d.line(pts,fill=255,width=5)
    f=np.asarray(im.filter(ImageFilter.GaussianBlur(4)))[...,None]/255.
    F=lay(F,np.clip(f*.75,0,.6),[150,78,42])
    F=lay(F,(.30*g(MX+s*150,655,52,34))[...,None],[255,168,120])
opening=curve(MX-hw,MX+hw,top)+curve(MX-hw,MX+hw,bot)[::-1]
F=lay(F,poly(curve(MX-hw-6,MX+hw+6,lambda u:upl(u)-7)+curve(MX-hw-6,MX+hw+6,lambda u:lol(u)+9)[::-1],0,7)*.55,[120,66,38])
F=lay(F,poly(curve(MX-hw-7,MX+hw+7,upl)+curve(MX-hw-7,MX+hw+7,lol)[::-1],0,1),[205,104,74])       # lips
F=lay(F,poly(curve(MX-60,MX+60,lambda u:lol(u*60/hw)-13)+curve(MX-60,MX+60,lambda u:lol(u*60/hw)-6)[::-1],0,3)*.6,[238,150,116])
F=lay(F,poly(opening,0),[74,22,24])
teeth=curve(MX-hw+7,MX+hw-7,lambda u:top(u*(hw-7)/hw)-1)+curve(MX-hw+7,MX+hw-7,lambda u:min(cy+58*(1-abs(u)**2.6)+3,bot(u*(hw-7)/hw)))[::-1]
tm=poly(teeth,0)*poly(opening,0); shade=(1-.16*np.abs((X-MX)/hw)**2-.10*np.exp(-((Y-(cy+26*(1-((X-MX)/hw)**2)))/9)**2))[...,None]
F=F*(1-tm)+np.array([250,244,232.])*shade*tm
for x in (-78,-52,-27,0,27,52,78):  # just enough of a line between them to read as teeth
    F=lay(F,np.exp(-((X-MX-x)/1.1)**2)[...,None]*tm*.28,[150,120,110])
F=lay(F,poly(curve(MX-46,MX+46,lambda u:bot(u*46/hw)-14*(1-u*u))+curve(MX-46,MX+46,lambda u:bot(u*46/hw))[::-1],0,2)*poly(opening,0),[176,70,66])  # tongue
for s in (-1,1): F=lay(F,(.75*g(MX+s*(hw+3),cy+1,7,6))[...,None],[96,48,30])
S=F

# ---------------------------------------------------------------- back onto the model's texture
H,W=TEX.shape[:2]; h=S.shape[0]
diff=np.abs(S-FACE).max(2)>2.0   # only what the smile changed
pos,_=raster(UV*[W,H],np.concatenate([V,np.ones((len(V),1))],1),W,H)
on=pos[...,3]>.5
x=(pos[...,0]-CX)/mpp+h/2; y=(topy-pos[...,1])/mpp
ix=np.clip(x.astype(int),0,h-1); iy=np.clip(y.astype(int),0,h-1); inside=on&(x>=0)&(x<h)&(y>=0)&(y<h)
near=np.abs(pos[...,2]-Z[iy,ix])<.004
m=inside&near&diff[iy,ix]
print('texels',m.sum())
out=TEX.copy(); smp=sample(S,x/h,y/h); out[m]=smp[m]
# bleed a few pixels past each island's edge so the seams don't show
bl=out.copy(); M=m.copy()
for _ in range(6):
    acc_=np.zeros_like(bl); c=np.zeros(M.shape)
    for dy,dx in ((0,1),(1,0),(0,-1),(-1,0)):
        r=np.roll(M,(dy,dx),(0,1)); acc_+=np.roll(bl,(dy,dx),(0,1))*r[...,None]; c+=r
    n=(c>0)&~M&~on; bl[n]=(acc_/np.maximum(c,1)[...,None])[n]; M|=n

a=np.zeros((H,W)); a[M]=255
patch=np.dstack([np.clip(bl,0,255),a]).astype('uint8'); patch[a==0]=0
Image.fromarray(patch).save(ROOT / "models/duff_smile.png", optimize=True)
if len(sys.argv) > 1:
    for name,im in (("before",FACE),("after",S)): Image.fromarray(np.clip(im,0,255).astype('uint8')).save(Path(sys.argv[1]) / (name + ".png"))
