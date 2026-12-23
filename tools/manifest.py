import hashlib,json,zipfile,sys
from pathlib import Path
root=Path('dist')
def digest(data):
    return hashlib.sha256(data).hexdigest()
version=sys.argv[1]
out={'version':version,'platforms':{}}
for target in ['Windows-x64','macOS-Intel','macOS-ARM64']:
    path=root/f'PLOTIK-Game-{target}.zip'
    if not path.exists(): continue
    with zipfile.ZipFile(path) as z:
        files={n:digest(z.read(n)) for n in z.namelist() if not n.endswith('/')}
    exe={'Windows-x64':'Plotik.exe','macOS-Intel':'PLOTIK.app/Contents/MacOS/PlotikRules','macOS-ARM64':'PLOTIK.app/Contents/MacOS/Plotik'}[target]
    assert exe in files
    out['platforms'][target]=dict(version=version,files=files,exe=exe,name=path.name,size=path.stat().st_size,sha256=digest(path.read_bytes()))
assert out['platforms']
(root/'manifest.json').write_text(json.dumps(out,indent=2))
(root/'SHA256SUMS.txt').write_text(''.join(f'{digest(f.read_bytes())}  {f.name}\n' for f in sorted(root.iterdir()) if f.is_file() and (f.name.startswith('PLOTIK-') or f.name=='manifest.json')))
