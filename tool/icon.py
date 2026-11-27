# Generates assets/icon/icon.png (original design: gold noon in an 8-point star on emerald).
import math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
S=2048; C=S//2
img=Image.new('RGB',(S,S))
px=img.load()
for y in range(S):
    for x in range(S):
        d=math.hypot(x-C,y-C*0.9)/S
        t=min(1,d*1.5)
        px[x,y]=(int(20+(6-20)*t*0+ (16-20*0)*0 + 22-16*t), int(122-62*t), int(88-42*t))
d=ImageDraw.Draw(img,'RGBA')
def star(r,rot=0):
    sq=[]
    for k in (0,1):
        sq.append([(C+r*math.cos(math.radians(45+90*i+rot+k*45)),C+r*math.sin(math.radians(45+90*i+rot+k*45))) for i in range(4)])
    return sq
gold=(232,190,92)
for p in star(880): d.polygon(p,fill=(255,255,255,14),outline=gold+(255,),width=18)
d.ellipse([C-420,C-420,C+420,C+420],fill=(0,0,0,0),outline=gold+(0,),width=0)
f=ImageFont.truetype('assets/fonts/amiri/AmiriQuran-Regular.ttf',1350)
bb=d.textbbox((0,0),'ن',font=f,anchor='ls')
w=bb[2]-bb[0]; h=bb[3]-bb[1]
sh=Image.new('RGBA',(S,S),(0,0,0,0)); sd=ImageDraw.Draw(sh)
pos=(C-(bb[0]+bb[2])/2, C-(bb[1]+bb[3])/2+10)
sd.text((pos[0],pos[1]+26),'ن',font=f,fill=(0,0,0,120),anchor='ls')
sh=sh.filter(ImageFilter.GaussianBlur(22))
img=Image.alpha_composite(img.convert('RGBA'),sh)
d=ImageDraw.Draw(img)
d.text(pos,'ن',font=f,fill=(246,214,120),anchor='ls')
img.convert('RGB').resize((1024,1024),Image.LANCZOS).save('assets/icon/icon.png')
