param(
    [string]$DiscordPath = "$env:LOCALAPPDATA\Discord"
)

$appDir = Get-ChildItem "$DiscordPath\app-*" -Directory -ErrorAction SilentlyContinue |
    Sort-Object Name -Descending | Select-Object -First 1

if (-not $appDir) {
    Write-Host "[patch] Discord app directory not found." -ForegroundColor Red
    exit 1
}

$node = Join-Path $appDir.FullName "updater.node"
if (-not (Test-Path $node)) {
    Write-Host "[patch] updater.node not found in $($appDir.Name)." -ForegroundColor Red
    exit 1
}

$bytes = [System.IO.File]::ReadAllBytes($node)
$len = $bytes.Length

# Signature: F6 44 24 ?? 01  0F 84 ?? ?? 00 00  80 7F 10 00
#            test [rsp+?],1   jz rel32            cmp [rdi+10h],0
# This is the ProxyEnable==0 check in reqwest's proxy resolver inside updater.node.
# Patching jz -> jmp forces the updater to always read ProxyServer from registry.

for ($i = 0; $i -lt ($len - 15); $i++) {
    if ($bytes[$i]   -eq 0xF6 -and $bytes[$i+1] -eq 0x44 -and $bytes[$i+2] -eq 0x24 -and
        $bytes[$i+4] -eq 0x01 -and $bytes[$i+5] -eq 0x0F -and $bytes[$i+6] -eq 0x84 -and
        $bytes[$i+9] -eq 0x00 -and $bytes[$i+10] -eq 0x00 -and
        $bytes[$i+11] -eq 0x80 -and $bytes[$i+12] -eq 0x7F -and $bytes[$i+13] -eq 0x10 -and $bytes[$i+14] -eq 0x00) {

        $rel32 = [BitConverter]::ToInt32($bytes, $i + 7)
        $bytes[$i+5] = 0xE9                                                    # jz -> jmp
        [Array]::Copy([BitConverter]::GetBytes($rel32 + 1), 0, $bytes, $i + 6, 4)  # adjust offset
        $bytes[$i+10] = 0x90                                                   # nop (fill extra byte)
        [System.IO.File]::WriteAllBytes($node, $bytes)
        Write-Host "[patch] Patched $($appDir.Name)\updater.node successfully." -ForegroundColor Green
        exit 0
    }
}

# Check if already patched (E9 instead of 0F 84)
for ($i = 0; $i -lt ($len - 15); $i++) {
    if ($bytes[$i]   -eq 0xF6 -and $bytes[$i+1] -eq 0x44 -and $bytes[$i+2] -eq 0x24 -and
        $bytes[$i+4] -eq 0x01 -and $bytes[$i+5] -eq 0xE9 -and
        $bytes[$i+10] -eq 0x90 -and
        $bytes[$i+11] -eq 0x80 -and $bytes[$i+12] -eq 0x7F -and $bytes[$i+13] -eq 0x10 -and $bytes[$i+14] -eq 0x00) {
        Write-Host "[patch] $($appDir.Name)\updater.node already patched." -ForegroundColor Yellow
        exit 0
    }
}

Write-Host "[patch] Signature not found in $($appDir.Name)\updater.node. Binary may have changed." -ForegroundColor Red
exit 2
