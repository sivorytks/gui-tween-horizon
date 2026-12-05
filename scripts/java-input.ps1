param([Parameter(Mandatory)][string]$Actions)
# Drives the Java Minecraft window for reference captures. Actions are ';'-separated:
#   click X Y | rclick X Y | move X Y | key VK (hex or decimal virtual-key) | text STRING | wait MS | shot PATH | paste TEXT (via clipboard + Ctrl+V) | burst N PREFIX
# Coordinates are in the window's client area (the same frame as scripts/java-shot.ps1 captures).
$ErrorActionPreference = 'Stop'
if (-not ('JI' -as [type])) {
    Add-Type @'
using System; using System.Runtime.InteropServices;
public class JI {
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref P p);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, UIntPtr e);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint f, UIntPtr e);
  [DllImport("user32.dll")] public static extern uint MapVirtualKey(uint code, uint type);
  public struct P { public int X, Y; }
}
'@
}
$p = Get-Process javaw -ErrorAction Stop | Where-Object MainWindowHandle -ne 0 | Select-Object -First 1
$h = $p.MainWindowHandle
[JI]::SetForegroundWindow($h) | Out-Null
function To-Screen([int]$x, [int]$y) { $o = New-Object JI+P; $o.X = $x; $o.Y = $y; [JI]::ClientToScreen($h, [ref]$o) | Out-Null; $o }
function Key([byte]$vk) { $s = [byte][JI]::MapVirtualKey($vk, 0); [JI]::keybd_event($vk, $s, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 30; [JI]::keybd_event($vk, $s, 2, [UIntPtr]::Zero) }
function Save-Burst([int]$n, [string]$prefix) {
    # Captures n frames as fast as possible; file names carry milliseconds since the burst started.
    Add-Type -AssemblyName System.Drawing
    $o = To-Screen 0 0; $frames = @(); $sw = [Diagnostics.Stopwatch]::StartNew()
    for ($i = 0; $i -lt $n; $i++) {
        $bm = New-Object Drawing.Bitmap $script:CapW, $script:CapH; $g = [Drawing.Graphics]::FromImage($bm)
        $g.CopyFromScreen($o.X, $o.Y, 0, 0, $bm.Size); $g.Dispose(); $frames += ,@($sw.ElapsedMilliseconds, $bm)
    }
    foreach ($f in $frames) { $f[1].Save(("{0}-{1:D4}.png" -f $prefix, $f[0])); $f[1].Dispose() }
}
$script:CapW = 854; $script:CapH = 480
foreach ($a in $Actions.Split(';')) {
    $t = $a.Trim().Split(' ', 2); if (!$t[0]) { continue }
    switch ($t[0]) {
        { $_ -in 'click', 'rclick', 'move' } {
            $xy = $t[1].Split(' '); $s = To-Screen $xy[0] $xy[1]; [JI]::SetCursorPos($s.X, $s.Y) | Out-Null; Start-Sleep -Milliseconds 40
            if ($_ -eq 'click') { [JI]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 40; [JI]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero) }
            if ($_ -eq 'rclick') { [JI]::mouse_event(8, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 40; [JI]::mouse_event(16, 0, 0, 0, [UIntPtr]::Zero) }
        }
        'key' { Key ([byte]([int]$t[1])) }
        'text' { foreach ($c in $t[1].ToCharArray()) { $vk = [byte][char]::ToUpper($c); Key $vk } }
        'paste' { Set-Clipboard -Value $t[1]; $c = [byte]0x11; [JI]::keybd_event($c, 0, 0, [UIntPtr]::Zero); Key 0x56; [JI]::keybd_event($c, 0, 2, [UIntPtr]::Zero) }
        'burst' { $b = $t[1].Split(' ', 2); Save-Burst ([int]$b[0]) $b[1] }
        'wait' { Start-Sleep -Milliseconds ([int]$t[1]) }
        'shot' { & "$PSScriptRoot\java-shot.ps1" -Out $t[1] | Out-Null }
    }
}
