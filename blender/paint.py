"""Generate tileable planking and woven, hand-drawn heraldry for the sails."""
from pathlib import Path
import numpy as np,subprocess
from math import *
root=Path(__file__).resolve().parent
np.random.seed(23)
def magick(src,*args,data=None):
    return subprocess.run(['magick',*src,*args],input=data,stdout=subprocess.PIPE,check=True).stdout
def write(name,img):
    h,w=img.shape[:2]
    magick(['-size',f'{w}x{h}','-depth','8','rgb:-'],str(root/(name+'.png')),data=np.clip(img,0,255).astype('uint8').tobytes())
def coords(w,h):
    y,x=np.mgrid[:h,:w]
    return x/w,y/h
def noise(nx,ny,u,v):
    a=np.random.randn(ny,nx)
    x,y=u*nx,v*ny
    i,j=np.floor(x).astype(int),np.floor(y).astype(int)
    s,t=x-i,y-j
    s=s*s*(3-2*s);t=t*t*(3-2*t)
    return ((1-s)*a[j%ny,i%nx]+s*a[j%ny,(i+1)%nx])*(1-t)+((1-s)*a[(j+1)%ny,i%nx]+s*a[(j+1)%ny,(i+1)%nx])*t
x,y=coords(1024,512)
warp=y+.028*noise(4,4,x,y)+.006*noise(13,11,x,y)+.003*np.sin(x*tau*5)
for u,v in [(0.23,0.3),(0.85,0.64),(.5,.91)]:
    warp+=(y-v)*1.1*np.exp(-((x-u)**2*155+(y-v)**2*100))
bark=213+10*noise(5,20,x,warp)+13*noise(10,66,x,warp)+9*noise(35,178,x,warp)+7*noise(400,370,x,y)
bark-=np.maximum(np.sin(tau*warp*40),0)**5*27
write('oak',np.stack([bark+15,bark+4,bark-7],-1))
skull='''
<g fill="#fff3cd" stroke="#311f2b" stroke-width="9" stroke-linejoin="round">
<g transform="rotate(-33 500 520)">
<path d="M259 493L745 493C743 449 805 452 790 491C837 485 825 555 790 545C789 583 738 573 745 546L259 546C267 588 206 578 214 543C170 557 175 484 214 494C197 447 266 452 259 493Z"/>
</g>
<g transform="rotate(33 500 520)">
<path d="M259 493L745 493C743 449 805 452 790 491C837 485 825 555 790 545C789 583 738 573 745 546L259 546C267 588 206 578 214 543C170 557 175 484 214 494C197 447 266 452 259 493Z"/>
</g>
<path d="M500 258C340 258 300 383 342 471Q305 547 390 560L408 618L435 623L438 578L448 630L480 633L481 580L490 637L515 637L521 580L528 632L559 626L564 580L571 623L597 618L613 560Q690 545 659 471C699 383 660 258 500 258Z"/>
</g>
<g fill="#281927">
<path d="M376 407Q399 433 478 443C469 527 349 508 376 407ZM624 407Q601 433 522 443C531 527 651 508 624 407ZM500 480L475 541L500 529L525 541Z"/>
<path d="M584 268L545 343L581 332L552 380L563 343L526 355L566 263Z"/>
</g>'''
def star(cx,cy,r,col):
    return f'<path transform="translate({cx} {cy}) scale({r})" fill="{col}" d="M0 -1L.16 -.25 L.9 0L.16 .25L0 1L-.16 .25L-.9 0L-.16 -.25Z"/>'
for i,(cloth,shadow,trim,ink) in enumerate([('#d22b37','#80152a','#ffc758','#430f21'),('#065aca','#182f88','#7de6fd','#101c44'),('#161125','#09091a','#ffda7c','#20112a')]):
    for principal in [True,False]:
        if i==2 and not principal: continue
        name=['dragon','storm','jolly'][i]+('' if principal else '_stripe')
        svg=f'''<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1000 1000">
<rect width="1000" height="1000" fill="{cloth}"/>'''
        if i<2:
            svg+=f'''<path fill="{shadow}" d="M0 0H1000V1000H0Z M95 101V891L500 948L905 891V101Z" fill-rule="evenodd"/>
<path stroke="{trim}" fill="none" stroke-width="14" d="M24 0V962L500 990L976 962V0 M73 0V906L500 963L927 906V0 M0 75H1000"/>
<path fill="{trim}" d="M0 0H260L112 108L91 260Z M1000 0H740L888 108L909 260Z"/>'''
            for u in range(125,945,75):
                svg+=star(u,887-abs(u-500)*.08,19,trim)
            for s in [1,-1]:
                svg+=f'<g transform="translate(500,500) scale({s},1)">'
                if i==0:
                    svg+=f'''<path fill="{trim}" d="M-240 273Q-386 239 -388 78L-334 153L-386 -86L-336 -42Q-401 -217 -224 -316L-279 -225L-142 -319Q-303 -135 -308 39Q-348 150 -240 273Z"/>'''
                else:
                    svg+=f'''<path fill="{trim}" d="M-225 -63L-360 -238L-322 -92L-413 -142L-335 57L-412 21L-334 187L-390 171Q-358 284 -175 315Q-302 218 -300 111Z"/>'''
                svg+='</g>'
        if principal:
            if i<2:
                svg+=f'<circle cx="500" cy="480" r="248" fill="{ink}" stroke="{trim}" stroke-width="14"/><circle cx="500" cy="480" r="233" stroke="{trim}" stroke-width="3" fill="none"/>'
                svg+=star(500,169,72,trim)+star(500,783,56,trim)
            scale=1.15 if i==2 else .98
            svg+=f'<g transform="translate(500 495) scale({scale}) translate(-500 -500)">'+skull+'</g>'
        else:
            svg+=f'''<path fill="{shadow}" d="M150 0H270V899L150 883ZM730 0H850V883L730 899Z"/>
<circle cx="500" cy="500" r="142" fill="none" stroke="{trim}" stroke-width="12"/>
<circle cx="500" cy="500" r="123" fill="none" stroke="{trim}" stroke-width="5"/>'''
            svg+='<g transform="rotate(45 500 500)">'+star(500,500,219,trim)+'</g>'+star(500,500,331,trim)+star(500,500,167,ink)
        svg+='</svg>'
        (root/(name+'.svg')).write_text(svg)
        size=1024 if principal else 512
        pic=np.frombuffer(magick(['-background',cloth,str(root/(name+'.svg'))],'-resize',f'{size}x{size}','-depth','8','rgb:-'),np.uint8).reshape((size,size,3))
        x,y=coords(size,size)
        seams=np.abs(np.sin(10*pi*x))
        tint=1.01+.028*noise(8,10,x,y)+.021*noise(54,24,x,y)+.035*noise(460,380,x,y)
        tint-=.13*np.exp(-seams**2*120)+.12*np.power(y,9)
        tint+=.026*np.cos(2*pi*x*214)*np.sin(2*pi*y*251)+.042*np.cos(x*63+.45*np.sin(y*12))
        write(name,pic*tint[:,:,None])
