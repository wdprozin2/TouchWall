from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
p=Path('ios/TouchWallCamera/Resources')
p.mkdir(parents=True,exist_ok=True)
im=Image.new('RGB',(1024,1024),'#3478F6')
d=ImageDraw.Draw(im)
for line in [[(155,512),(155,195),(870,195),(870,512)],[(435,840),(255,625),(288,565),(435,645),(435,440),(495,390),(555,440),(555,557),(748,640),(748,840)]]:
 d.line(line,'white',62,joint='curve')
d.arc((340,285,650,595),206,334,'white',40)
im.save(p/'Icon.png')
banner=Image.new('RGB',(320,180),'#090B10')
banner.paste(im.resize((72,72)),(124,28))
ImageDraw.Draw(banner).text((160,131),'TouchWall',font=ImageFont.truetype('arialbd.ttf',31),anchor='mm',fill='white')
banner.save('android/app/src/main/res/drawable/banner.png')
