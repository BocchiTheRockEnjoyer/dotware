"""Draws the dotted fastfetch logos: a picture for kitty and Ghostty, and braille text in two sizes for other terminals.
Run it in this folder. It reads logo/NAME.svg, where orange is the part that takes the accent colour and the rest is white.
framework-dots-accent then swaps the orange, for the accent or for the brand's own colour."""
import struct,subprocess,zlib
ORANGE,WHITE=(243,83,26),(255,255,255)
def load(name,w,h):
    """the logo without its margins, as large as fits in w x h, in the middle"""
    raw=subprocess.run(['rsvg-convert','-w','2400',f'logo/{name}.svg'],stdout=subprocess.PIPE,check=True).stdout
    return subprocess.run(['magick','-','-background','none','-trim','+repage','-resize',f'{w}x{h}','-gravity','center','-extent',f'{w}x{h}','-depth','8','rgba:-'],input=raw,stdout=subprocess.PIPE,check=True).stdout
def dots(name,cols,rows,sx,sy,least):
    """which dots are on: None, or whether the dot is orange. A dot is sx x sy samples."""
    w=cols*sx; raw=load(name,w,rows*sy); out=[]
    for j in range(rows):
        line=[]
        for i in range(cols):
            a=orange=0
            for y in range(j*sy,j*sy+sy):
                for x in range(i*sx,i*sx+sx):
                    k=(y*w+x)*4; a+=raw[k+3]
                    if raw[k+2]<140: orange+=raw[k+3]
            line.append(orange*2>a if a/255/sx/sy>=least else None)
        out.append(line)
    return out
chunk=lambda t,d: struct.pack('>I4s',len(d),t)+d+struct.pack('>I',zlib.crc32(t+d))
def picture(name,grid,files):
    # a 34x14-cell box in Space Mono is this shape, so the logo isn't stretched
    P=round(940/(grid+2)); W=(grid+2)*P; H=round(W*(14*1.481)/(34*.612)); D=dots(name,grid,grid,8,8,.45); dy=(H-W)/2
    o=''.join(f'<circle cx="{(i+1.5)*P}" cy="{(j+1.5)*P}" r="{.42*P}" fill="{"#f00" if v else "#00f"}"/>' for j,l in enumerate(D) for i,v in enumerate(l) if v is not None)
    px=subprocess.run(['magick','-background','none','svg:-','-depth','8','rgba:-'],input=f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 {-dy} {W} {H}">{o}</svg>'.encode(),stdout=subprocess.PIPE,check=True).stdout
    # Only a short list of colours, so framework-dots-accent can recolour it without touching the pixels:
    # orange from clear to solid, then the other colour from clear to solid
    rows=b''.join(b'\0'+bytes(round(px[k+3]/17)+(16 if px[k+2]>px[k] else 0) for k in range(y*W*4,(y+1)*W*4,4)) for y in range(H))
    for f,other in files:
        open(f,'wb').write(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',W,H,8,3,0,0,0))+chunk(b'PLTE',bytes(ORANGE)*16+bytes(other)*16)+chunk(b'tRNS',bytes(k*17 for k in range(16))*2)+chunk(b'IDAT',zlib.compress(rows,9))+chunk(b'IEND',b''))
def text(name,cols,rows,file,least=.5):
    """braille: 2x4 dots a cell. $1 is the accent and $2 the terminal's own text colour"""
    D=dots(name,cols*2,rows*4,10,12,least); B=[[0x01,0x08],[0x02,0x10],[0x04,0x20],[0x40,0x80]]; L=[]
    for r in range(rows):
        s=''; now=None
        for c in range(cols):
            on=[(y,x) for y in range(4) for x in range(2) if D[r*4+y][c*2+x] is not None]
            if not on: s+=' '; continue
            k='$1' if sum(D[r*4+y][c*2+x] for y,x in on)*2>=len(on) else '$2'
            if k!=now: s+=k; now=k
            s+=chr(0x2800+sum(B[y][x] for y,x in on))
        L.append(s.rstrip() or ' ')
    open(file,'w').write('\n'.join(L)+'\n')
#            dots across, small text size, the light-mode colour of what isn't orange
LOGOS=dict(framework=(45,(16,7),(31,31,31)),tuxedo=(45,(16,7),(31,31,31)),system76=(45,(16,7),(88,80,72)),thinkpad=(75,(30,7),(31,31,31)))
for n,(grid,small,dark) in LOGOS.items():
    d=f'../fastfetch-logos/{n}'
    picture(n,grid,((d+'.png',WHITE),(d+'-light.png',dark))); text(n,32,13,d+'.txt'); text(n,*small,d+'-small.txt')
