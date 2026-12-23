#!/bin/bash
# Resolve the compiler's legacy pipe and registry dependencies with the .NET
# SDK's signed-package restore before running its embedded NuGet client.
set -eu
d=$(mktemp -d)
cat > "$d/CompilerDeps.csproj" <<'XML'
<Project Sdk="Microsoft.NET.Sdk">
 <PropertyGroup><TargetFramework>net10.0</TargetFramework></PropertyGroup>
 <ItemGroup>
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
