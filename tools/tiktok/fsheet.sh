set -e; rm -f look/f[0-9].png look/f[0-9][0-9].png look/full0.png look/full1.png; node fullshot.js $1; cd look; python3 -c "
from PIL import Image
for q in range(2):
    c=Image.new('RGB',(4*500,2*870),'white')
    for i in range(8):
        n=q*8+i
        try: im=Image.open(f'f{n}.png').convert('RGB').resize((486,864))
        except Exception: continue
        c.paste(im,(i%4*500,i//4*870))
    c.save(f'full{q}.png')"
