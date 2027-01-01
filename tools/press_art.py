"""Original 8-pose instruments and print titles. Each dot is a stud in concert.gdshader."""
import math
from pathlib import Path
from PIL import Image, ImageFont, ImageDraw

ART = Path(__file__).resolve().parents[1] / 'art'
tags = ["ホダグラフィカ", "カピバラ・ファンク", "アイスクリーム", "フルスピード", "回転！", "空を飛べ", "電光石火", "爆走", "DAME LA COLA", "CHIGÜIRES", "OFF THE RAILS", "¡FULL MECHA!", "JODAGRÁFICA", "FUNK!", "DOBLE VÍA", "SOLO"]
labels = Image.new("RGBA", (832, 110*len(tags)))
draw = ImageDraw.Draw(labels)
for i, word in enumerate(tags):
    path = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc" if i<8 else "/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-BoldOblique.ttf"
    font = ImageFont.truetype(path, 92 if i<8 else 105)
    x,y,x1,y1 = draw.textbbox((0,0),word,font)
    draw.text(((832-x1-x)//2,110*i+(110-y-y1)//2),word,fill="white",font=font,stroke_width=3)
labels.save(ART/'titles.png')
R, W, K = '#ed1128','#fff8e9','#19111a'
sheet=Image.new("RGBA",(512,384))
for row in range(6):
    for frame in range(8):
        def p(x,y):
            return round(x)+64*frame,round(y)+64*row
        def path(col,width,*points):
            d.line([p(x,y) for x,y in points],col,width,joint='curve')
        def oval(x,y,w,h,col):
            d.ellipse([p(x-w,y-h),p(x+w,y+h)],col)
        def rect(x,y,w,h,col):
            d.rectangle([p(x,y),p(x+w,y+h)],col)
        def poly(col,*points):
            d.polygon([p(x,y) for x,y in points],col)
        d=ImageDraw.Draw(sheet)
        phase=frame*math.pi/4
        a,b=math.sin(phase),math.cos(phase)
        if row in [0,1,2]:
            # Angular haircut, jacket and shades in three distinct poses.
            u=23+int(a*2) if row==0 else 31+int(a*2)
            v=13+abs(round(b*3))
            poly(K,(u-8,26),(u+6,25),(u+14,34),(u+10,52),(u-10,52),(u-15,37))
            poly(R if row!=1 else W,(u-9,28),(u+5,27),(u+9,48),(u-8,50))
            path(K,7,(u-5,49),(u-12,59),(u-18,61))
            path(K,7,(u+5,48),(u+12,57),(u+17,60))
            path(W,2,(u-6,32),(u-3,46))
            oval(u,v,10,11,K)
            rect(u-6,v-5,13,13,W)
            rect(u-8,v-1,17,3,K)
            rect(u-5,v,4,4,K)
            rect(u+3,v,4,4,K)
            path(R,1,(u-4,v),(u-2,v))
            rect(u,v+6,4,round(1+abs(a)),K)
            poly(K,(u-8,v),(u-13,v-6),(u-6,v-7),(u-9,v-12),(u,v-10),(u+7,v-13),(u+9,v-9),(u+12,v-8),(u+10,v-2),(u+5,v-4),(u+1,v-1),(u+2,v-5))
            if row==0:
                by=21+a*6
                path(K,5,(u+7,34),(40,39),(47,29+a*4))
                path(K,5,(26,46),(55,by))
                path(W,1,(26,45),(55,by-1))
                oval(56,by-1,4,3,R)
                oval(45,29+a*4,3,3,W)
                poly(W,(6,38),(33,46),(34,33),(38,49),(14,59),(19,50))
                path(K,2,(18,52),(34,39))
                path(R,2,(17,55),(36,43))
                path(K,5,(u-9,32),(10,39),(22,43+4*b))
                oval(23,43+4*b,3,3,W)
            if row==1:
                for side in (-1,1):
                    bx=31+side*18
                    by=29+side*11*a
                    path(K,2,(bx,by),(bx+side*6,by-13))
                    path(R,5,(31+side*9,31),(bx-side*5,37),(bx,by))
                    oval(bx,by,2,2,W)
                    path(K,1,(31+side*25,36),(31+side*25,60))
                    oval(31+side*25,34,6,2,K)
                    rect(bx-5,42,11,10,R)
                    rect(bx-5,42,11,2,W)
                for size,col in [(14,K),(12,W),(10,R)]: oval(31,49,size,size,col)
                poly(W,(33,39),(25,50),(31,50),(29,58),(38,47),(32,47))
            if row==2:
                rect(4,44,55,14,K)
                rect(5,46,53,7,W)
                for j in range(8,58,4):
                    rect(j,46,1,4,K)
                    path(K,1,(j,51),(j,53))
                for side in (-1,1):
                    path(R,5,(u+side*9,32),(u+side*15,38),(u+side*10+a*5,44))
                    oval(u+side*10+a*5,44,3,2,W)
        elif row==3:
            # Jet-powered popsicle.
            y=30+b*3
            for j in range(5): path(R,2,(2+j%2*4,y-8+j*4),(18+3*j,y-8+j*4))
            poly(K,(20,y-9),(17,y-18),(34,y-12),(45,y),(34,y+10),(17,y+18),(20,y+9))
            oval(39,y,20,10,K)
            oval(39,y,18,8,R)
            rect(18,y-8,17,16,W)
            rect(19,y-6,12,12,R)
            for s,col in [(7,K),(5,W),(3,R)]: oval(42,y,s,s,col)
            path(W,1,(34,y-7),(46,y-7))
            poly(W,(26,y-6),(19,y+1),(24,y+1),(22,y+6),(29,y-1),(25,y-1))
        elif row==4:
            for size,col in [(28,K),(25,W),(23,R),(17,K),(14,W),(10,K)]: oval(31,31,size,size,col)
            for j in range(5):
                t=phase*.5+j*math.tau/5
                path(K,3,(31+11*math.cos(t),31+11*math.sin(t)),(31+20*math.cos(t),31+20*math.sin(t)))
            poly(R,(34,19),(23,33),(31,33),(28,43),(40,29),(32,29))
        else:
            for j in range(3):
                x=12+j*18
                y=27+math.sin(phase+2*j)*9
                path(K,5,(x,39),(x,53))
                oval(x,y-8,7,7,R)
                rect(x-7,y-8,14,20,R)
                rect(x-5,y-9,2,11,W)
                rect(x-7,y+6,14,5,K)
                rect(x-5,y+7,3,2,W)
                rect(x+1,y+7,3,2,W)
sheet.save(ART/'bricks.png')
