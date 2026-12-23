#!/bin/bash
# Resolve the compiler's legacy pipe and registry dependencies with the .NET
# SDK's signed-package restore before running its embedded NuGet client.
set -eu
d=$(mktemp -d)
cat > "$d/CompilerDeps.csproj" <<'XML'
<Project Sdk="Microsoft.NET.Sdk">
 <PropertyGroup><TargetFramework>net10.0</TargetFramework></PropertyGroup>
 <ItemGroup>
  <PackageDownload Include="System.Runtime.InteropServices" Version="[4.3.0]" />
  <PackageDownload Include="System.Reflection.Primitives" Version="[4.3.0]" />
  <PackageDownload Include="System.Threading.Overlapped" Version="[4.3.0]" />
  <PackageDownload Include="System.Runtime.Handles" Version="[4.3.0]" />
  <PackageDownload Include="System.Security.AccessControl" Version="[5.0.0]" />
  <PackageDownload Include="System.Globalization" Version="[4.3.0]" />
  <PackageDownload Include="System.Runtime" Version="[4.3.0]" />
  <PackageDownload Include="Microsoft.NETCore.Platforms" Version="[5.0.0]" />
  <PackageDownload Include="System.Reflection" Version="[4.3.0]" />
  <PackageDownload Include="System.IO" Version="[4.3.0]" />
  <PackageDownload Include="System.Threading" Version="[4.3.0]" />
  <PackageDownload Include="System.Runtime.Extensions" Version="[4.3.0]" />
  <PackageDownload Include="System.Threading.Tasks" Version="[4.3.0]" />
  <PackageDownload Include="System.Security.Principal.Windows" Version="[5.0.0]" />
  <PackageDownload Include="System.Diagnostics.Debug" Version="[4.3.0]" />
  <PackageDownload Include="System.Text.Encoding" Version="[4.3.0]" />
  <PackageDownload Include="System.IO.FileSystem.Primitives" Version="[4.3.0]" />
  <PackageDownload Include="System.Net.Primitives" Version="[4.3.0]" />
  <PackageDownload Include="System.Buffers" Version="[4.3.0]" />
  <PackageDownload Include="System.Diagnostics.Tracing" Version="[4.3.0]" />
  <PackageDownload Include="System.Security.Principal" Version="[4.3.0]" />
  <PackageDownload Include="System.Resources.ResourceManager" Version="[4.3.0]" />
  <PackageReference Include="System.IO.Pipes" Version="4.3.0" />
  <PackageReference Include="System.Net.Sockets" Version="4.3.0" />
  <PackageReference Include="System.Security.AccessControl" Version="4.5.0" />
  <PackageReference Include="System.Reflection.Emit" Version="4.7.0" />
  <PackageReference Include="Microsoft.CSharp" Version="4.7.0" />
 </ItemGroup>
</Project>
XML
dotnet restore "$d/CompilerDeps.csproj"
cat > "$d/RegistryDeps.csproj" <<'XML'
<Project Sdk="Microsoft.NET.Sdk">
 <PropertyGroup><TargetFramework>net10.0</TargetFramework></PropertyGroup>
 <ItemGroup><PackageReference Include="Microsoft.Win32.Registry" Version="5.0.0" /></ItemGroup>
</Project>
XML
dotnet restore "$d/RegistryDeps.csproj"
