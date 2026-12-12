param([Parameter(Mandatory=$true)][string]$Apk,[Parameter(Mandatory=$true)][string]$AndroidSdk)
$ErrorActionPreference='Stop'
$Apk=(Resolve-Path -LiteralPath $Apk).Path
$repo=Split-Path -Parent $PSScriptRoot
$aapt=Join-Path $AndroidSdk 'build-tools/35.0.0/aapt.exe'
$badging=(& $aapt dump badging $Apk) -join "`n"
foreach($required in @("name='org.edremix.dkong.arcade'","versionCode='1100'","versionName='1.1.0'","sdkVersion:'29'","'arm64-v8a'","'x86_64'","name='org.edremix.dkong.MobileActivity'")){if(!$badging.Contains($required)){throw "Missing package property: $required"}}
$xml=(& $aapt dump xmltree $Apk AndroidManifest.xml) -join "`n"
if($xml -notmatch 'screenOrientation[^\n]*0x1\b'){throw 'Portrait lock missing'}
if($xml -match 'debuggable[^\n]*0xffffffff'){throw 'Debuggable APK rejected'}
if($xml -match 'android.permission.(MANAGE_EXTERNAL_STORAGE|READ_EXTERNAL_STORAGE|WRITE_EXTERNAL_STORAGE)'){throw 'Unexpected broad storage permission'}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip=[IO.Compression.ZipFile]::OpenRead($Apk)
try{
 $names=@($zip.Entries | ForEach-Object {$_.FullName.Replace('\','/')})
 # These two binary files are framework metadata, not imported game data.
 $blocked=@($names | Where-Object {$_ -match '(^|/)(roms|music|sfx)/|(^|/)(pixels|boards|import-info)\.json$|\.(zip|bpr|wav|mp3|ogg|keystore|jks)$|\.bin$' -and $_ -notin @('assets/.godot/uid_cache.bin','DebugProbesKt.bin')})
 if($blocked.Count){throw "Forbidden APK entries: $blocked"}
 if('assets/rom_manifest.json' -notin $names -or 'assets/rom_importer.gdc' -notin $names){throw 'Runtime importer missing'}
 $dex=@($zip.Entries | Where-Object {$_.FullName -match '^classes[2-9][0-9]*\.dex$'})[-1]
 if(!$dex){throw 'Android activity dex missing'}
 $out=Join-Path $repo 'build/android-audit.dex'
 $input=$dex.Open();$output=[IO.File]::Create($out);$input.CopyTo($output);$input.Dispose();$output.Dispose()
 node (Join-Path $PSScriptRoot 'check-android-dex.cjs') $out
 if($LASTEXITCODE -ne 0){throw 'Activity dex audit failed'}
 "ROM-FREE ANDROID APK AUDIT OK: $($names.Count) entries; portrait, scoped picker, ARM64/x86_64, no debug flag or game assets"
}finally{$zip.Dispose()}
