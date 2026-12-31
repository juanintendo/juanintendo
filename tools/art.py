"""Generate the original pixel scenery, racers and title for Jodaracers (Pillow)."""
from PIL import Image, ImageDraw, ImageChops
from pathlib import Path
import math as m
import random as r

OUT=Path(__file__).resolve().parents[1]/'art'
def c(s):
    return tuple(bytes.fromhex(s))+(255,)
def colors(seq):
    return list(map(c,seq.split()))
def mix(a,b,t):
    return tuple(round(i+(j-i)*t) for i,j in zip(a,b))
def canvas(w,h):
    global im,d
    im=Image.new("RGBA",(w,h))
    d=ImageDraw.Draw(im)
def save(name):
    im.save(OUT/(name+'.png'),optimize=True)
def box(x,y,w,h,col):
    d.rectangle((x,y,x+w-1,y+h-1),col)
def line(pts,col,width=1):
    d.line(pts,col,width)
def oval(x,y,w,h,col):
    d.ellipse((x-w,y-h,x+w,y+h),col)
def poly(pts,col):
    d.polygon(pts,col)
def sparkle(x,y,n,col):
    box(x-n,y,n*2+1,1,col)
    box(x,y-n,1,n*2+1,col)
    box(x-1,y-1,3,3,col)
def sky(stage):
    canvas(480,300)
    palette=colors(['160f37 361363 801d70 ee3859 ff784a feac53 ff4260 89205b',
                    '0b0b25 201858 332484 2746aa 11a5b1 5ff5c6 246395 281859'][stage])
    stops=[0,32,63,94,119,145,192,270]
    x0,y0=357,101
    for y in range(300):
        i=sum(y>=s for s in stops[1:-1])
        a=mix(palette[i],palette[i+1],min(1,(y-stops[i])/(stops[i+1]-stops[i])))
        box(0,y,480,1,a)
        for x in range(x0-155,min(x0+155,480)):
            t=max(0,1-m.hypot(x-x0,y-y0)/151)
            if t:
                im.putpixel((x,y),mix(a,palette[5],round(t**3*23)/16))
    for _ in range(235):
        x,y=r.randrange(480),r.randrange(96)
        col=mix(im.getpixel((x,y)),c("fff9e2"),r.random()*.75)
        if r.random()<.05: sparkle(x,y,2,col)
        else: box(x,y,r.randint(1,2),1,col)
    for i in range(-73,74):
        w=int(m.sqrt(73**2-i*i))
        if stage==0 and i>1 and i%10<min(7,i//10+2): continue
        col=mix(*colors(['ffffc5 ff5330','ecffdb 39fddd'][stage]),(i+73)/146)
        box(x0-w,y0+i,2*w+1,1,col)
    if stage:
        for i in range(64):
            x,y=r.randint(-62,62),r.randint(-58,58)
            if m.hypot(x,y)>62 or x>15 and y<4:continue
            w=r.randint(2,9)
            oval(x0+x,y0+y,w,w,mix(im.getpixel((x0+x,y0+y)),c('1abbb8'),.2))
    for _ in range(46):
        x,y=r.randint(-24,480),r.randint(32,153)
        if abs(x-x0)<50 and y<112: continue
        a=mix(im.getpixel((max(0,min(479,x)),y)),palette[1],r.uniform(.12,.43))
        for i in range(r.randint(4,17)):
            box(x+r.randint(-39,36),y+r.randint(0,5),r.randint(6,61),r.randint(1,2),a)
        box(x+12,y+6,r.randint(16,54),1,mix(a,palette[5],.4))
    save(f'sky{stage}')

def ridge(width,lo,hi):
    levels=[r.randint(lo,hi) for _ in range(m.ceil(width/32))]
    vals=[]
    for i in range(width):
        t=i/32
        a,b=levels[int(t)],levels[(int(t)+1)%len(levels)]
        vals.append(int(a+(b-a)*(t%1)+3*m.sin(i*m.tau/16)+r.random()*3))
    return vals

def castle(x,y,col,lit,windows):
    for dx,h,w in [(-34,29,10),(-23,42,12),(-11,35,9),(-3,61,17),(14,37,8),(21,29,10)]:
        a,b=x+dx,y-h
        box(a,b,w,h+5,col)
        box(a+w-2,b,2,h,lit)
        box(a-1,b,w+2,3,col)
        box(a-1,b+3,w+2,1,lit)
        for j in range(0,w+1,4): box(a+j-1,b-2,2,2,col)
        if h>40:
            box(a+3,b-15,1,14,col)
            poly([(a+4,b-15),(a+15,b-14),(a+4,b-11)],windows)
        for j in range(2,w-2,4):box(a+j,b+7,1,4,windows)
def factory(x,y,col,lit,windows):
    for i in range(5):
        h=r.randint(26,79)
        a,b=x-28+i*14,y-h
        box(a,b,8,h+6,col)
        box(a,b,2,h,lit)
        for j in [0,6,12]:
            box(a-1,b+j,10,2,lit)
        box(a,b-2,2,2,windows)
        for j in range(18):
            oval(a-3*j+3,b-3-int(j**.9)+r.randint(-2,1),2+j//2,2+j//3,(*col[:3],max(1,170-j*9)))
        box(a-3,y-20,14,23,col)
        for j in range(4):box(a+j*3-2,y-14,2,2,windows)

def scenery(stage):
    canvas(960,320)
    high,light,back,front,wins=colors(['902563 ce3961 511953 2d1447 ffb860','18668a 2394ab 23326a 171541 ff585d'][stage])
    for n,(a,b,base,hi) in enumerate([(high,light,110,174),(back,high,137,198),(front,back,169,208)]):
        heights=ridge(960,base,hi)
        if n==1:
            for x in (94,285,541,837):
                y=heights[x]-14
                (factory if stage else castle)(x,y,a,b,wins)
                for j in range(-51,51):
                    heights[x+j]=min(heights[x+j],y+max(0,abs(j)-29)*2+r.randrange(3))
        for i,y in enumerate(heights):
            box(i,y,1,320-y,a)
            if heights[i-1]<y or i%11==0:
                line([(i,y),(i-3,y+6),(i-2,y+7),(i-6,y+14)],b)
            if i%2==0 and r.random()<.56:
                for j in range(3):
                    box(i+r.randrange(7),y+5+r.randrange(19),r.randint(1,3),1,r.choice([b,b,b,wins]))
        if n==1:
            for i in range(0,959,6):
                h=r.randrange(12,40)
                box(i,210-h,6,h,a)
                for j in range(6):
                    box(i+r.randrange(5),211-h+r.randrange(h),r.randrange(1,3),1,r.choice([wins,b,b]))
    save(f'hills{stage}')
    canvas(720,350)
    col,lit,edge,pin=colors(['120e29 381644 7f204d f44562','0a0c27 28154e 512175 f93668'][stage])
    for i,y in enumerate(ridge(720,212,260)):
        box(i,y,1,350-y,col)
        if r.random()<.4: box(i,y+r.randint(1,15),1,1,lit)
    for k in range(4):
        x=24+k*180
        y=[111,156,80,138][k]
        y2=[156,80,138,111][k]
        for j in [0,5,16]:
            line([(x+i,y+j+int((y2-y)*i/180+(25+j)*m.sin(m.pi*i/180))) for i in range(181)],col)
            if k==3: line([(x+i-720,y+j+int((y2-y)*i/180+(25+j)*m.sin(m.pi*i/180))) for i in range(181)],col)
        box(x-2,y-5,5,258-y,col)
        box(x+2,y,1,241-y,lit)
        for j in [0,15]:
            box(x-13,y+j,27,3,col)
            for i in [-10,9]: box(x+i,y+j-4,2,4,col)
        box(x-1,y-7,2,2,pin)
        if stage:
            for i in range(3):
                a=x+26+i*32
                b=r.randint(143,210)
                box(a,b,30,260-b,col)
                box(a,b,30,2,edge)
                box(a+2,b-4,10,5,col)
                for j in range(10):
                    box(a+3,b+6+j*5,23,2,lit)
                    box(a+r.randint(3,18),b+6+j*5,6,1,pin)
        else:
            for a,h in [(x+59,99),(x+90,57)]:
                b=242-h
                line([(a-18,248),(a-12,b+h//3),(a,b)],col,6)
                line([(a-14,244),(a-9,b+h//3),(a+2,b)],lit)
                for sign in [-1,1]:
                    for i in range(5):
                        length=r.randint(25,49)
                        tilt=r.randint(-44,13)
                        for j in range(length):
                            t=j/length
                            xx=a+int(j*sign*(1-i*.14))
                            yy=b+int(t*tilt-13*m.sin(t*m.pi))
                            line([(xx,yy),(xx+4*sign,yy+int((1-t)*r.randrange(6,19)))],col)
                oval(a,b,5,6,col)
    save(f'near{stage}')

if __name__=='__main__':
    r.seed(1986)
    for stage in range(2):
        sky(stage)
        scenery(stage)

def logo():
    from PIL import ImageFilter
    # Outlined, sheared race lettering, with a split enamel fill
    global im,d
    shapes={
    'J':[(2,0),(10,0),(10,8),(8,10),(1,10),(0,9),(0,6),(3,6),(3,7.5),(6.5,7.5),(6.5,2.4),(2,2.4)],
    'O':[(2,0),(9,0),(10,1),(10,8),(8,10),(1,10),(0,9),(0,2)],
    'D':[(0,0),(8,0),(10,2),(10,8),(8,10),(0,10)],
    'A':[(0,10),(0,2),(2,0),(9,0),(10,1),(10,10),(6.5,10),(6.5,7),(3.5,7),(3.5,10)],
    'R':[(0,0),(9,0),(10,1),(10,5),(8,6.6),(10,10),(6,10),(4.5,7),(3.5,7),(3.5,10),(0,10)],
    'C':[(2,0),(9,0),(10,1),(10,4),(6.6,4),(6.6,2.5),(3.5,2.5),(3.5,7.5),(6.6,7.5),(6.6,6),(10,6),(10,8),(8,10),(1,10),(0,9),(0,2)],
    'E':[(0,0),(10,0),(10,2.5),(3.6,2.5),(3.6,3.8),(9,3.8),(9,6.1),(3.6,6.1),(3.6,7.5),(10,7.5),(10,10),(0,10)],
    'S':[(2,0),(10,0),(10,2.5),(3.5,2.5),(3.5,3.7),(9,3.7),(10,4.7),(10,8.5),(8.5,10),(0,10),(0,7.5),(6.4,7.5),(6.4,6.3),(1,6.3),(0,5.3),(0,2)]}
    canvas(280,124)
    for word,x,y,sx,sy,cols in [('JODA',47,7,5.0,5.25,'ffffec fff792 ffc02b ff7511 f93d37'),('RACERS',9,62,3.77,4.45,'ffffff dcfcff 86cbff 7995ff f8fbff')]:
        mask=Image.new('L',im.size)
        md=ImageDraw.Draw(mask)
        for i,k in enumerate(word):
            def points(pts):
                return [(round(x+(11*i+a)*sx+(10-b)*sy*.32),round(y+b*sy)) for a,b in pts]
            md.polygon(points(shapes[k]),255)
            if k in 'ODAR':
                top=2.5
                bot=7.5 if k in 'OD' else 4.5
                md.polygon(points([(3.55,top),(6.4,top),(6.4,bot),(3.55,bot)]),0)
        if word=='JODA':
            for n in range(3):
                md.polygon([(7+n*9,y+8+n*7),(x+18,y+8+n*7),(x+16,y+12+n*7)],255)
        outline=mask.filter(ImageFilter.MaxFilter(9))
        for off,ink in [(7,'110c2d'),(5,'ed2156'),(3,'481051'),(0,'130e2f')]:
            im.paste(c(ink),(0,off,*[im.width,im.height+off]),outline)
        for off,ink in [(3,'78164d'),(1,'ef5871'),(-1,'fff4d8')]:
            im.paste(c(ink),(0,off,im.width,im.height+off),mask)
        enamel=Image.new('RGBA',im.size)
        shades=colors(cols)
        for j in range(int(sy*10)+1):
            t=j/(sy*10)
            v=min(3.999,(2*t if t<.49 else 2*t+2) if word=='RACERS' else 4*t)
            if word=='RACERS' and t>=.49:v=3+(t-.49)*1.9
            ImageDraw.Draw(enamel).line((0,j+y,279,j+y),mix(shades[int(v)],shades[int(v)+1],v%1))
        im.paste(enamel,(0,0),mask)
        bevel=ImageChops.subtract(mask,ImageChops.offset(mask,2,2))
        im.paste(c('fffce2'),(0,0,im.width,im.height),bevel)
    for x,y in [(74,8),(212,25),(35,73),(182,106),(262,62)]:
        sparkle(x,y,5,c("fffec8"))
        sparkle(x,y,3,c("ffffff"))
    save('logo')

def bike(n,sz):
    # All layers share a pivot at the axle. Draw straight on a 128px grid.
    ink,dark,rub,mid,light,metal,white=colors("0d0a23 1f1739 332652 674576 9b92be 90d4f4 ffffea")
    shad,base,tone,hi=colors(['7a1045 d91b47 ff4932 ffbc35','134082 0762bf 00cdd8 93fff6','5e1994 dd2da8 fc62db ffcdfc','b23b17 ff870f fff129 ffffa6'][n])
    global im,d
    def output(label):
        global im
        if sz==1:
            im=im.resize((40,40),Image.Resampling.NEAREST)
            if label=='wheel':
                brush=ImageDraw.Draw(im)
                brush.ellipse((2,2,37,37),outline=base,width=2)
                for k in range(4):
                    brush.arc((3,3,36,36),k*90,k*90+58,hi,width=1)
                    brush.arc((2,2,37,37),k*90,k*90+15,white,width=1)
            if label=='fork':
                brush=ImageDraw.Draw(im)
                brush.line([(10,4),(16,6),(23,6),(31,4)],fill=tone,width=2)
                brush.line([(18,17),(19,29)],fill=hi,width=2)
        save(label+str(n)+str(sz))
    canvas(128,128)
    for rad,k in [(62,ink),(59,rub),(57,dark),(53,ink),(51,base),(49,hi),(47,shad),(45,ink),(43,(0,0,0,0))]:
        oval(64,64,rad,rad,k)
    def p(i,rad):
        return (round(64+rad*m.cos(i)),round(64+rad*m.sin(i)))
    for i in range(36):
        a=i*m.tau/36
        line([p(a,56),p(a+.06,60)],mid if i%3==0 else rub,3)
        if i%3==0:
            line([p(a,46),p(a+.11,8)],ink,4)
            line([p(a,46),p(a+.11,8)],metal if i%6==0 else mid,2)
            line([p(a,41),p(a+.13,8)],light,1)
            line([p(a,49),p(a+.04,50)],white,2)
        if i%9==0:
            d.arc((13,13,115,115),i*10,i*10+37,tone,4)
            d.arc((13,13,115,115),i*10,i*10+16,white,2)
    for rad,k in [(18,ink),(15,base),(13,hi),(11,shad),(9,ink),(6,metal)]:
        oval(64,64,rad,rad,k)
    output('wheel')
    canvas(128,128)
    for w,col in [(12,ink),(7,light),(4,white)]:
        line([(44,49),(84,79)],col,w)
    for a,b in [(44,49),(84,79)]:
        box(a-11,b-4,22,10,ink)
        box(a-9,b-2,18,4,base)
        box(a-8,b-2,14,1,hi)
    output('pedal')
    canvas(128,128)
    # fork from y=-119 to axle. Sprite bottom is 11 pixels below axle.
    for a,b,w,q in [(55,22,18,ink),(58,24,12,light),(61,24,6,white),(67,24,3,mid)]:
        box(a,b,w,39,q)
    box(51,41,26,14,ink)
    box(54,44,20,7,tone)
    box(57,44,8,7,hi)
    poly([(49,49),(78,49),(81,64),(73,119),(54,119),(45,64)],ink)
    poly([(53,52),(74,52),(77,64),(70,117),(57,117),(49,64)],shad)
    poly([(53,52),(70,52),(72,64),(65,113),(58,113),(49,64)],base)
    poly([(53,52),(63,52),(65,62),(57,98),(49,64)],tone)
    poly([(53,52),(60,52),(54,63),(56,77),(50,64)],hi)
    poly([(64,61),(58,78),(64,78),(60,93),(72,72),(66,72),(72,61)],white)
    for rad,k in [(11,ink),(8,tone),(6,shad),(4,metal),(2,white)]:oval(64,116,rad,rad,k)
    poly([(21,5),(35,4),(52,10),(74,11),(94,5),(106,5),(111,9),(110,19),(99,26),(76,31),(49,31),(26,26),(18,17)],ink)
    poly([(23,9),(36,8),(51,14),(76,15),(96,9),(106,10),(106,16),(79,24),(49,25),(26,20)],shad)
    poly([(23,9),(36,8),(51,14),(76,15),(96,9),(106,10),(106,14),(76,20),(46,20),(26,16)],tone)
    line([(24,10),(35,10),(50,16),(65,16)],hi,3)
    line([(26,10),(35,10),(39,12)],white,2)
    line([(78,15),(97,10),(105,10)],white,2)
    output('fork')
logo()
for i in range(4):
    for sz in (0,1):
        bike(i,sz)

# Fixed 5 x 7 glyphs arranged in ASCII order. Spanish accents in the extra row.
def lettering():
    letters = {
     'A':'0E11111F111111','B':'1E11111E11111E','C':'0F10101010100F','D':'1E11111111111E',
     'E':'1F10101E10101F','F':'1F10101E101010','G':'0F10101711110F','H':'1111111F111111',
     'I':'1F04040404041F','J':'0702020212120C','K':'11121418141211','L':'1010101010101F',
     'M':'111B1515111111','N':'11191513111111','O':'0E11111111110E','P':'1E11111E101010',
     'Q':'0E11111115120D','R':'1E11111E141211','S':'0F10100E01011E','T':'1F040404040404',
     'U':'1111111111110E','V':'11111111110A04','W':'1111111515150A','X':'11110A040A1111',
     'Y':'11110A04040404','Z':'1F01020408101F',
     '0':'0E11131519110E','1':'040C040404040E','2':'1E01010E10101F','3':'1E01010E01011E',
     '4':'02060A121F0202','5':'1F10101E01011E','6':'0E10101E11110E','7':'1F010204080808',
     '8':'0E11110E11110E','9':'0E11110F01010E',
     '-':'0000001F000000','+':'0004041F040400','/':'01010204081010','?':'0E110102040004',
     '!':'04040404040004','.':'00000000000606',':':'00060600060600',',':'00000000060408',
     '>':'10080402040810','<':'01020408040201','=':'00001F001F0000','|':'04040404040404',
     '*':'0004150E150400','#':'0A0A1F0A1F0A0A','%':'19190204081313',"'":'04040800000000',
     '^':'040E1504040404','_':'04040404150E04','[':'0E08080808080E',']':'0E02020202020E'}
    canvas(16*6,9*10)
    for k,j in [(k,ord(k)) for k in letters]+[(ch,128+i) for i,ch in enumerate('AEIOUN')]:
        x,y=j%16*6,j//16*10+2
        for row,v in enumerate(bytes.fromhex(letters[k])):
            for i in range(5):
                if v&(16>>i):box(x+i,y+row,1,1,c('ffffff'))
        if j>=128:
            if k=='N':line([(x,y-1),(x+1,y-2),(x+3,y-1),(x+4,y-2)],c('ffffff'))
            else:line([(x+3,y-2),(x+2,y-1)],c('ffffff'))
    box(38,82,1,1,c('ffffff'))
    box(38,84,1,5,c('ffffff'))
    save('type')
lettering()
