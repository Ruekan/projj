"""Rebuild selected LOWBORN groups in a private headless OpenPixel process."""
import base64, json, os, struct, subprocess, sys, zlib
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = ROOT / 'local-backup/a04'
sys.path.insert(0,str(ROOT/'tools'))
import assets_qa as qa

class OpenPixel:
    def __init__(self):
        exe = os.getenv('OPENPIXEL_BIN') or Path(os.environ['LOCALAPPDATA'])/'Programs/OpenPixel/resources/core/openpixel.exe'
        self.proc = subprocess.Popen([exe,'--mcp','--headless'],stdin=-1,stdout=-1)
        self.seq = 0
        self.rpc('initialize',dict(protocolVersion='2025-06-18',capabilities={},clientInfo=dict(name='LOWBORN',version='1')))
        self.rpc('notifications/initialized',{},True)
        self.call('set_feedback',auto_critique=False)

    def rpc(self,method,params,notify=False):
        self.seq+=1
        data=dict(jsonrpc='2.0',method=method,params=params)
        if not notify:
            data['id']=self.seq
        self.proc.stdin.write(json.dumps(data).encode()+b'\n')
        self.proc.stdin.flush()
        if notify:
            return
        while True:
            ret=json.loads(self.proc.stdout.readline())
            if ret.get('id')==self.seq:
                if 'error' in ret: raise ValueError(ret['error'])
                return ret['result']

    def call(self,tool,**kw):
        result=self.rpc('tools/call',dict(name=tool,arguments=kw))
        msg=next((x['text'] for x in result['content'] if x['type']=='text'),'{}')
        if result.get('isError'): raise ValueError(tool+' '+msg[:260])
        try: return json.loads(msg)
        except ValueError: return msg[:250]

    def close(self):
        self.proc.stdin.close()
        self.proc.wait(timeout=10)

def png_bytes(rows,colors):
    def chunk(tag,data):
        return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))
    pal={k:bytes.fromhex(c[1:])+b'\xff' for k,c in colors.items()}
    pal['.']=bytes(4)
    flat=b''.join(b'\0'+b''.join(pal[k] for k in row) for row in rows)
    return (b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',len(rows[0]),len(rows),8,6,0,0,0))
            +chunk(b'IDAT',zlib.compress(flat,9))+chunk(b'IEND',b''))

def original(op,a,colors,source,dest,ms):
    rows=a['rows']
    # Multidirectional motion stays a matrix. Other animated motifs use a real timeline.
    count=a['frames'] if a['dirs']==1 else 1
    w=len(rows[0])//count
    op.call('new_sprite',name=a['id']+' '+a['name'],width=w,height=len(rows),palette='none')
    op.call('set_palette',colors=list(colors.values()))
    op.call('add_layer',name='Licht und Details')
    op.call('take_snapshot')
    for f in range(count):
        if f: op.call('add_frame',copy=False)
        piece=[r[f*w:(f+1)*w] for r in rows]
        for layer in (0,1):
            paint=[''.join(k if (k in '45efklyWXYQREDFKLqr')==bool(layer) else '.' for k in row) for row in piece]
            used=set(''.join(paint))-{'.'}
            if used: op.call('paint_slice',rows=paint,layer=layer,frame=f,legend={k:colors[k] for k in sorted(used)})
    op.call('set_frame_duration',duration_ms=ms,all_frames=True)
    delta=op.call('compare_snapshot',view='front')
    stats=op.call('analyze_model')
    review=op.call('review_model',scale=1)
    op.call('save_model',path=str(source))
    if count>1: op.call('export_sheet',views=['front'],scale=1,path=str(dest))
    else: op.call('export_png',scale=1,view='front',outline=False,path=str(dest))
    return dict(review=review.get('issues',[]),stats=stats,snapshot=delta)

def main(groups):
    OUT.mkdir(exist_ok=True,parents=True)
    lines=subprocess.check_output(['node',HERE/'draw.cjs',*groups],cwd=ROOT).decode().splitlines()
    colors=json.loads(lines[0])
    records={}
    op=OpenPixel()
    try:
        for line in lines[1:]:
            a=json.loads(line)
            g,v,base=a['g'],a['v'],a['id']
            name=base+('~'+str(v) if v else '')
            dest=ROOT/a['path'].replace('res://','lowborn/')
            dest.parent.mkdir(parents=True,exist_ok=True)
            source=HERE/g/(base+'.openpixel')
            source.parent.mkdir(parents=True,exist_ok=True)
            rows=a['rows']
            size=[len(rows[0]),len(rows)]
            ms=dict(doors=130,storage=130,fx=100).get(g,100)
            if g=='motion': ms=[400,100,75,170,145,145,110,150,180,750,135,210][int(base[-2:])-1]
            rec=dict(status='erstellt',export=a['path'],size=size,alpha='.' in ''.join(rows))
            if a['frames']>1:
                anchor={'doors':[12,39],'storage':[12,18],'motion':[16,36],'fx':[16,26]}[g]
                anim=dict(cell=[a['w'],a['h']],counts=[a['frames']]*a['dirs'],ms=ms,anchor=anchor)
                if g in ('doors','storage'):anim['edgeAllowed']=True
                if g=='fx':anim['footTolerance']=14
                rec['animation']=anim
            if v:
                dest.write_bytes(png_bytes(rows,colors))
            else:
                print(base,flush=True)
                scratch=OUT/(base+'.openpixel')
                image=OUT/(base+'.png')
                result=original(op,a,colors,scratch,image,ms)
                (OUT/(base+'.json')).write_text(json.dumps(result),encoding='utf8')
                pixels,_=qa.png(image,size)
                qa.original(scratch,pixels,ms if a['dirs']==1 else None)
                expected=[[bytes.fromhex(colors[k][1:]+'ff') if k!='.' else bytes(4) for k in row] for row in rows]
                if expected!=pixels: raise ValueError('OpenPixel raster '+name)
                source.write_bytes(scratch.read_bytes())
                dest.write_bytes(image.read_bytes())
                rec['source']=source.relative_to(ROOT).as_posix()
            pixels,_=qa.png(dest,size,rec['alpha'])
            if 'animation' in rec: qa.animation(pixels,rec['animation'],name)
            records[name]=rec
    finally:
        op.close()
    if not records: raise ValueError('Specify a priority 1..6 or group')
    for group in {key.split('_')[0] for key in records}:
        part={k:r for k,r in records.items() if k.startswith(group+'_')}
        (OUT/(group+'.records')).write_text(json.dumps(part,indent=2),encoding='utf8')
    print(len(records),'exports checked')
if __name__=='__main__':main(sys.argv[1:])
