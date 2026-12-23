<#
.SYNOPSIS
    Moves the 7 highest-IOPS top-level .rpf files (9.59 GB total, ~18,200 random HDD seeks!)
    from D:\Games\GTA.6.Recomp-InsaneRamZes\Game to C:\GTA6_NVMe\rpf and creates NTFS file symlinks.
    Requires Administrator privileges (Windows restricts file symlinks to Admin).
    Preserves exact LastWriteTime timestamps so C:\port\cache\dstorage stays 100% valid.
#>
$ErrorActionPreference = 'Stop'

# Self-elevate check
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
$pr = New-Object Security.Principal.WindowsPrincipal($id)
if (-not $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "[*] Requesting Administrator privileges for NTFS file symlinks..." -ForegroundColor Yellow
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    exit 0
}

# Abort if game is running
if (Get-Process | Where-Object { $_.Name -match 'vodka|gta|scarlett|larp' }) {
    Write-Host "[ERROR] Close Vodka / GTA 6 before moving game files!" -ForegroundColor Red
    pause
    exit 1
}

$gameDir  = 'D:\Games\GTA.6.Recomp-InsaneRamZes\Game'
$nvmeRpf  = 'C:\GTA6_NVMe\rpf'
New-Item -ItemType Directory -Force -Path $nvmeRpf | Out-Null

# Ranked by empirical dstorage index.bin read density (18,200 seeks in just 9.59 GB!)
$files = @(
    'script.rpf',
    'common.rpf',
    'textures.rpf',
    'shaders.rpf',
    'data.rpf',
    'anim.rpf',
    'packs.rpf'
)

# Safety check: require at least 22 GB free on C: AFTER moving 9.6 GB (~32 GB free now)
$freeGb = (Get-PSDrive C).Free / 1GB
if ($freeGb -lt 25) {
    Write-Host ("[ERROR] Only {0:N2} GB free on C:. Need at least 25 GB free before moving 9.59 GB of RPFs." -f $freeGb) -ForegroundColor Red
    pause
    exit 1
}

foreach ($f in $files) {
    $src = Join-Path $gameDir $f
    $dst = Join-Path $nvmeRpf $f
    if (-not (Test-Path -LiteralPath $src)) {
        Write-Host "[SKIP] Missing $f" -ForegroundColor Gray
        continue
    }
    $item = Get-Item -LiteralPath $src -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        Write-Host "[SKIP] $f is already symlinked -> $($item.Target)" -ForegroundColor Green
        continue
    }

    $sizeBytes = $item.Length
    Write-Host ("[COPY] {0} ({1:N2} GB) -> {2}" -f $f, ($sizeBytes/1GB), $dst) -ForegroundColor Cyan
    robocopy $gameDir $nvmeRpf $f /COPY:DAT /R:2 /W:1 /NP /NJH /NJS | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Robocopy failed for $f (code $LASTEXITCODE)" }

    $dstItem = Get-Item -LiteralPath $dst -Force
    if ($dstItem.Length -ne $sizeBytes) {
        throw "Size mismatch for $f! src=$sizeBytes dst=$($dstItem.Length)"
    }

    $backup = "$src._hdd_backup"
    Rename-Item -LiteralPath $src -NewName "$f._hdd_backup"
    try {
        New-Item -ItemType SymbolicLink -Path $src -Target $dst | Out-Null
        $linkCheck = Get-Item -LiteralPath $src -Force
        if (-not ($linkCheck.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Symlink check failed for $f"
        }
    } catch {
        if (Test-Path -LiteralPath $src) { Remove-Item -LiteralPath $src -Force -ErrorAction SilentlyContinue }
        Rename-Item -LiteralPath $backup -NewName $f
        throw
    }

    Remove-Item -LiteralPath $backup -Force
    Write-Host ("[OK]   {0} moved to NVMe and symlinked!" -f $f) -ForegroundColor Green
}

Write-Host ""
Write-Host "=== DONE! Current free space ===" -ForegroundColor Green
Get-PSDrive C, D | Select-Object Name, @{N='FreeGB';E={[math]::Round($_.Free/1GB,2)}} | Format-Table -AutoSize
pause
