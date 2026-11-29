import cv2, numpy as np, glob, sys
from PIL import Image, ImageOps
OUT='/tmp/claude-0/-home-user/159657e6-3317-5d79-a68e-e345d501e621/scratchpad/clean/'
m={'cover':('b533daf8',0),'night':('bcd2eb27',0),'training':('091667a4',-90),'hole':('c6f3b619',0),'wall':('52035960',0),'demon':('53af7e0a',0),'beam':('8b75042a',0),'fist':('8d43d2bd',0),'fists':('112d4fd0',0),'crown':('91b5bea2',90),'deity':('a6926484',90)}
def load(k,rot):
    im=ImageOps.exif_transpose(Image.open(glob.glob('/mnt/project-files/uploads/hearth/'+k+'*')[0])).convert('RGB')
    if rot: im=im.rotate(rot,expand=True)
    im.thumbnail((1500,1500))
    return cv2.cvtColor(np.array(im),cv2.COLOR_RGB2BGR)
def order(p):
    p=p.reshape(4,2).astype(np.float32); s=p.sum(1); d=np.diff(p,axis=1).ravel()
    return np.array([p[np.argmin(s)],p[np.argmin(d)],p[np.argmax(s)],p[np.argmax(d)]],np.float32)
def page_quad(img):
    hsv=cv2.cvtColor(img,cv2.COLOR_BGR2HSV)
    h,w=img.shape[:2]
    # paper: bright-ish and low saturation; drawings inside get filled by closing
    mask=((hsv[...,1]<60)&(hsv[...,2]>120)).astype(np.uint8)*255
    mask=cv2.morphologyEx(mask,cv2.MORPH_CLOSE,np.ones((41,41),np.uint8))
    cs,_=cv2.findContours(mask,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
    c=max(cs,key=cv2.contourArea)
    if cv2.contourArea(c)<0.35*h*w: return None
    hull=cv2.convexHull(c)
    for eps in [0.02,0.03,0.05,0.08]:
        a=cv2.approxPolyDP(hull,eps*cv2.arcLength(hull,True),True)
        if len(a)==4: return order(a)
    x,y,ww,hh=cv2.boundingRect(c); return np.array([[x,y],[x+ww,y],[x+ww,y+hh],[x,y+hh]],np.float32)
def flatten(img, pagemask=None):
    f=img.astype(np.float32)
    h,w=img.shape[:2]
    hsv=cv2.cvtColor(img,cv2.COLOR_BGR2HSV)
    # 종이로 보이는 곳(밝고 색이 거의 없는 곳)만 골라 조명 기울기를 2차 곡면으로 맞춰요
    paper=(hsv[...,1]<45)&(hsv[...,2]>110)
    if pagemask is not None: paper&=pagemask>0
    ys,xs=np.nonzero(paper[::4,::4]); ys=ys*4; xs=xs*4
    sel=np.random.default_rng(0).choice(len(xs),min(20000,len(xs)),replace=False)
    X=xs[sel]/w; Y=ys[sel]/h
    A=np.stack([np.ones_like(X),X,Y,X*X,X*Y,Y*Y,X**3,Y**3,X*X*Y,X*Y*Y],1)
    gx,gy=np.meshgrid(np.arange(w)/w,np.arange(h)/h)
    G=np.stack([np.ones_like(gx),gx,gy,gx*gx,gx*gy,gy*gy,gx**3,gy**3,gx*gx*gy,gx*gy*gy],-1)
    out=np.zeros_like(f)
    for c in range(3):
        v=f[...,c][ys[sel],xs[sel]]
        coef,*_=np.linalg.lstsq(A,v,rcond=None)
        bg=np.clip(G@coef,40,255)
        out[...,c]=f[...,c]/bg*250
    out=np.clip((out-18)*1.08,0,255)
    if pagemask is not None:
        m=cv2.GaussianBlur((pagemask>0).astype(np.float32),(0,0),3)[...,None]
        out=out*m+255*(1-m)
    out=out.astype(np.uint8)
    hsv=cv2.cvtColor(out,cv2.COLOR_BGR2HSV).astype(np.float32)
    hsv[...,1]=np.clip(hsv[...,1]*1.3,0,255)
    return cv2.cvtColor(hsv.astype(np.uint8),cv2.COLOR_HSV2BGR)
def page_mask(img):
    hsv=cv2.cvtColor(img,cv2.COLOR_BGR2HSV)
    h,w=img.shape[:2]
    mask=((hsv[...,1]<60)&(hsv[...,2]>120)).astype(np.uint8)*255
    mask=cv2.morphologyEx(mask,cv2.MORPH_CLOSE,np.ones((61,61),np.uint8))
    cs,_=cv2.findContours(mask,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
    c=max(cs,key=cv2.contourArea)
    if cv2.contourArea(c)<0.35*h*w: return None
    hull=cv2.convexHull(c)
    pm=np.zeros((h,w),np.uint8); cv2.fillPoly(pm,[hull],255)
    pm=cv2.erode(pm,np.ones((15,15),np.uint8))
    return pm
NOMASK=['night','deity','crown']
QUADS={'cover':[(107,32),(1050,86),(1125,1500),(0,1500)],'fist':[(210,0),(1125,0),(1125,1425),(225,1425)],'hole':[(90,43),(1125,0),(1125,1480),(90,1480)]}
names=sys.argv[1:] or list(m)
for n in names:
    k,rot=m[n]; img=load(k,rot)
    pm=page_mask(img) if n not in NOMASK and n not in QUADS else None
    if n in QUADS:
        M=cv2.getPerspectiveTransform(np.array(QUADS[n],np.float32),np.array([[0,0],[900,0],[900,1200],[0,1200]],np.float32))
        img=cv2.warpPerspective(img,M,(900,1200))
    if pm is not None:
        x,y,ww,hh=cv2.boundingRect(pm)
        img=img[y:y+hh,x:x+ww]; pm=pm[y:y+hh,x:x+ww]
    sc=900/img.shape[1]
    img=cv2.resize(img,(900,int(img.shape[0]*sc)),interpolation=cv2.INTER_AREA)
    if pm is not None: pm=cv2.resize(pm,(900,img.shape[0]))
    out=flatten(img,pm)
    hh,ww=out.shape[:2]; i=int(ww*0.03); out=out[i:hh-i,i:ww-i]
    q=pm
    cv2.imwrite(OUT+n+'.jpg',out,[cv2.IMWRITE_JPEG_QUALITY,88])
    print(n, 'mask' if q is not None else 'nomask', out.shape)
