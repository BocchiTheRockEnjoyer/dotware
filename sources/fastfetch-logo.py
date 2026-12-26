"""Draws the dot-matrix fastfetch logo (PNG for kitty, braille text for other terminals) from the logo's outline.

fastfetch-logo.py logo/gear.svg ../terminal/fastfetch/framework-dots.png ../terminal/fastfetch/framework-dots.txt
"""
import sys,subprocess
src,png,txt=sys.argv[1:]
# coverage of the vector logo, sampled finely
N=1024
raw=subprocess.run(['magick','-background','none','-density','3000',src,'-trim','+repage','-resize',f'{N}x{N}','-gravity','center','-background','none','-extent',f'{N}x{N}','-alpha','extract','-depth','8','gray:-'],stdout=subprocess.PIPE,check=True).stdout
def cov(x0,y0,x1,y1):
    X0,X1,Y0,Y1=[int(max(0,min(N,v*N))) for v in(x0,x1,y0,y1)]
    if X1<=X0 or Y1<=Y0: return 0
    st=max(1,(X1-X0)//6); n=s=0
    for y in range(Y0,Y1,st):
        for x in range(X0,X1,st): s+=raw[y*N+x]; n+=1
    return s/n/255
# one flat colour: the theme's orange, which framework-dots-accent swaps for the accent
G=45; pad=1; P=20; W=(G+2*pad)*P; ORANGE='#f3531a'
o=[f'<circle cx="{(i+pad+.5)*P}" cy="{(j+pad+.5)*P}" r="{.42*P}"/>' for j in range(G) for i in range(G) if cov(i/G,j/G,(i+1)/G,(j+1)/G)>=.45]
# a 34x14-cell box in Space Mono is this shape, so the logo isn't stretched
H=round(W*(14*1.481)/(34*.612)); dy=(H-W)/2
svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 {-dy} {W} {H}" fill="{ORANGE}">{"".join(o)}</svg>'
rgba=subprocess.run(['magick','-background','none','svg:-','-depth','8','rgba:-'],input=svg.encode(),stdout=subprocess.PIPE,check=True).stdout
# Palette picture with transparency, so framework-dots-accent can recolour it without touching the pixels.
# Every entry is the same orange, from clear to solid.
import struct,zlib
rows_=[b'\0'+bytes(round(a/17) for a in rgba[y*W*4+3:(y+1)*W*4:4]) for y in range(H)]
ch=lambda t,d: struct.pack('>I4s',len(d),t)+d+struct.pack('>I',zlib.crc32(t+d))
open(png,'wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',W,H,8,3,0,0,0))+ch(b'PLTE',bytes.fromhex(ORANGE[1:])*16)+ch(b'tRNS',bytes(k*17 for k in range(16)))+ch(b'IDAT',zlib.compress(b''.join(rows_),9))+ch(b'IEND',b''))
# braille: 2x4 dots a cell; fewer rows than columns because cells are tall
cols,rows=32,13
dw,dh=cols*2,rows*4
L=[]
B=[[0x01,0x08],[0x02,0x10],[0x04,0x20],[0x40,0x80]]
for r in range(rows):
    s=''
    for c in range(cols):
        v=0
        for y in range(4):
            for x in range(2):
                i,j=c*2+x,r*4+y
                if cov(i/dw,j/dh,(i+1)/dw,(j+1)/dh)>=.5: v|=B[y][x]
        s+=chr(0x2800+v) if v else ' '
    L.append('$1'+s.rstrip())
open(txt,'w').write('\n'.join(L)+'\n'); print('\n'.join(x[2:] for x in L))
