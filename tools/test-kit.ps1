# Double-click test-kit.cmd, then focus an unpaused singleplayer world with cheats.
# Use the default T chat binding. Preview without input: test-kit.cmd -Preview 1.18.2
param([version]$Preview, [switch]$HasteOnly)

$ErrorActionPreference = 'Stop'

function Get-KitCommands([version]$version) {
    if ($version -lt [version]'1.16') { throw "Unsupported version: $version" }
    '/effect give @s minecraft:haste 1000000 1 true'
    if ($HasteOnly) { return }

    if ($version -lt [version]'1.21.11') {
        '/gamerule doDaylightCycle false'
    } else {
        '/gamerule minecraft:advance_time false'
    }
    '/time set day'

    $enchant = if ($version -lt [version]'1.20.5') {
        '{Enchantments:[{id:"minecraft:efficiency",lvl:5s}]}'
    } else {
        '[minecraft:enchantments={efficiency:5}]'
    }
    "/give @s minecraft:netherite_pickaxe$enchant 1"
    '/give @s minecraft:piston 64'
    '/give @s minecraft:redstone_torch 64'
    '/give @s minecraft:slime_block 64'
}

if ($Preview) {
    Get-KitCommands $Preview
    return
}

if (-not ('KitWindow' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class KitWindow {
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr hwnd, uint msg, int key, int data);
}
'@
}

function Find-Game {
    $front = [KitWindow]::GetForegroundWindow()
    if ($front -eq [IntPtr]::Zero) { return }
    # Singleplayer in English, simplified Chinese and traditional Chinese.
    $title = '^Minecraft\*? (\d+\.\d+(?:\.\d+)?) - (Singleplayer|\u5355\u4eba\u6e38\u620f|\u55ae\u4eba\u904a\u6232)$'
    foreach ($game in (Get-Process java,javaw -ErrorAction SilentlyContinue)) {
        if ($game.MainWindowHandle -eq $front -and $game.MainWindowTitle -match $title) {
            return @{ Window = $front; Version = [version]$Matches[1] }
        }
    }
}

function Send-GameMessage($message, $key, $data) {
    if ([KitWindow]::GetForegroundWindow() -ne $target.Window) { throw 'Lost focus. Stopped.' }
    if (-not [KitWindow]::PostMessage($target.Window, $message, $key, $data)) {
        throw 'Could not send input to Minecraft.'
    }
}

function Press-Key($key, $scan) {
    $data = ($scan -shl 16) -bor 1
    Send-GameMessage 0x100 $key $data
    Start-Sleep -Milliseconds 80
    Send-GameMessage 0x101 $key ($data -bor 0xC0000000)
    Start-Sleep -Milliseconds 250
}

Write-Host 'Switch to Minecraft singleplayer (EN/ZH), resume and close chat / menus. Waiting 45s...'
$deadline = (Get-Date).AddSeconds(45)
do {
    Start-Sleep -Milliseconds 250
    $target = Find-Game
    if ((Get-Date) -gt $deadline) { throw 'No supported singleplayer window detected.' }
} until ($target)

Write-Host "Minecraft $($target.Version): starting in 3s. Keep the game focused and do not type."
Start-Sleep -Seconds 3
foreach ($command in (Get-KitCommands $target.Version)) {
    Press-Key 84 20 # T
    Press-Key 8 14  # Remove a stray 't' if Windows delivered it after chat opened.
    foreach ($letter in $command.ToCharArray()) {
        Send-GameMessage 0x102 ([int]$letter) 1
    }
    Start-Sleep -Milliseconds 200
    Press-Key 13 28 # Enter
    Start-Sleep -Milliseconds 400
}
