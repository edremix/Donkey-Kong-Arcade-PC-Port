param(
 [Parameter(Mandatory=$true)][string]$Godot,
 [Parameter(Mandatory=$true)][string]$AndroidSdk,
 [Parameter(Mandatory=$true)][string]$JavaSdk,
 [Parameter(Mandatory=$true)][string]$Keystore,
 [string]$KeyAlias='edremix'
)
$ErrorActionPreference='Stop'
if(!$env:DKONG_RELEASE_PASSWORD){throw 'Set DKONG_RELEASE_PASSWORD in this process; never put it in source control'}
$repo=Split-Path -Parent $PSScriptRoot
node (Join-Path $PSScriptRoot 'audit-no-rom.cjs')
if($LASTEXITCODE -ne 0){throw 'ROM-free source audit failed'}
$project=Join-Path $repo 'build/android-project'
if(Test-Path -LiteralPath $project){throw 'Use an empty build/android-project directory'}
New-Item -ItemType Directory -Force -Path $project,(Join-Path $repo 'release') | Out-Null
# Copy only public project sources. Do not copy caches or locally generated/imported assets.
Get-ChildItem -LiteralPath (Join-Path $repo 'game') -File | Where-Object {$_.Extension -notin @('.uid','.import')} | Copy-Item -Destination $project
New-Item -ItemType Directory -Force -Path (Join-Path $project 'assets'),(Join-Path $project 'licenses') | Out-Null
Copy-Item -LiteralPath (Join-Path $repo 'game/assets/public-icon.svg'),(Join-Path $repo 'game/assets/public-icon.ico') -Destination (Join-Path $project 'assets')
foreach($license in @('Godot-LICENSE.txt','Godot-COPYRIGHT.txt','RecompAchievements-LICENSE.txt','rcheevos-LICENSE.txt','cJSON-LICENSE.txt')){
 Copy-Item -LiteralPath (Join-Path $repo ('licenses/'+$license)) -Destination (Join-Path $project 'licenses')
}
$settings=Join-Path $project 'project.godot'
$text=[IO.File]::ReadAllText($settings).Replace('run/main_scene="res://Main.tscn"','run/main_scene="res://Import.tscn"')
[IO.File]::WriteAllText($settings,$text)
$unsigned=Join-Path $repo 'build/DonkeyKong-android-unsigned.apk'
& $Godot --headless --path $project --export-release Android $unsigned
if($LASTEXITCODE -ne 0){throw 'Android export failed'}
$androidJar=Join-Path $AndroidSdk 'platforms/android-35/android.jar'
$stubs=Join-Path $repo 'build/android-stubs'
$classes=Join-Path $repo 'build/android-classes'
$dex=Join-Path $repo 'build/android-dex'
New-Item -ItemType Directory -Force -Path $stubs,$classes,$dex | Out-Null
& (Join-Path $JavaSdk 'bin/javac.exe') -source 8 -target 8 -classpath $androidJar -d $stubs (Join-Path $repo 'android/stubs/com/godot/game/GodotApp.java')
if($LASTEXITCODE -ne 0){throw 'Godot API stub compile failed'}
& (Join-Path $JavaSdk 'bin/jar.exe') cf (Join-Path $repo 'build/android-stubs.jar') -C $stubs .
& (Join-Path $JavaSdk 'bin/javac.exe') -source 8 -target 8 -classpath ($androidJar+';'+$stubs) -d $classes (Join-Path $repo 'android/MobileActivity.java')
if($LASTEXITCODE -ne 0){throw 'Android activity compile failed'}
$program=@(Get-ChildItem -LiteralPath $classes -Filter *.class -File -Recurse | ForEach-Object {$_.FullName})
& (Join-Path $JavaSdk 'bin/java.exe') -cp (Join-Path $AndroidSdk 'build-tools/35.0.0/lib/d8.jar') com.android.tools.r8.D8 --release --min-api 29 --lib $androidJar --classpath (Join-Path $repo 'build/android-stubs.jar') --output $dex @program
if($LASTEXITCODE -ne 0){throw 'Android activity dex build failed'}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$manifest=Join-Path $repo 'build/android-manifest.bin'
$archive=[IO.Compression.ZipFile]::Open($unsigned,[IO.Compression.ZipArchiveMode]::Update)
try{
 $entry=$archive.GetEntry('AndroidManifest.xml')
 $memory=[IO.MemoryStream]::new();$stream=$entry.Open();$stream.CopyTo($memory);$stream.Dispose()
 [IO.File]::WriteAllBytes($manifest,$memory.ToArray());$memory.Dispose()
 node (Join-Path $PSScriptRoot 'android-min-sdk.cjs') $manifest
 if($LASTEXITCODE -ne 0){throw 'Android minimum SDK patch failed'}
 $entry.Delete()
 $entry=$archive.CreateEntry('AndroidManifest.xml',[IO.Compression.CompressionLevel]::Optimal)
 $stream=$entry.Open();$bytes=[IO.File]::ReadAllBytes($manifest);$stream.Write($bytes,0,$bytes.Length);$stream.Dispose()
 $index=2
 while($archive.GetEntry('classes'+$index+'.dex')){$index++}
 $entry=$archive.CreateEntry('classes'+$index+'.dex',[IO.Compression.CompressionLevel]::Optimal)
 $stream=$entry.Open();$bytes=[IO.File]::ReadAllBytes((Join-Path $dex 'classes.dex'));$stream.Write($bytes,0,$bytes.Length);$stream.Dispose()
}finally{$archive.Dispose()}
$tools=Join-Path $AndroidSdk 'build-tools/35.0.0'
$aligned=Join-Path $repo 'build/DonkeyKong-android-aligned.apk'
$apk=Join-Path $repo 'release/DonkeyKong-v1.1.0-android-universal.apk'
& (Join-Path $tools 'zipalign.exe') -f -P 16 4 $unsigned $aligned
if($LASTEXITCODE -ne 0){throw 'APK alignment failed'}
$env:JAVA_HOME=$JavaSdk
& (Join-Path $JavaSdk 'bin/java.exe') -jar (Join-Path $tools 'lib/apksigner.jar') sign --ks $Keystore --ks-key-alias $KeyAlias --ks-pass env:DKONG_RELEASE_PASSWORD --key-pass env:DKONG_RELEASE_PASSWORD --v4-signing-enabled false --out $apk $aligned
if($LASTEXITCODE -ne 0){throw 'APK signing failed'}
& (Join-Path $JavaSdk 'bin/java.exe') -jar (Join-Path $tools 'lib/apksigner.jar') verify --verbose --print-certs $apk
if($LASTEXITCODE -ne 0){throw 'Signature verification failed'}
Get-FileHash -LiteralPath $apk -Algorithm SHA256
