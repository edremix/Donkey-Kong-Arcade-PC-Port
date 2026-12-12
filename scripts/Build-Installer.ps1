param([Parameter(Mandatory=$true)][string]$GameExe,[Parameter(Mandatory=$true)][string]$NodeExe,[Parameter(Mandatory=$true)][string]$NodeLicense,[Parameter(Mandatory=$true)][string]$GodotLicenses)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$repo=Split-Path -Parent $PSScriptRoot
$compiler=Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
$build=Join-Path $repo 'build'
$payload=Join-Path $build ('payload-'+[Guid]::NewGuid().ToString('N'))
foreach($sub in @('tools','docs','licenses')){New-Item -ItemType Directory -Force -Path (Join-Path $payload $sub) | Out-Null}
Copy-Item -LiteralPath $GameExe -Destination (Join-Path $payload 'DonkeyKong.exe')
Copy-Item -LiteralPath $NodeExe -Destination (Join-Path $payload 'tools/node.exe')
Copy-Item -LiteralPath $NodeLicense -Destination (Join-Path $payload 'licenses/Node-LICENSE.txt')
Copy-Item -LiteralPath (Join-Path $repo 'installer/import-rom.cjs') -Destination (Join-Path $payload 'tools/import-rom.cjs')
Copy-Item -Path (Join-Path $repo 'docs/*') -Destination (Join-Path $payload 'docs')
Copy-Item -LiteralPath (Join-Path $repo 'README.md') -Destination $payload
Copy-Item -Path (Join-Path $GodotLicenses '*.txt') -Destination (Join-Path $payload 'licenses')
$common=@('/nologo','/target:winexe','/r:System.Windows.Forms.dll','/r:System.Drawing.dll','/r:System.Web.Extensions.dll','/r:System.IO.Compression.dll','/r:System.IO.Compression.FileSystem.dll',('/win32manifest:'+(Join-Path $repo 'installer/setup.manifest')))
& $compiler @common /main:RemoveGame ('/out:'+(Join-Path $payload 'Uninstall.exe')) (Join-Path $repo 'installer/Setup.cs') (Join-Path $repo 'installer/RomArchive.cs') (Join-Path $repo 'installer/Uninstall.cs')
if($LASTEXITCODE -ne 0){throw 'Uninstaller compilation failed'}
$zip=Join-Path $build ('payload-'+[Guid]::NewGuid().ToString('N')+'.zip')
[IO.Compression.ZipFile]::CreateFromDirectory($payload,$zip,[IO.Compression.CompressionLevel]::Optimal,$false)
$release=Join-Path $repo 'release'
New-Item -ItemType Directory -Force -Path $release | Out-Null
& $compiler @common /main:Setup ('/out:'+(Join-Path $release 'DonkeyKong-1.0.2-Setup-Without-ROM.exe')) ('/win32icon:'+(Join-Path $repo 'game/assets/public-icon.ico')) ('/resource:'+$zip+',payload.zip') ('/resource:'+(Join-Path $repo 'installer/rom-manifest.json')+',rom-manifest.json') (Join-Path $repo 'installer/Setup.cs')
if($LASTEXITCODE -ne 0){throw 'Installer compilation failed'}

