# Discord Proxy Patch

Make Discord work through a local proxy (e.g. v2rayN) **without enabling system proxy**.

## Problem

Discord's native updater (`updater.node`) is a Rust binary using `reqwest`. On Windows it only respects the system proxy (WinINET registry settings), ignoring `--proxy-server` Chromium flags and `HTTP_PROXY`/`HTTPS_PROXY` environment variables. This means Discord gets stuck at "Checking for updates" without system proxy enabled.

## Solution

Binary-patch `updater.node` to skip the `ProxyEnable == 0` check, forcing the updater to always read `ProxyServer` from the registry. Since v2rayN keeps `ProxyServer=127.0.0.1:10808` in the registry even when system proxy is off, the updater will route through the local proxy.

The patch changes a single conditional jump (`jz`) to an unconditional jump (`jmp`) in reqwest's proxy resolver:

```
Before: F6 44 24 ?? 01 0F 84 ...   (test [rsp+?],1 / jz  ...)
After:  F6 44 24 ?? 01 E9 ...  90  (test [rsp+?],1 / jmp ... / nop)
```

Combined with `--proxy-server=socks5://127.0.0.1:10808` for Chromium's network layer, Discord fully works through the proxy.

## Usage

### Quick Install

```powershell
git clone https://github.com/killercc/discord_proxy_patch.git
cd discord_proxy_patch
powershell -ExecutionPolicy Bypass -File install.ps1
```

This will:
1. Copy `patch_updater.ps1` to Discord's install directory
2. Create a launcher script (`discord_proxy.cmd`)
3. Update the desktop shortcut to use the launcher

### Custom Proxy Address

```powershell
powershell -ExecutionPolicy Bypass -File install.ps1 -ProxyAddr "socks5://127.0.0.1:1080"
```

### Manual Usage

```powershell
# Patch only
powershell -ExecutionPolicy Bypass -File patch_updater.ps1

# Launch with proxy
discord_proxy.cmd
```

## How It Works

1. **On every launch**, `discord_proxy.cmd` runs `patch_updater.ps1` which:
   - Finds the latest `app-*` directory
   - Scans `updater.node` for the ProxyEnable check signature
   - If unpatched, applies the `jz -> jmp` patch
   - If already patched, skips
2. Discord starts with `--proxy-server=socks5://127.0.0.1:10808` for Chromium
3. The patched updater reads `ProxyServer` from the registry regardless of `ProxyEnable`

## Requirements

- Windows 10/11
- Discord (desktop app)
- A local proxy running (v2rayN, Clash, etc.) with the proxy port listening
- PowerShell 5.1+

## Notes

- Discord auto-updates replace `updater.node`, but the launcher re-patches it automatically on each startup.
- The patch signature is version-resilient (uses surrounding instruction context), but may break if Discord significantly changes the updater code structure.
- If the signature is not found, Discord still launches normally but the updater won't use the proxy.
- The proxy address in `ProxyServer` registry key is typically set by your proxy client (v2rayN, etc.) and persists even when system proxy is disabled.

## Uninstall

1. Restore the original desktop shortcut (right-click Discord in Start Menu -> Send to Desktop)
2. Delete `discord_proxy.cmd` and `patch_updater.ps1` from `%LOCALAPPDATA%\Discord`
3. Or simply let Discord update - it will replace the patched `updater.node`

## License

MIT
