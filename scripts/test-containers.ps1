param([Parameter(Mandatory)][string]$Candidate, [string]$Name = 'cont', [switch]$Fresh)
# Opens a chest, crafting table, furnace, anvil and a villager-trade-free set of containers; screenshots mid-open, settled and mid-close.
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
$base = Join-Path $project "target\runs\$Candidate-$Name"; $v = ($base + '\visual').Replace('\', '/')
if ($Fresh) { & "$PSScriptRoot\run-ctl.ps1" -Candidate $Candidate -Name $Name -Fresh -Commands 'sleep 1' }
$ctl = "$base\standalone\horizon-ctl.exe"; $sock = "$v/control.json"
function Ctl { & $ctl --socket $sock @args }
$st = (Ctl state | ConvertFrom-Json)
$p = $st.player.position
$x = [int][math]::Floor($p[0]); $y = [int][math]::Floor($p[1]); $z = [int][math]::Floor($p[2])
$blocks = [ordered]@{ chest = 'minecraft:chest'; table = 'minecraft:crafting_table'; furnace = 'minecraft:furnace'; anvil = 'minecraft:anvil'; smithing = 'minecraft:smithing_table'; enchant = 'minecraft:enchanting_table'; brewing = 'minecraft:brewing_stand'; hopper = 'minecraft:hopper'; shulker = 'minecraft:shulker_box'; grind = 'minecraft:grindstone'; loom = 'minecraft:loom'; stone = 'minecraft:stonecutter'; dispenser = 'minecraft:dispenser'; beacon = 'minecraft:beacon' }
$i = 0
foreach ($k in $blocks.Keys) {
    $bx = $x + 2; $bz = $z + $i - 5; $i++
    Ctl command "setblock $bx $y $bz $($blocks[$k])" | Out-Null
    $script = "interact $bx $y $bz; sleep 0.08; screenshot `"$v/$k-1.png`"; sleep 0.8; screenshot `"$v/$k-2.png`"; state; key escape tap; sleep 0.1; screenshot `"$v/$k-3.png`"; sleep 0.8; state"
    $out = ($script.Split(';') | ForEach-Object { $_.Trim() }) | & $ctl --socket $sock script
    $scr = ($out | Select-String -Pattern '"screen":"[a-z_]+"' -AllMatches | ForEach-Object { $_.Matches.Value }) -join ' '
    "{0}: {1}" -f $k, $scr
}
