param(
 [Parameter(Mandatory=$true)][string]$Package,
 [Parameter(Mandatory=$true)][string]$Rom,
 [Parameter(Mandatory=$true)][string]$TestData,
 [switch]$LivePipeTest
)
$ErrorActionPreference='Stop'
$repo=Split-Path -Parent $PSScriptRoot
$Package=(Resolve-Path -LiteralPath $Package).Path
$Rom=(Resolve-Path -LiteralPath $Rom).Path
$TestData=[IO.Path]::GetFullPath($TestData)
if(Test-Path -LiteralPath $TestData){if(@(Get-ChildItem -LiteralPath $TestData -Force).Count){throw 'Use an empty disposable test data directory'}}
if($TestData.TrimEnd('\') -eq [IO.Path]::GetPathRoot($TestData).TrimEnd('\')){throw 'Test data cannot be a drive root'}
New-Item -ItemType Directory -Force -Path $TestData,(Join-Path $repo 'build') | Out-Null
$game=Join-Path $Package 'DonkeyKong.exe'
$p=Start-Process -FilePath $game -ArgumentList @('--prepare',('--game="'+$Rom+'"'),('--data="'+$TestData+'"')) -WindowStyle Hidden -PassThru
$p.WaitForExit()
if($p.ExitCode -ne 0){throw 'Test preparation failed'}
$node=Join-Path $Package 'tools/node.exe'
& $node (Join-Path $repo 'tests/achievement-sdk.cjs') $Package $TestData
if($LASTEXITCODE -ne 0){throw 'Official SDK test mode failed'}
if($LivePipeTest){
 & $node (Join-Path $repo 'tests/achievement-pipe.cjs') $Package $TestData
 if($LASTEXITCODE -ne 0){throw 'Windows pipe protocol test failed'}
}
