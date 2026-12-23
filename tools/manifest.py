import hashlib,json,zipfile,sys
from pathlib import Path
root=Path('dist')
def digest(data):
    return hashlib.sha256(data).hexdigest()
version=sys.argv[1]
out={'version':version,'platforms':{}}
for target in ['Windows-x64','macOS-Intel','macOS-ARM64']:
    path=root/f'PLOTIK-Game-{target}.zip'
    with zipfile.ZipFile(path) as z:
        files={n:digest(z.read(n)) for n in z.namelist() if not n.endswith('/')}
    exe=next(n for n in files if n.endswith('.exe') or '/Contents/MacOS/' in n)
    out['platforms'][target]=dict(version=version,files=files,exe=exe,name=path.name,size=path.stat().st_size,sha256=digest(path.read_bytes()))
(root/'manifest.json').write_text(json.dumps(out,indent=2))
(root/'SHA256SUMS.txt').write_text(''.join(f'{digest(f.read_bytes())}  {f.name}\n' for f in sorted(root.iterdir()) if not f.name.startswith('.')))
