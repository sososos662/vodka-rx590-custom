<#
.SYNOPSIS
    Safely restores ALL moved ttdb folders and .rpf files from C:\GTA6_NVMe back to
    D:\Games\GTA.6.Recomp-InsaneRamZes\Game, removing all junctions and symlinks.
#>
$ErrorActionPreference = 'Stop'

if (Get-Process | Where-Object { $_.Name -match 'vodka|gta|scarlett|larp' }) {
    Write-Host "[ERROR] Close Vodka / GTA 6 first!" -ForegroundColor Red
    pause
    exit 1
}

$gameDir  = 'D:\Games\GTA.6.Recomp-InsaneRamZes\Game'
$gameTtdb = Join-Path $gameDir 'data\ttdb'
$nvmeTtdb = 'C:\GTA6_NVMe\ttdb'
$nvmeRpf  = 'C:\GTA6_NVMe\rpf'

# 1. Restore ttdb junctions
if (Test-Path $nvmeTtdb) {
    foreach ($dir in Get-ChildItem $nvmeTtdb -Directory) {
        $linkPath = Join-Path $gameTtdb $dir.Name
        if (Test-Path -LiteralPath $linkPath) {
            $it = Get-Item -LiteralPath $linkPath -Force
            if ($it.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                Write-Host "[RESTORE DIR] $($dir.Name) -> HDD" -ForegroundColor Cyan
                # Remove junction cleanly via cmd rmdir (never deletes target contents)
                cmd /c rmdir "$linkPath"
                robocopy $dir.FullName $linkPath /E /COPY:DAT /DCOPY:DAT /R:2 /W:1 /NP /NFL /NDL /NJH /NJS | Out-Null
                if ($LASTEXITCODE -ge 8) { throw "Robocopy restore failed for $($dir.Name)" }
                Remove-Item -LiteralPath $dir.FullName -Recurse -Force
                Write-Host "[OK] Restored $($dir.Name)" -ForegroundColor Green
            }
        }
    }
}

# 2. Restore RPF symlinks
if (Test-Path $nvmeRpf) {
    foreach ($file in Get-ChildItem $nvmeRpf -File) {
        $linkPath = Join-Path $gameDir $file.Name
        if (Test-Path -LiteralPath $linkPath) {
            $it = Get-Item -LiteralPath $linkPath -Force
            if ($it.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                Write-Host "[RESTORE FILE] $($file.Name) -> HDD" -ForegroundColor Cyan
                Remove-Item -LiteralPath $linkPath -Force
                robocopy $nvmeRpf $gameDir $file.Name /COPY:DAT /R:2 /W:1 /NP /NJH /NJS | Out-Null
                if ($LASTEXITCODE -ge 8) { throw "Robocopy restore failed for $($file.Name)" }
                Remove-Item -LiteralPath $file.FullName -Force
                Write-Host "[OK] Restored $($file.Name)" -ForegroundColor Green
            }
        }
    }
}

Write-Host "=== RESTORE COMPLETE ===" -ForegroundColor Green
Get-PSDrive C, D | Select-Object Name, @{N='FreeGB';E={[math]::Round($_.Free/1GB,2)}} | Format-Table -AutoSize
pause
