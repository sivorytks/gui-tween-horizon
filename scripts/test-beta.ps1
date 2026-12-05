param(
    [Parameter(Mandatory)][ValidatePattern('^[a-z0-9-]+$')][string]$Candidate,
    [ValidatePattern('^[a-z0-9-]+$')][string]$Name = 'regression'
)

$ErrorActionPreference = 'Stop'
$steps = @(
    # The control socket can accept commands before the local player joins.
    'sleep 2.5'
    'command gamemode survival'
    'sleep 0.25'
    'state'
    'command item replace entity @s hotbar.0 with minecraft:oak_planks 16'
    'command item replace entity @s hotbar.1 with minecraft:iron_sword'
    'command item replace entity @s hotbar.2 with minecraft:bow'
    'command item replace entity @s hotbar.3 with minecraft:arrow 8'
    'key e tap'
    'screenshot "{v}/01-window-open.png"'
    'sleep 0.45'
    'scroll-at 408 337 0'
    'screenshot "{v}/02-tooltip.png"'
    'sleep 0.35'
    'screenshot "{v}/03-hover.png"'
    'click-at 408 337'
    'screenshot "{v}/04-pickup.png"'
    'scroll-at 474 316 0'
    'screenshot "{v}/05-sway.png"'
    'click-slot 100 right'
    'sleep 0.1'
    'screenshot "{v}/06-output.png"'
    'sleep 0.35'
    'click-slot 0'
    'click-slot 200'
    'click-slot 4'
    'inventory'
    'click-slot 0 shift'
    'screenshot "{v}/07-flight.png"'
    'sleep 0.4'
    'key escape tap'
    'screenshot "{v}/08-window-close.png"'
    'sleep 0.6'
    'select 2'
    'screenshot "{v}/09-hotbar.png"'
    'look 0 -70'
    'mouse left click'
    'screenshot "{v}/10-attack.png"'
    'select 3'
    'mouse right down'
    'sleep 0.2'
    'screenshot "{v}/11-use.png"'
    'mouse right up'
    'command xp set @s 19 levels'
    'sleep 0.1'
    'screenshot "{v}/12-xp.png"'
    'command item replace entity @s armor.chest with minecraft:diamond_chestplate'
    'sleep 0.1'
    'screenshot "{v}/13-armor.png"'
    'select 2'
    'sleep 0.4'
    'key q tap'
    'screenshot "{v}/14-lack.png"'
    'key t tap'
    'screenshot "{v}/15-chat-open.png"'
    'type GUI Tween beta verification'
    'key enter tap'
    'screenshot "{v}/16-chat-close.png"'
    'sleep 0.4'
    'messages'
    'command bossbar add guitween:beta Reference'
    'command bossbar set guitween:beta value 100'
    'command bossbar set guitween:beta players @s'
    'sleep 0.1'
    'screenshot "{v}/17-boss-show.png"'
    'sleep 0.6'
    'command bossbar set guitween:beta value 20'
    'sleep 0.1'
    'screenshot "{v}/18-boss-hurt.png"'
    'sleep 0.4'
    'command bossbar remove guitween:beta'
    'sleep 0.1'
    'screenshot "{v}/19-boss-hide.png"'
    'state'
    'quit'
)
& "$PSScriptRoot/run-ctl.ps1" -Candidate $Candidate -Name $Name -Fresh -Stop -Seed 574 `
    -Setting 'window_close=true' -Commands ($steps -join '; ')
$project = Split-Path $PSScriptRoot -Parent
$visual = Join-Path $project "target/runs/$Candidate-$Name/visual"
$rows = @(Get-Content -LiteralPath "$visual/last.jsonl" | ForEach-Object { $_ | ConvertFrom-Json })
$initialState = $rows | Where-Object { $_.gamemode } | Select-Object -First 1
if ($initialState.gamemode -ne 'survival') { throw 'The survival test fixture did not initialize.' }
$inventory = $rows | Where-Object { $_.hotbar } | Select-Object -First 1
if ($inventory.carried -or $inventory.counts.'minecraft:oak_button' -ne 1 -or
    $inventory.counts.'minecraft:oak_planks' -ne 15) {
    throw 'Unexpected inventory after crafting and placing the result.'
}
$messages = $rows | Where-Object { $_.styled } | Select-Object -First 1
if (@($messages.chat | Where-Object { $_ -match 'GUI Tween beta verification' }).Count -ne 1) {
    throw 'Expected exactly one submitted message.'
}
if ($rows[-2].screen -ne 'playing') { throw 'The client did not return to gameplay.' }
foreach ($number in 1..19) {
    $prefix = '{0:D2}-' -f $number
    if (!(Get-ChildItem -LiteralPath $visual -File -Filter "$prefix*.png")) {
        throw "Missing frame $number."
    }
}
"Beta smoke passed. Captures at $visual"
