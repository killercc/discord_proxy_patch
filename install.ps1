param(
    [string]$ProxyAddr = "socks5://127.0.0.1:10808"
)

$discordDir = "$env:LOCALAPPDATA\Discord"
if (-not (Test-Path "$discordDir\Update.exe")) {
    Write-Host "Discord not found at $discordDir" -ForegroundColor Red
    exit 1
}

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

Copy-Item "$scriptDir\patch_updater.ps1" "$discordDir\patch_updater.ps1" -Force
Write-Host "Copied patch_updater.ps1 -> $discordDir" -ForegroundColor Green

$cmdContent = @"
@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%LOCALAPPDATA%\Discord\patch_updater.ps1"
"%LOCALAPPDATA%\Discord\Update.exe" --processStart Discord.exe --process-start-args="--proxy-server=$ProxyAddr"
"@
$cmdPath = "$discordDir\discord_proxy.cmd"
[System.IO.File]::WriteAllText($cmdPath, $cmdContent, [System.Text.Encoding]::GetEncoding(936))
Write-Host "Created $cmdPath" -ForegroundColor Green

$shell = New-Object -ComObject WScript.Shell
$desktopPath = $shell.SpecialFolders("Desktop")
$lnk = $shell.CreateShortcut("$desktopPath\Discord.lnk")
$lnk.TargetPath = $cmdPath
$lnk.WorkingDirectory = $discordDir
$lnk.IconLocation = "$discordDir\app.ico,0"
$lnk.WindowStyle = 7
$lnk.Save()
Write-Host "Updated Desktop shortcut -> discord_proxy.cmd" -ForegroundColor Green

& "$scriptDir\patch_updater.ps1"

Write-Host "`nDone! Launch Discord from the desktop shortcut." -ForegroundColor Cyan
