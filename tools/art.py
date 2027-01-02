"""Build the cart atlases, pixel type and night scenery for Los Cremosos (Pillow)."""
from PIL import Image, ImageDraw
from pathlib import Path
import shutil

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

# The Diente illustration in art/logo.png is authored separately.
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

# Assemble the studio frames without rescaling them or interpolating poses.
renders=OUT.parent/'build'/'renders'
for team in range(2):
    canvas(1600,1280)
    for i in range(80):
        with Image.open(renders/f'cart{team}_{i:02}.png') as frame:
            im.paste(frame,(160*(i%10),160*(i//10)))
    save(f'cart{team}')
    canvas(960,640)
    for i in range(24):
        with Image.open(renders/f'seat{team}_{i:02}.png') as frame:
            im.paste(frame,(160*(i%6),160*(i//6)))
    save(f'seat{team}')
for name in ['hero0','hero1','bear','pin','fruit']:
    shutil.copyfile(renders/(name+'.png'),OUT/(name+'.png'))

# The two rows share a cylindrical section. Only the enamel changes at a joint.
for stage in range(2):
    canvas(128,24)
    paint=colors(['ff8fa8 ffe9d7 ff4770 fb1338 e20031 bd032c 960122 6b0524 400a2c 160e2b 381346 ff2468',
                  'ffc2ff fff3ff ff61d2 fd18a0 c00994 a31076 721b78 48175f 230c4f 130623 390c66 d834ff'][stage])
    chrome=colors('a5ccff f5ffff d3e3ff 769bef 4265be 284691 132761 121e46 0b0f26 04071c 264db9 81dfff')
    joint=colors('ffffff ffffff e4f2ff bcd1ef 8298bc 7088ac 8096c7 b7ccef f0f5ff f8fbff 7594dc 558bce')
    for x in range(128):
        for y in range(12):
            u=x%32
            shade=paint[y] if x//32%2==0 else mix(paint[y],c('220953'),.28)
            if u<2: shade=chrome[y]
            if u==31: shade=mix(shade,c('0c0921'),.46)
            box(x,y,1,1,shade)
            # Specular reflection runs along the segmented steel.
            u=x%16
            wave=abs((x%64)-32)/32
            steel=mix(chrome[y],joint[y],.73*wave**3)
            if u==15: steel=mix(steel,c('10123e'),.44)
            if u==0: steel=joint[y]
            if u==1: steel=mix(joint[y],chrome[y],.48)
            box(x,12+y,1,1,steel)
    save('lane'+str(stage))

# Two depths of skyline rendered into a repeating silhouette. No runtime random calls.
import random
rng=random.Random(67)
for stage in range(2):
    canvas(960,112)
    lights=colors(['ee1674 9b2278 f99042 402f93 d163dd 3e7edb',
                   '9f30bf 4631bf 934ce0 3471cd 0fb6df 188282'][stage])
    for layer in range(2):
        x=0
        while x<960:
            w=rng.randint(9,24) if layer==0 else rng.randint(18,42)
            h=rng.randint(25,74) if layer==0 else rng.randint(10,48)
            y=112-h
            base=c(['21134c','120e31'][layer] if not stage else ['17154b','0e0e32'][layer])
            neon=rng.choice(lights)
            box(x,y,w,h,base)
            box(x,y,2,h,mix(base,neon,.19))
            box(x,y,w,1,mix(base,neon,.5))
            kind=rng.randrange(5)
            if kind<3:
                box(x+3,y-4,w-6,5,base)
                if kind==0:
                    box(x+w//2,y-14,1,14,base)
                    box(x+w//2,y-15,1,2,neon)
            if kind==3:
                box(x+2,y,1,h,neon)
                box(x+5,y,1,h,mix(base,neon,.5))
                box(x+1,y+2,w-2,2,neon)
            else:
                stride=rng.choice((3,4,6))
                for j in range(y+4,111,3):
                    for i in range(x+3,x+w-2,stride):
                        if rng.random()<.54:
                            box(i,j,stride-2,1,mix(base,neon,rng.choice((.2,.35,.45,.9))))
            x+=w
    save('city'+str(stage))
