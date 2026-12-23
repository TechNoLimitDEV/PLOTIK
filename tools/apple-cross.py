"""Split universal templates on Linux and add ad-hoc bundle signatures."""
import os,sys,struct,shutil,subprocess,plistlib,zipfile
from pathlib import Path
def run(*a):
    subprocess.run(a,check=True)
root=Path('apple')
for arch,cpu in [('Intel',0x01000007),('ARM64',0x0100000c)]:
    for kind,title in [('Game','PLOTIK'),('Launcher','PLOTIK Launcher')]:
        app=root/arch/(title+'.app')
        shutil.copytree(Path('build')/app.name,app)
        info=app/'Contents/Info.plist'
        meta=plistlib.loads(info.read_bytes())
        base=app/'Contents/MacOS'
        binary=base/meta['CFBundleExecutable']
        fat=binary.read_bytes()
        magic,count=struct.unpack_from('>2I',fat)
        assert magic==0xcafebabe
        sections=[struct.unpack_from('>5I',fat,8+i*20) for i in range(count)]
        _,_,start,length,_=next(s for s in sections if s[0]==cpu)
        thin=fat[start:start+length]
        assert len(thin)==length and struct.unpack_from('<I',thin,4)[0]==cpu
        binary.write_bytes(thin)
        binary.chmod(0o755)
        if kind=='Game':
            binary.rename(base/'PlotikRules')
            for pack in (app/'Contents/Resources').glob('*.pck'):
                pack.rename(pack.with_name('PlotikRules.pck'))
            meta['CFBundleExecutable']='PlotikRules'
            if arch=='ARM64':
                shutil.copytree('bundle',base,dirs_exist_ok=True)
                meta['CFBundleExecutable']='Plotik'
                (base/'Plotik').chmod(0o755)
                for lib in base.glob('*.dylib'):lib.chmod(0o755)
                assert (base/'data').exists()
            info.write_bytes(plistlib.dumps(meta))
        run('rcodesign','sign',app)
        exe=base/meta['CFBundleExecutable']
        run('file',exe)
        assert struct.unpack_from('<I',exe.read_bytes(),4)[0]==cpu
        assert (app/'Contents/_CodeSignature/CodeResources').is_file()
        dest=Path('dist')/f'PLOTIK-{kind}-macOS-{arch}.zip'
        with zipfile.ZipFile(dest,'w',zipfile.ZIP_DEFLATED) as z:
            for file in sorted(app.rglob('*')):
                if file.is_file(): z.write(file,file.relative_to(app.parent))
        run('unzip','-tq',dest)
