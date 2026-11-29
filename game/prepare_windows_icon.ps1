param([Parameter(Mandatory=$true)][string]$Template,[Parameter(Mandatory=$true)][string]$Destination,[string]$Icon=(Join-Path $PSScriptRoot 'assets/app-icon.ico'))
$ErrorActionPreference='Stop'
Copy-Item -LiteralPath $Template -Destination $Destination -Force
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class ArcadeIconResource {
 [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)] public static extern IntPtr BeginUpdateResource(string path, bool delete);
 [DllImport("kernel32.dll", SetLastError=true)] public static extern bool UpdateResource(IntPtr h, IntPtr type, IntPtr name, ushort lang, byte[] data, uint length);
 [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true, EntryPoint="UpdateResourceW")] public static extern bool UpdateNamedResource(IntPtr h, IntPtr type, string name, ushort lang, byte[] data, uint length);
 [DllImport("kernel32.dll", SetLastError=true)] public static extern bool EndUpdateResource(IntPtr h, bool discard);
}
"@
$bytes=[IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $Icon))
$count=[BitConverter]::ToUInt16($bytes,4)
$group=New-Object byte[] (6+14*$count)
[Array]::Copy($bytes,0,$group,0,6)
$handle=[ArcadeIconResource]::BeginUpdateResource((Resolve-Path -LiteralPath $Destination),$false)
if($handle -eq [IntPtr]::Zero){throw 'Cannot open template resources'}
try {
 for($i=0;$i -lt $count;$i++){
  $entry=6+16*$i
  $length=[BitConverter]::ToUInt32($bytes,$entry+8)
  $offset=[BitConverter]::ToUInt32($bytes,$entry+12)
  $image=New-Object byte[] $length
  [Array]::Copy($bytes,$offset,$image,0,$length)
  $id=201+$i
  if(-not [ArcadeIconResource]::UpdateResource($handle,[IntPtr]3,[IntPtr]$id,1033,$image,$length)){throw 'Icon resource update failed'}
  [Array]::Copy($bytes,$entry,$group,6+14*$i,12)
  [Array]::Copy([BitConverter]::GetBytes([uint16]$id),0,$group,6+14*$i+12,2)
 }
 if(-not [ArcadeIconResource]::UpdateResource($handle,[IntPtr]14,[IntPtr]1,1033,$group,$group.Length)){throw 'Group icon update failed'}
 if(-not [ArcadeIconResource]::UpdateNamedResource($handle,[IntPtr]14,"GODOT_ICON",1033,$group,$group.Length)){throw 'Named icon update failed'}
 if(-not [ArcadeIconResource]::EndUpdateResource($handle,$false)){throw 'Resource commit failed'}
 $handle=[IntPtr]::Zero
} finally { if($handle -ne [IntPtr]::Zero){[ArcadeIconResource]::EndUpdateResource($handle,$true) | Out-Null} }


