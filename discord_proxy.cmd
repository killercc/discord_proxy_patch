@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0patch_updater.ps1"
"%LOCALAPPDATA%\Discord\Update.exe" --processStart Discord.exe --process-start-args="--proxy-server=socks5://127.0.0.1:10808"
