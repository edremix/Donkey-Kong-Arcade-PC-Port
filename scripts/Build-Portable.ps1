param(
 [Parameter(Mandatory=$true)][string]$NodeRuntime,
 [Parameter(Mandatory=$true)][string]$NodeLicense,
 [string]$Version='1.1.0'
)
$ErrorActionPreference='Stop'
$repo=Split-Path -Parent $PSScriptRoot
$runtime=Join-Path $repo 'build/DonkeyKong.exe'
if(!(Test-Path $runtime)){throw 'Run Build-Game.ps1 first'}
node (Join-Path $PSScriptRoot 'audit-no-rom.cjs') $runtime
if($LASTEXITCODE -ne 0){throw 'ROM-free audit failed'}
cmake -S (Join-Path $repo 'launcher/native') -B (Join-Path $repo 'build/achievements') -A x64
if($LASTEXITCODE -ne 0){throw 'SDK configure failed: install Visual Studio C++ Build Tools and CMake'}
cmake --build (Join-Path $repo 'build/achievements') --config Release
if($LASTEXITCODE -ne 0){throw 'SDK build failed'}
$release=Join-Path $repo 'release'
$payload=Join-Path $release ('DonkeyKong-v'+$Version+'-Windows-x64')
if(Test-Path $payload){throw 'Output already exists; choose an empty release directory'}
New-Item -ItemType Directory -Force -Path $payload,(Join-Path $payload 'runtime'),(Join-Path $payload 'tools'),(Join-Path $payload 'licenses') | Out-Null
Copy-Item -LiteralPath (Join-Path $repo 'build/achievements/Release/RecompAchievements.dll') -Destination (Join-Path $payload 'runtime/RecompAchievements.dll')
Copy-Item -LiteralPath (Join-Path $repo 'achievements') -Destination $payload -Recurse
Copy-Item -LiteralPath $runtime -Destination (Join-Path $payload 'runtime/DonkeyKongRuntime.exe')
Copy-Item -LiteralPath $NodeRuntime -Destination (Join-Path $payload 'tools/node.exe')
Copy-Item -LiteralPath $NodeLicense -Destination (Join-Path $payload 'licenses/Node-LICENSE.txt')
Copy-Item -LiteralPath (Join-Path $repo 'installer/import-rom.cjs') -Destination (Join-Path $payload 'tools/import-rom.cjs')
Copy-Item -LiteralPath (Join-Path $repo 'recomplauncher.json'),(Join-Path $repo 'README.md') -Destination $payload
Copy-Item -LiteralPath (Join-Path $repo 'docs') -Destination $payload -Recurse
Copy-Item -Path (Join-Path $repo 'licenses/*') -Destination (Join-Path $payload 'licenses') -Recurse
$csc=Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
& $csc /nologo /target:winexe /platform:x64 /optimize+ /r:System.Windows.Forms.dll /r:System.Web.Extensions.dll /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll ('/win32icon:'+(Join-Path $repo 'game/assets/public-icon.ico')) ('/resource:'+(Join-Path $repo 'installer/rom-manifest.json')+',rom-manifest.json') ('/out:'+(Join-Path $payload 'DonkeyKong.exe')) (Join-Path $repo 'launcher/GameLauncher.cs') (Join-Path $repo 'launcher/AchievementBridge.cs') (Join-Path $repo 'installer/RomArchive.cs')
if($LASTEXITCODE -ne 0){throw 'Entry point compilation failed'}
$zip=$payload+'.zip'
Compress-Archive -Path (Join-Path $payload '*') -DestinationPath $zip
Get-FileHash -LiteralPath $zip -Algorithm SHA256

