# vm-taousb.py 07/12 - thu Tao USB muc 1 trong may ao Windows (lam lai Job 4). Chi doc/ghi o ao, khong dung o that.
# python vm-taousb.py <disk.qcow2> <usb.img> <phut>   (truoc do: python -m http.server 8000 --bind 127.0.0.1 -d <thu muc co chay-vm.ps1, TMN-TaoUSB.ps1, goi.json>)
import subprocess,socket,time,os,sys,zlib,struct
Q='D:/TMN-PE/vm/qemu'; OUT='D:/TMN-PE/thu-0612/kq-taousb'; os.makedirs(OUT,exist_ok=True)
disk,img,phut=sys.argv[1],sys.argv[2],float(sys.argv[3]); port=4471
def png(ppm,dst):
    d=open(ppm,'rb').read(); i=0; tok=[]
    while len(tok)<4:
        while d[i] in b' \n\r\t': i+=1
        j=i
        while d[j] not in b' \n\r\t': j+=1
        tok.append(d[i:j]); i=j
    i+=1; w,h=int(tok[1]),int(tok[2])
    raw=b''.join(b'\0'+d[i+y*w*3:i+(y+1)*w*3] for y in range(h))
    c=lambda t,b: struct.pack('>I',len(b))+t+b+struct.pack('>I',zlib.crc32(t+b))
    open(dst,'wb').write(b'\x89PNG\r\n\x1a\n'+c(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2,0,0,0))+c(b'IDAT',zlib.compress(raw))+c(b'IEND',b''))
a=[Q+'/qemu-system-x86_64.exe','-name','taousb','-machine','q35','-m','4096','-smp','4','-display','none','-vga','std','-accel','whpx','-cpu','Skylake-Client-v1',
   '-nic','user','-monitor',f'tcp:127.0.0.1:{port},server,nowait','-device','qemu-xhci,id=x','-device','usb-tablet,bus=x.0',
   '-drive',f'file={disk},if=ide,format=qcow2','-drive',f'file={img},format=raw,if=none,id=u1','-device','usb-storage,bus=x.0,drive=u1,removable=on','-boot','c']
if os.environ.get('VM_ACCEL')=='tcg': a[a.index('whpx')]='tcg'
if os.environ.get('VM_FW')=='uefi': a+=['-drive',f'if=pflash,format=raw,readonly=on,file={Q}/share/edk2-x86_64-code.fd']
err=open(f'{OUT}/qemu.log','w'); p=subprocess.Popen(a,stdout=err,stderr=err,creationflags=0x08000000)
M={' ':'spc','-':'minus',':':'shift-semicolon',';':'semicolon',chr(92):'backslash','.':'dot','$':'shift-4','/':'slash','=':'equal',',':'comma'}
try:
    time.sleep(2)
    if p.poll() is not None: print('qemu thoat',p.returncode,open(f'{OUT}/qemu.log').read()[-600:]); sys.exit(1)
    s=socket.create_connection(('127.0.0.1',port),10); s.settimeout(1)
    def cmd(c):
        s.sendall((c+'\n').encode()); time.sleep(0.4)
        try: s.recv(65536)
        except Exception: pass
    def chup(tag):
        f=f'{OUT}/x.ppm'; cmd(f'screendump {f}'); time.sleep(1)
        try: png(f,f'{OUT}/{tag}.png'); os.remove(f); print('chup',tag,flush=True)
        except Exception as e: print('loi chup',tag,e,flush=True)
    t0=time.time(); go=float(os.environ.get('VM_GO','180')); da=False; n=30
    while time.time()-t0<phut*60 and p.poll() is None:
        time.sleep(max(0,t0+n-time.time())); chup(f'{n:05d}s')
        if not da and time.time()-t0>=go:
            da=True; cmd('sendkey spc'); time.sleep(3); cmd('sendkey meta_l-r'); time.sleep(3)
            t="powershell -ep bypass -c iwr http://10.0.2.2:8000/chay-vm.ps1 -useb -o c:"+chr(92)+"c.ps1; c:"+chr(92)+"c.ps1"
            for ch in t:
                k=M.get(ch) or (('shift-'+ch.lower()) if ch.isupper() else ch); cmd('sendkey '+k)
            chup('go-lenh'); cmd('sendkey ctrl-shift-ret'); time.sleep(6); chup('go-uac'); cmd('sendkey alt-y'); time.sleep(5); chup('go-sau'); print('da go lenh luc',int(time.time()-t0),flush=True)
        n+=30
    print('may ao tu tat' if p.poll() is not None else 'het gio')
finally:
    if p.poll() is None: p.kill()
    print('ket thuc rc',p.wait(),'sau',int(time.time()-t0),'giay',flush=True)
