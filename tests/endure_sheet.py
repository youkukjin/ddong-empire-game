from PIL import Image,ImageDraw,ImageFont
F='/home/user/ddong-empire-game/assets/fonts/Jua-Regular.ttf'
f=lambda s:ImageFont.truetype(F,s)
INK=(26,14,20);O='/mnt/project-files/ddong-empire-game/screens/ddonggun-endure/'
def sfx(im,t,x,y,s,c,r=0):
    ft=f(s);b=ft.getbbox(t,stroke_width=s//7)
    l=Image.new('RGBA',(b[2]-b[0]+20,b[3]-b[1]+20),(0,0,0,0))
    ImageDraw.Draw(l).text((10-b[0],10-b[1]),t,font=ft,fill=c,stroke_width=s//7,stroke_fill=INK)
    l=l.rotate(r,expand=True,resample=Image.BICUBIC);im.paste(l,(int(x-l.width/2),int(y-l.height/2)),l)
def bar(d,x,y,w,g):
    d.rounded_rectangle((x,y,x+w,y+28),14,fill=(80,50,40),outline=(255,240,220),width=3)
    if g:d.rounded_rectangle((x+4,y+4,x+4+(w-8)*g,y+24),10,fill=(255,128,40) if g<.8 else (255,50,30))
W=2040
im=Image.new('RGB',(W,2110),INK);d=ImageDraw.Draw(im)
d.text((24,16),'똥건 "참았다가 한 방!"',font=f(64),fill=(255,214,70))
cap=[('calm','평소',.08,''),('warm','50%  이마가 발그레',.5,'참는다...'),('hot','80%  새빨갛고 김이 모락',.85,'나 진짜 참는다?'),('dizzy','한 방 뒤  머리가 빙글',0,'어질어질~')]
w=490
for i,(p,t,g,say) in enumerate(cap):
    x=20+i*(w+13)
    a=Image.open(f'/tmp/art/close-{p}.png').convert('RGB').crop((110,40,820,911)).resize((w,601),Image.LANCZOS)
    im.paste(a,(x,104));d.text((x+6,716),t,font=f(38),fill='white');bar(d,x+4,768,w-10,g)
    if say: sfx(im,say,x+w/2,142,44,(255,255,255) if p!='hot' else (255,120,90),3)
a=Image.open('/tmp/art/close-burst.png').convert('RGB').resize((2000,1100))
im.paste(a,(20,830))
d.text((28,1952),'100%  못 참아!!  이마로 쾅, 앞의 졸개가 줄줄이 날아가요',font=f(60),fill='white');bar(d,28,2040,1980,1)
sfx(im,'못 참아!!',380,960,150,(255,235,80),8)
im.save(O+'1-참았다가한방-장면.png')
g2=Image.new('RGB',(2140,846),INK);d=ImageDraw.Draw(g2)
d.text((20,14),'실제 게임 화면에서는 이 크기로 보여요',font=f(50),fill=(255,214,70))
for i,(p,t) in enumerate([('warm','50%'),('hot','80%'),('burst','참았다가 한 방!'),('skill','비교: 지금 있는 박치기 스킬')]):
    a=Image.open(f'/tmp/art/game-{p}.png').convert('RGB').crop((104,350,624,1020)); g2.paste(a,(8+i*533,86)); d.text((16+i*533,776),t,font=f(42),fill='white')
g2.save(O+'2-게임화면크기.png')
