"""Exercise the actual exported executables on a fresh Actions VM."""
import os, platform, subprocess, sys, time, pathlib, shutil
from pathlib import Path
target=sys.argv[1]
def run(*a,timeout=60):
    print(*a,flush=True)
    subprocess.run(a,check=True,timeout=timeout)
print(platform.platform(), platform.machine(),flush=True)
if target=='Windows-x64':
    shutil.unpack_archive(f'PLOTIK-Game-{target}.zip','unpacked')
    game=Path('unpacked/PLOTIK.exe').resolve()
    launcher=Path('PLOTIK-Launcher-Windows-x64.exe').resolve()
else:
    run('ditto','-x','-k',f'PLOTIK-Game-{target}.zip','unpacked')
    run('hdiutil','attach',f'PLOTIK-Launcher-{target}.dmg','-mountpoint','/Volumes/PlotikTest','-nobrowse')
    game=next(Path('unpacked').glob('*.app/Contents/MacOS/*')).resolve()
    launcher=next(Path('/Volumes/PlotikTest').glob('*.app/Contents/MacOS/*'))
    for binary in [game,launcher]:
        run('lipo','-verify_arch','arm64' if 'ARM' in target else 'x86_64',binary)
        run('codesign','--verify','--deep','--strict',binary.parents[2])
for exe in [launcher,game]:
    run(exe,'--headless','--','--smoke')
env=dict(os.environ,PLOTIK_PASSWORD='local-test')
host=subprocess.Popen([game,'--headless','--','--server'],env=env)
try:
    time.sleep(3)
    assert host.poll() is None
    subprocess.run([game,'--headless','--','--probe'],env=env,check=True,timeout=40)
    print('NATIVE_PAIR_OK',target)
finally:
    host.terminate()
    host.wait(timeout=10)
