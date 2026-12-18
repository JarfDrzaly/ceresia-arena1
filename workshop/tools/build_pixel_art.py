from PIL import Image,ImageDraw,ImageFont,ImageOps
from pathlib import Path
from struct import pack
import zlib
D=Path(__file__).resolve().parents[1] / 'art'
D.mkdir(parents=True,exist_ok=True)
P={
'dani': ['#201829','#b87535','#f1bf54','#ffed9a','#e69777','#ffd0a2','#722d88','#392e65','#df6c35','#aaa5c6','#f1dbee'],
'angela':['#261927','#7a253d','#c73942','#f76f59','#e69777','#ffd0a2','#197d7e','#583b79','#a177c6','#e3ab50','#ffe59a'],
'tilly':['#261c2b','#594255','#986c68','#cba281','#bb775b','#f8bc90','#76e2e3','#304d59','#587c79','#c48f50','#ffe3a2'],
'visitor':['#202331','#344258','#5a6576','#8995a1','#b38261','#e4af7c','#607996','#3c4f54','#798b72','#b98253','#f2d39a']}
def draw(w,h):
 im=Image.new('RGBA',(w,h)); return im,ImageDraw.Draw(im)
def portrait(who):
 p=P[who]; im,g=draw(48,48)
 def poly(i,xy): g.polygon(xy,fill=p[i])
 def line(i,xy,w=1): g.line(xy,fill=p[i],width=w)
 poly(0,[(6,47),(8,37),(14,33),(12,30),(10,17),(13,8),(19,4),(31,4),(37,8),(40,15),(38,31),(34,34),(41,39),(43,47)])
 poly(1,[(12,17),(14,9),(20,5),(30,5),(36,9),(39,15),(37,30),(32,35),(15,34)])
 poly(2,[(14,14),(18,7),(26,5),(33,7),(37,11),(38,19),(35,26),(34,12),(27,14),(20,19),(15,21),(15,32),(12,29)])
 poly(3,[(17,11),(21,8),(29,7),(33,8),(30,9),(23,10),(18,14)])
 poly(7,[(7,47),(10,38),(17,35),(20,33),(29,33),(32,35),(38,38),(42,47)])
 poly(8,[(12,40),(19,36),(24,41),(30,36),(37,40),(38,47),(10,47)])
 poly(9,[(10,38),(15,36),(19,39),(15,44),(9,44)])
 poly(9,[(35,36),(39,39),(41,44),(35,44),(31,39)])
 poly(4,[(16,19),(20,16),(30,14),(34,16),(35,23),(33,30),(29,34),(24,36),(19,34),(16,30),(15,24)])
 poly(5,[(17,18),(23,16),(30,15),(33,17),(33,26),(31,30),(25,34),(20,32),(17,28)])
 poly(2,[(13,18),(15,13),(20,11),(30,11),(33,14),(29,18),(25,20),(24,18),(19,21),(16,21),(15,26)])
 if who=='angela':
  poly(2,[(12,20),(17,20),(16,29),(18,32),(14,38),(10,36),(13,31)])
  poly(2,[(34,14),(38,17),(37,29),(39,34),(35,40),(31,38),(34,30)])
  line(9,[(16,20),(20,18),(26,19),(33,17)],2);g.rectangle((24,18,26,20),fill='#f77679')
 if who=='dani':
  poly(3,[(16,14),(22,11),(29,11),(22,16),(18,18)])
  line(10,[(15,38),(17,39)],1)
 for x in (19,28):
  poly(0,[(x-1,23),(x+4,22),(x+5,23),(x+4,27),(x,27)])
  g.rectangle((x+1,23,x+3,26),fill=p[6]);g.point((x+1,23),fill='#fff2de')
 line(4,[(25,25),(24,28),(26,28)])
 line(1,[(23,31),(25,32),(28,30)])
 if who=='tilly':
  for x in (19,30):
   g.ellipse((x-5,19,x+5,29),fill=p[7],outline=p[9],width=2)
   line(6,[(x+2,26),(x-2,26),(x-3,23),(x-1,21),(x+2,22),(x+2,24),(x,24)])
  line(9,[(24,23),(26,23)],2)
  g.rectangle((19,42,30,46),fill=p[7]);line(10,[(20,42),(25,42)])
 if who=='visitor':
  poly(7,[(10,15),(14,8),(21,5),(32,5),(38,11),(39,17),(31,16),(21,17),(10,20)])
  line(9,[(12,16),(21,14),(37,14)],2)
 return im

def sprite(who,direction,cell):
 p=P[who]; im,g=draw(24,36)
 def q(i,xy): g.polygon(xy,fill=p[i])
 a=who=='angela'; y=0 if a else 3
 q(0,[(4,9+y),(6,5+y),(10,3+y),(15,3+y),(19,5+y),(21,9+y),(21,20),(19,23),(23,27),(21,30),(17,30),(17,34),(12,34),(11,31),(10,34),(5,34),(5,30),(2,29),(2,25),(5,22),(3,19)])
 q(1,[(4,10+y),(7,6+y),(16,4+y),(20,8+y),(20,20),(17,24),(5,23),(4,18)])
 q(7,[(6,22),(18,22),(21,27),(19,29),(16,28),(16,33),(13,33),(11,29),(9,33),(6,33),(6,29),(3,28),(4,25)])
 q(8,[(6,23),(17,23),(19,27),(16,28),(7,28),(5,26)])
 g.rectangle((6,31,9,33),fill=p[9] if a else p[10]);g.rectangle((13,31,16,33),fill=p[9] if a else p[10])
 if direction=='back':
  q(2,[(5,10+y),(8,6+y),(15,5+y),(18,7+y),(19,10+y),(18,21),(15,25),(10,25),(6,22)])
  q(3,[(7,10+y),(9,7+y),(15,6+y),(17,8+y),(11,8+y),(8,12+y)])
 elif direction in ('left','right'):
  q(5,[(11,11+y),(18,10+y),(19,13+y),(21,15+y),(19,17+y),(19,19+y),(15,21),(11,20)])
  q(2,[(5,10+y),(8,6+y),(14,5+y),(18,7+y),(19,10+y),(15,13+y),(11,12+y),(11,19),(9,22),(5,20)])
  q(3,[(7,10+y),(10,7+y),(15,6+y),(17,8+y),(11,8+y),(9,11+y)])
  g.rectangle((17,14+y,18,16+y),fill=p[6])
  g.point((17,14+y),fill=p[10]);g.point((18,19+y),fill=p[4])
  if a:g.line([(13,11+y),(18,11+y)],fill=p[9])
 else:
  q(4,[(6,12+y),(17,11+y),(19,15+y),(18,19+y),(16,21),(10,21),(7,19+y)])
  q(5,[(7,12+y),(17,11+y),(18,16+y),(16,20),(10,20),(8,18+y)])
  q(2,[(5,10+y),(8,6+y),(15,5+y),(19,8+y),(19,12+y),(16,11+y),(13,13+y),(11,11+y),(7,14+y),(6,18+y)])
  q(3,[(7,10+y),(9,7+y),(15,6+y),(16,7+y),(11,8+y),(9,11+y)])
  for x in (9,15):
   g.rectangle((x,14+y,x+1,16+y),fill=p[6]);g.point((x,14+y),fill=p[10])
  if a:g.line([(7,12),(12,11),(18,12)],fill=p[9]);g.point((12,11),fill='#ec6f87')
 if direction=='left': im=ImageOps.mirror(im)
 if cell==64:
  # Redraw sparse highlights at a finer pixel density, not in-game zoom.
  im=im.resize((36,54),Image.Resampling.NEAREST)
  gg=ImageDraw.Draw(im)
  if direction!='back':
   for k in range(4):
    yy=40+k//2; xx=(13+(k%2)*2) if direction!='right' else (24+(k%2)*2)
    if im.getpixel((xx,yy))[3]: gg.point((xx,yy),fill=p[9])
 out=Image.new('RGBA',(cell,cell));out.alpha_composite(im,((cell-im.width)//2,int(cell*.84)-round(im.height*35/36)))
 return out
def ase(path,frames):
 w,h=frames[0].size
 def chunk(k,b):return pack('<IH',len(b)+6,k)+b
 layer=chunk(0x2004,pack('<HHHHHHB',3,0,0,0,0,0,255)+b'\0'*3+pack('<H',6)+b'Pixels')
 data=b''
 for j,im in enumerate(frames):
  cel=chunk(0x2005,pack('<HhhBHh',0,0,0,255,2,0)+b'\0'*5+pack('<HH',w,h)+zlib.compress(im.tobytes()))
  payload=(layer if j==0 else b'')+cel
  data+=pack('<IHHH',len(payload)+16,0xF1FA,2 if j==0 else 1,100)+b'\0'*6+payload
 header=pack('<IHHHHHIHIIB',len(data)+128,0xA5E0,len(frames),w,h,32,1,100,0,0,0)+b'\0'*3+pack('<HBBhhHH',0,1,1,0,0,0,0)+b'\0'*84
 assert len(header)==128
 path.write_bytes(header+data)
for who in P:
 im=portrait(who);im.save(D/f'portrait_{who}.png');ase(D/f'portrait_{who}.aseprite',[im])
for who in ('dani','angela'):
 for cell in (48,64):
  frames=[sprite(who,d,cell) for d in ('front','back','left','right')]
  sheet=Image.new('RGBA',(cell*4,cell))
  for i,im in enumerate(frames):sheet.alpha_composite(im,(i*cell,0))
  sheet.save(D/f'{who}_{cell}.png');ase(D/f'{who}_{cell}.aseprite',frames)
