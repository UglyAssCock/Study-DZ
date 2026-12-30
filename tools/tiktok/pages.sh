# pages.sh PDF NAME: pages side by side in look/NAME_0.png …
mkdir -p pg/$2; pdftoppm -r 105 -png "$1" pg/$2/p; cd pg/$2; python3 -c "
import glob
from PIL import Image
im=[Image.open(x).convert('RGB') for x in sorted(glob.glob('p-*.png'))]; print(len(im),'pages')
for q in range(0,len(im),2):
    a=im[q:q+2]; c=Image.new('RGB',(sum(i.width for i in a),max(i.height for i in a)),'white'); x=0
    for i in a: c.paste(i,(x,0)); x+=i.width
    c.save(f'../../look/$2_{q//2}.png')"
