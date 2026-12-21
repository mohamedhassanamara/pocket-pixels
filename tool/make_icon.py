import zlib, struct, sys
pal=['1A1C2C','2B2D45','4A4E6D','8B8FA8','F4EFE2','E04A4A','F08A3C','F6D25A','6CC24A','2F7D4F','4FB8B0','3E7CD8','A98BD8','F08AB4','E3C99A','8A5A3C']
icon=[
'................',
'...bbbbbbbbbb...',
'..bbbbbbbbbbbb..',
'..bb00000000bb..',
'..bb0a0000c0bb..',
'..bb0aa00cc0bb..',
'..bb00077000bb..',
'..bb00777700bb..',
'..bb00000000bb..',
'..bbbbbbbbbbbb..',
'..bb4bbbbbb5bb..',
'..b444bbbb5b5b..',
'..bb4bbbbbb5bb..',
'..bbbbbbbbbbbb..',
'...bbbbbbbbbb...',
'................',
]
def png(path, size, bg, pad):
    cell=(size-2*pad)//16
    off=(size-cell*16)//2
    rows=[]
    for y in range(size):
        row=bytearray([0])
        for x in range(size):
            cx=(x-off)//cell; cy=(y-off)//cell
            c=None
            if 0<=cx<16 and 0<=cy<16 and x>=off and y>=off:
                ch=icon[cy][cx]
                if ch!='.': c=pal[int(ch,16)]
            if c is None: c=bg
            if c is None: row+=bytes([0,0,0,0])
            else: row+=bytes.fromhex(c)+b'\xff'
        rows.append(bytes(row))
    raw=b''.join(rows)
    def chunk(t,d): return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)&0xffffffff)
    data=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',size,size,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(raw,9))+chunk(b'IEND',b'')
    open(path,'wb').write(data)
d=sys.argv[1]
png(d+'/app_icon.png',1024,pal[0],64)
png(d+'/app_icon_fg.png',1024,None,224)
