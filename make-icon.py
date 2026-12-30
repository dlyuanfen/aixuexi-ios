from PIL import Image, ImageDraw, ImageFilter
import math
S=1024
img=Image.new('RGB',(S,S),(255,243,214))
d=ImageDraw.Draw(img,'RGBA')
# soft background blobs
for x,y,r,c in [(180,180,260,(255,224,150,160)),(860,220,300,(190,230,210,150)),(840,880,320,(255,205,215,150)),(170,870,280,(190,210,255,140))]:
    d.ellipse([x-r,y-r,x+r,y+r],fill=c)
img=img.filter(ImageFilter.GaussianBlur(30)); d=ImageDraw.Draw(img,'RGBA')
# shadow
shadow=Image.new('RGBA',(S,S),(0,0,0,0)); sd=ImageDraw.Draw(shadow)
sd.rounded_rectangle([190,360,860,830],radius=90,fill=(120,80,40,110))
shadow=shadow.filter(ImageFilter.GaussianBlur(35)); img.paste(shadow,(0,26),shadow); d=ImageDraw.Draw(img,'RGBA')
# book cover (clay coral)
d.rounded_rectangle([170,320,854,820],radius=90,fill=(255,138,101,255))
d.rounded_rectangle([170,320,854,820],radius=90,outline=(232,105,70,255),width=10)
# pages
d.rounded_rectangle([215,365,512,775],radius=60,fill=(255,253,245,255))
d.rounded_rectangle([512,365,809,775],radius=60,fill=(255,248,230,255))
# center spine shading
d.rounded_rectangle([492,365,532,775],radius=20,fill=(240,225,195,255))
# text lines clay rounded
for i,y in enumerate(range(455,720,62)):
    d.rounded_rectangle([262,y,468,y+26],radius=13,fill=(170,200,235,255))
    d.rounded_rectangle([562,y,762,y+26],radius=13,fill=(250,190,170,255))
# highlight sheen
sheen=Image.new('RGBA',(S,S),(0,0,0,0)); sh=ImageDraw.Draw(sheen)
sh.ellipse([210,300,620,520],fill=(255,255,255,70))
sheen=sheen.filter(ImageFilter.GaussianBlur(45)); img.paste(sheen,(0,0),sheen); d=ImageDraw.Draw(img,'RGBA')
# star clay
def star(cx,cy,R,r,fill,outline):
    pts=[]
    for i in range(10):
        ang=-math.pi/2+i*math.pi/5; rad=R if i%2==0 else r
        pts.append((cx+rad*math.cos(ang),cy+rad*math.sin(ang)))
    # shadow
    d.polygon([(x,y+18) for x,y in pts],fill=(160,110,30,90))
    d.polygon(pts,fill=fill,outline=outline,width=12)
    d.ellipse([cx-52,cy-78,cx+8,cy-28],fill=(255,255,255,110))
star(512,330,185,80,(255,201,60,255),(235,160,30,255))
# small dots
for x,y,r,c in [(205,255,34,(120,200,150,255)),(825,300,28,(110,170,240,255)),(790,860,36,(255,140,180,255))]:
    d.ellipse([x-r,y-r+8,x+r,y+r+8],fill=(0,0,0,40))
    d.ellipse([x-r,y-r,x+r,y+r],fill=c)
    d.ellipse([x-r*0.45,y-r*0.6,x+r*0.1,y-r*0.05],fill=(255,255,255,120))
img.save('/home/hatch/workspace/pinyin-ios/App/Assets.xcassets/AppIcon.appiconset/AppIcon.png')
img.save('/home/hatch/workspace/your_files/aixuexi-icon.png')
print('ok')
