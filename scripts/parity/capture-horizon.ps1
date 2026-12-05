param([Parameter(Mandatory)][string]$Candidate, [Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][string]$Scenario,
    [switch]$Fresh, [switch]$Stop, [int]$GuiScale = 2, [int]$MaxFps = 60, [int]$Frames = 14,
    [string[]]$Setting = @(), [switch]$Probe)
# Timed Horizon frame capture, named like the Java fixture: <phase>-<NN>-<ms since the input>.png.
# Each phase is: setup commands, the input command, then $Frames screenshots stamped when their reply arrives.
$ErrorActionPreference = 'Stop'
$project = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$base = Join-Path $project "target\runs\$Candidate-$Name"
$v = "$base\visual"
$out = "$v\frames"
$setup = "sleep 1; options-set guiScale $GuiScale; options-set maxFps $MaxFps; options-set enableVsync false; command gamemode survival; command clear @s"
$phases = switch ($Scenario) {
    'window' {
        $setup += '; command item replace entity @s hotbar.0 with minecraft:oak_planks 20; command item replace entity @s hotbar.1 with minecraft:chest 2; sleep 1'
        @(
            @{ name = 'open'; before = @(); input = 'open-inventory'; frames = $Frames },
            @{ name = 'close'; before = @('sleep 0.6'); input = 'key esc tap'; frames = $Frames },
            @{ name = 'reopen'; before = @('sleep 0.6'); input = 'open-inventory'; frames = 2 },
            @{ name = 'interrupt'; before = @(); input = 'key esc tap'; frames = $Frames }
        )
    }
    'items' {
        # Same pointer path as the Java fixture at GUI scale 2 in 960x540: leftPos 152, topPos 52, hotbar slot 0 at (168, 201).
        $setup += '; command item replace entity @s hotbar.0 with minecraft:chest 2; sleep 1; open-inventory; sleep 0.8'
        @(
            @{ name = 'baseline'; before = @(); input = 'scroll-at 144 201 1'; frames = 1 },
            @{ name = 'hover'; before = @('sleep 0.3'); input = 'scroll-at 168 201 1'; frames = 12 },
            @{ name = 'pickup'; before = @(); input = 'click-at 168 201'; frames = 8 },
            @{ name = 'drag'; before = @('sleep 0.2'); input = 'scroll-at 208 179 1'; frames = 12 },
            @{ name = 'placed'; before = @(); input = 'click-at 208 179'; frames = 8 }
        )
    }
    'hud' {
        # Mirrors the Java `hud` fixture steps (ReferenceCapture.hud); frames cover each Java step duration.
        # Chat hidden: command feedback would animate over the armor row and the experience number.
        $setup += '; options-set chatVisibility 2; command time set noon; command weather clear; look 0 -90; command item replace entity @s hotbar.0 with minecraft:iron_sword; command item replace entity @s hotbar.1 with minecraft:oak_planks 16; command item replace entity @s hotbar.2 with minecraft:bow; command item replace entity @s hotbar.3 with minecraft:arrow 8; command xp set @s 3 levels; command item replace entity @s armor.chest with minecraft:air; select 1; sleep 1.5'
        @(
            @{ name = 'select'; before = @(); input = 'select 2'; frames = 3 },
            @{ name = 'rewind'; before = @(); input = 'select 1'; frames = 14 },
            @{ name = 'attack'; before = @(); input = 'mouse left click'; frames = 11 },
            @{ name = 'use'; before = @('select 3', 'sleep 0.6'); input = 'mouse right down'; frames = 12 },
            @{ name = 'release'; before = @(); input = 'mouse right up'; frames = 12 },
            @{ name = 'xp'; before = @(); input = 'command xp set @s 19 levels'; frames = 12 },
            @{ name = 'armor-up'; before = @(); input = 'command item replace entity @s armor.chest with minecraft:diamond_chestplate'; frames = 12 },
            @{ name = 'armor-down'; before = @(); input = 'command item replace entity @s armor.chest with minecraft:air'; frames = 12 },
            @{ name = 'lack'; before = @('select 1', 'sleep 0.6'); input = 'command item replace entity @s hotbar.0 with minecraft:air'; frames = 13 }
        )
    }
    'overlays' {
        # Mirrors the Java `overlays` fixture (ReferenceCapture.overlays).
        $setup += '; command time set noon; command weather clear; look 0 -90; sleep 1'
        @(
            @{ name = 'chat-open'; before = @(); input = 'key t tap'; frames = 13 },
            @{ name = 'chat-close'; before = @(); input = 'key esc tap'; frames = 14 },
            @{ name = 'chat-message'; before = @(); input = 'command say GUI Tween reference message'; frames = 15 },
            @{ name = 'boss-open'; before = @('command bossbar add guitween:reference Reference', 'command bossbar set guitween:reference value 100'); input = 'command bossbar set guitween:reference players @s'; frames = 17 },
            @{ name = 'boss-hurt'; before = @(); input = 'command bossbar set guitween:reference value 20'; frames = 17 },
            @{ name = 'boss-close'; before = @(); input = 'command bossbar remove guitween:reference'; frames = 17 }
        )
    }
    'motion' {
        # Mirrors ReferenceCapture.motion at GUI scale 2 in 960x540 (leftPos 152, topPos 52):
        # hotbar.1 (186,201) = planks 20, hotbar.2 (204,201) = stick 5, hotbar.3 (222,201) = planks 10.
        # main slot 9 = (168,144), slots 18..20 = (168,162), (186,162), (204,162), crafting input 0 = (258,78), output 200 = (314,88).
        $setup += '; command item replace entity @s hotbar.1 with minecraft:oak_planks 20; command item replace entity @s hotbar.2 with minecraft:stick 5; command item replace entity @s hotbar.3 with minecraft:oak_planks 10; sleep 1; open-inventory; sleep 0.8'
        @(
            @{ name = 'move'; before = @('key shift down'); input = 'click-at 204 201'; frames = 14 },
            @{ name = 'swap'; before = @('key shift up', 'sleep 0.2', 'scroll-at 168 144 1'); input = 'key 5 tap'; frames = 14 },
            @{ name = 'same'; before = @('sleep 0.2'); input = 'click-at 186 201'; frames = 28 },
            @{ name = 'place'; before = @(); input = 'click-at 204 162'; frames = 11 },
            @{ name = 'quick'; before = @('sleep 0.2', 'click-at 204 162', 'sleep 0.1'); input = 'drag-at 168 162 186 162 204 162'; frames = 11 },
            @{ name = 'output'; before = @('sleep 0.2'); input = 'click-at 258 78'; frames = 11 }
        )
    }
    default { throw "Unknown scenario $Scenario" }
}
if ($Fresh) {
    & "$project\scripts\run-ctl.ps1" -Candidate $Candidate -Name $Name -Fresh -Commands $setup -Setting $Setting -Probe:$Probe | Out-Null
}
New-Item -ItemType Directory -Force -Path $out | Out-Null
$ctl = "$base\standalone\horizon-ctl.exe"
$socket = $v.Replace('\', '/') + '/control.json'
foreach ($p in $phases) {
    $lines = @($p.before) + @($p.input)
    $shots = 0..($p.frames - 1) | ForEach-Object { "{0}/{1}-{2:d2}.png" -f $out.Replace('\', '/'), $p.name, $_ }
    $lines += $shots | ForEach-Object { "screenshot $_" }
    $inputIndex = @($p.before).Count
    $sw = [Diagnostics.Stopwatch]::new()
    $i = 0
    $stamps = @{}
    $lines | & $ctl --socket $socket script | ForEach-Object {
        if ($i -eq $inputIndex) { $sw.Start() }
        if ($i -gt $inputIndex) { $stamps[$i - $inputIndex - 1] = [int][math]::Round($sw.Elapsed.TotalMilliseconds) }
        $i++
    }
    for ($k = 0; $k -lt $p.frames; $k++) {
        $src = "{0}\{1}-{2:d2}.png" -f $out, $p.name, $k
        if (Test-Path $src) { Rename-Item $src ("{0}-{1:d2}-{2:d4}.png" -f $p.name, $k, [int]$stamps[$k]) }
    }
}
if ($Stop) {
    Get-Process horizon-client -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq "$base\standalone\horizon-client.exe" } |
        Stop-Process -Force
}
"Captured Horizon frames at $out"
