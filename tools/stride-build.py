"""Resolve transitive packages with the platform SDK's NuGet CA bundle."""
import subprocess,sys,re,tempfile
from pathlib import Path
for attempt in range(10):
    build=subprocess.run(['dotnet','build','game/Stride/Plotik.csproj','-c','Release',*sys.argv[1:]],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
    if not build.returncode:
        print(build.stdout[-1400:])
        break
    refs={}
    for pkg,version in re.findall(r"\[Error\] Package '([\w.\-]+) ([\w.\-]+)' from source 'https://api.nuget.org/v3/index.json': The repository primary signature",build.stdout):
        refs.setdefault(pkg,set()).add(version)
    if not refs:
        print(build.stdout[-6000:])
        sys.exit(1)
    print("Pre-restoring via dotnet SDK:",len(refs),flush=True)
    with tempfile.TemporaryDirectory() as d:
        path=Path(d)/"CompilerPackages.csproj"
        items=''.join('<PackageDownload Include="'+p+'" Version="'+';'.join('['+v+']' for v in vs)+'"/>' for p,vs in refs.items())
        path.write_text('<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net10.0</TargetFramework></PropertyGroup><ItemGroup>'+items+'</ItemGroup></Project>')
        subprocess.run(['dotnet','restore',str(path)],check=True)
else:
    raise RuntimeError("Compiler package restore did not converge")
