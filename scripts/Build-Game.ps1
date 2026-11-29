param([Parameter(Mandatory=$true)][string]$Godot,[Parameter(Mandatory=$true)][string]$WindowsTemplate)
$ErrorActionPreference='Stop'
$repo=Split-Path -Parent $PSScriptRoot
$project=Join-Path $repo 'game'
$build=Join-Path $repo 'build'
New-Item -ItemType Directory -Force -Path $build | Out-Null
$template=Join-Path $build 'windows-template.exe'
& (Join-Path $project 'prepare_windows_icon.ps1') -Template $WindowsTemplate -Destination $template -Icon (Join-Path $project 'assets/public-icon.ico')
$preset=Join-Path $project 'export_presets.cfg'
$original=[IO.File]::ReadAllText($preset)
try {
 $custom=$template.Replace('\','/')
 [IO.File]::WriteAllText($preset,$original.Replace('custom_template/release=""',('custom_template/release="'+$custom+'"')))
 & $Godot --headless --path $project --export-release Windows (Join-Path $build 'DonkeyKong.exe')
 if($LASTEXITCODE -ne 0){throw 'Godot export failed'}
} finally {[IO.File]::WriteAllText($preset,$original)}
Write-Output ('Built ROM-free executable: '+(Join-Path $build 'DonkeyKong.exe'))
