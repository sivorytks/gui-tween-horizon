param([Parameter(Mandatory)][string]$Out, [switch]$Focus)
# Captures the Java Minecraft (javaw) window into a PNG; used for visual comparison with the original GUI Tween.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
if (-not ('JW' -as [type])) {
    Add-Type @'
using System; using System.Runtime.InteropServices;
public class JW {
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out R r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref P p);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  public struct R { public int L, T, Rt, B; }
  public struct P { public int X, Y; }
}
'@
}
$p = Get-Process javaw -ErrorAction Stop | Where-Object MainWindowHandle -ne 0 | Select-Object -First 1
if (!$p) { throw 'No Java game window.' }
if ($Focus) { [JW]::SetForegroundWindow($p.MainWindowHandle) | Out-Null }
$r = New-Object JW+R; [JW]::GetClientRect($p.MainWindowHandle, [ref]$r) | Out-Null
$o = New-Object JW+P; [JW]::ClientToScreen($p.MainWindowHandle, [ref]$o) | Out-Null
$bm = New-Object Drawing.Bitmap $r.Rt, $r.B
$g = [Drawing.Graphics]::FromImage($bm); $g.CopyFromScreen($o.X, $o.Y, 0, 0, $bm.Size)
$bm.Save($Out); $g.Dispose(); $bm.Dispose()
"{0} {1}x{2} at {3},{4} title '{5}'" -f $Out, $r.Rt, $r.B, $o.X, $o.Y, $p.MainWindowTitle
