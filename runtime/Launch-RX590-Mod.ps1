<#
.SYNOPSIS
    Direct lightweight launcher for CUSTOM Vodka RX 590 V7-Gold (Vodka Legacy v0.8.11 4-Arena Mesh Pool + Verified V3-Gold Polaris Turbo + Water #266 Fix).
    Combines v0.8.11's 4-arena unified output+indirect mesh pool (2 D3D12 barriers/batch, 64-slot batching, GPU adaptive wide anti-flicker coverage)
    with V3-Gold's verified Polaris stack (fast=true Indexed-VS, LARP_SPARSE_BUFFERS=0 Whole Committed Buffers, coherent-views ON / GLC=1,
    14 Wave64 Low-VGPR shaders, FogLocalLights=0, SpecRaisePass + Tinted Fill, Relaxed FG cadence, 20 GB NVMe DirectStorage Cache)
    and fixes both v0.8.11 AMD 8 GB issues: LARP_MESH_ARENA_MB=112 + LARP_MESH_FAST_WIDE=0 (prevents #227 64 MiB arena overflow)
    and 926c46bab3b86bd6.compute.interface (prevents #266 dark close-range water).
.PARAMETER Mode
    Turbo    (default) : Verified V3 Polaris Turbo at Native 720p (FSR Native AA, sharpening OFF) + MVFG 2x + Whole Committed Buffers.
    UltraFPS           : 720p FSR Ultra Quality (986x554 -> 1280x720) + Cascade 0 only shadows for max native FPS.
    Safe               : Stock shader float math + visual fixes + Whole Committed Buffers + NVMe cache + Cascade 0+1 shadows.
.PARAMETER Upscaler
    fsr     (default, AMD FSR 3.1.6 Native AA with RCAS sharpening OFF — fast & clean temporal AA),
    xess    (Intel XeSS 2.0.2),
    dittosr (DittoSR lightweight temporal upscaler).
.PARAMETER Scale
    native  (default, 1280x720 -> 1280x720 true Native 720p),
    uq      (986x554 -> 1280x720 Ultra Quality),
    quality (853x480 -> 1280x720 Quality).
.PARAMETER FG
    mvfg (default, lightweight motion-vector 2x FG), fsr (AMD FSR 3.1.6 FG), or off.
.PARAMETER ShadowCascades
    2 (default in Turbo/Safe: keeps Cascade 0+1 shadows — exact V3 setting),
    1 (keeps near Cascade 0 only), or 0 (skip all shadow mesh draws).
.PARAMETER UseSparse
    Opt-in switch to revert back to tier-2 reserved sparse buffers instead of Whole Committed Buffers (LARP_SPARSE_BUFFERS=0).
.PARAMETER UseGS
    Opt-in switch to force legacy Geometry Shader mesh emulation (LARP_MESH_FAST=0) instead of V3 Indexed-VS (fast=true).
.PARAMETER ProfileGPU
    Enable LARP_CARD_TIMES=1 to record exact per-pass GPU milliseconds (adds ~15-20 ms profiling overhead!).
#>
param(
    [ValidateSet('Turbo', 'UltraFPS', 'Safe')]
    [string]$Mode = 'Turbo',
    [string]$Resolution = '1920x1080',
    [ValidateSet('dittosr', 'fsr', 'xess')]
    [string]$Upscaler = 'dittosr',
    [ValidateSet('native', 'uq', 'quality')]
    [string]$Scale = 'quality',
    [ValidateSet('mvfg', 'fsr', 'off')]
    [string]$FG = 'mvfg',
    [ValidateSet(-1, 0, 1, 2)]
    [int]$ShadowCascades = -1,
    [ValidateRange(32, 256)]
    [int]$ArenaMB = 144,
    [ValidateSet(16, 32, 64)]
    [int]$Ring = 32,
    [switch]$NoFG,
    [switch]$StrictFG,
    [switch]$SafeFloat,
    [switch]$ProfileGPU,
    [switch]$UseSparse,
    [switch]$UseGS,
    [switch]$KeepFogLights,
    [switch]$NoAdaptiveMesh
)

$ErrorActionPreference = 'Stop'
$portDir  = 'C:\port'
$vodkaExe = Join-Path $portDir 'vodka.exe'
$gameDir  = 'D:\Games\GTA.6.Recomp-InsaneRamZes\Game'
$gameExe  = Join-Path $gameDir 'game_scarlett_master.exe'
$logsDir  = Join-Path $portDir 'logs'
New-Item -ItemType Directory -Force -Path $logsDir | Out-Null

if ($NoFG) { $FG = 'off' }
if ($ShadowCascades -lt 0) {
    $ShadowCascades = switch ($Mode) {
        'UltraFPS' { 1 }
        default    { 2 }
    }
}

# Core Vodka paths
$env:LARP_HOME           = $portDir
$env:LARP_GAME_DIR       = $gameDir
$env:LARP_DATA_DIR       = Join-Path $portDir 'data'
$env:LARP_CACHE_DIR      = Join-Path $portDir 'cache'
$env:LARP_SHADER_REPLACE = Join-Path $portDir 'shader-replace'
$env:LARP_FSR_PATH       = Join-Path $portDir 'fsr'
$env:LARP_XESS_PATH      = Join-Path $portDir 'xess'
$env:LARP_DITTOSR_PATH   = Join-Path $portDir 'dittosr'
$env:LARP_ALLOW_NO_RT    = '1'
$env:LARP_ASYNC_COMPUTE  = '0'
$env:LARP_PERF_OVERLAY   = '1'
$env:LARP_VSYNC          = '0'
$env:LARP_NO_TEARING     = '0'
$env:LARP_DSP_REVERB     = '1'
$env:LARP_DISABLE_ECOQOS = '1'

# Clean out ALL experimental V4-V6 / 0.8.10 overrides so nothing leaks from parent env
foreach ($k in @(
    'LARP_COHERENT_VIEWS', 'LARP_DXIL', 'LARP_MESH_PRUNE_OUTPUTS',
    'LARP_MESH_INDIRECT_SPLIT', 'LARP_MESH_WIDE',
    'LARP_MESH_HALF_CHUNKS', 'LARP_SWAP_BUFFERS', 'LARP_UNDERWATER_GUARD',
    'VODKA_RX_MESH_FAST_NO_GS', 'VODKA_RX_MESH_FAST_INDIRECT_SPLIT'
)) {
    Remove-Item "Env:$k" -ErrorAction SilentlyContinue
}

# V7-Gold (v0.8.11) 4-Arena Mesh Emulation tuned for RX 590 8 GB + 1080p output + Full Textures:
# - auto fast=true Indexed-VS (NOT GS!)
# - 4 x 144 MiB arenas + Ring=32 (644 MiB total; slashes driving arena_ovf while keeping VRAM ~6.5/7.0 GB with ~750 MB headroom)
# - LARP_MESH_FAST_WIDE=0 keeps compact buffers at 2 MiB
# - GPU HWM adaptive wide anti-flicker coverage ON by default
if ($UseGS) {
    $env:LARP_MESH_FAST = '0'
} else {
    Remove-Item Env:LARP_MESH_FAST -ErrorAction SilentlyContinue
}
$env:LARP_MESH_ARENA_MB        = "$ArenaMB"
$env:LARP_MESH_EMU_RING        = "$Ring"
$env:LARP_MESH_FAST_WIDE       = '0'
$env:LARP_MESH_ADAPTIVE        = if ($NoAdaptiveMesh) { '0' } else { '1' }
$env:LARP_MESH_SCOPED_BARRIERS = '1'
$env:LARP_MESH_ROOT_DELTA      = '1'
$env:LARP_MESH_EMU_BATCH_LIMIT = '64'
Remove-Item Env:LARP_TEXTURE_DETAIL -ErrorAction SilentlyContinue

# AMD Polaris GCN4 fix (PR #238): Whole Committed Geometry Buffers (tier=0) by default!
# Prevents D3D12 Tier-2 reserved sparse tile unmapping/zero-reads (missing T-shirt/head/porch & black road chunks).
if ($UseSparse) {
    Remove-Item Env:LARP_SPARSE_BUFFERS -ErrorAction SilentlyContinue
} else {
    $env:LARP_SPARSE_BUFFERS = '0'
}

# Default: 1920x1080 output with FSR Quality (= true 1280x720 internal render -> crisp 1080p output & UI, sharpening OFF)
$env:LARP_RESOLUTION = $Resolution
$env:LARP_UPSCALER   = $Upscaler
if ($Mode -eq 'UltraFPS' -and $Scale -eq 'native') {
    $env:LARP_UPSCALER_SCALE = 'ultra quality'
} else {
    switch ($Scale) {
        'native'  { $env:LARP_UPSCALER_SCALE = 'native' }
        'uq'      { $env:LARP_UPSCALER_SCALE = 'ultra quality' }
        'quality' { $env:LARP_UPSCALER_SCALE = 'quality' }
    }
}
$env:LARP_SHARPENING        = 'off'
$env:LARP_SHARPEN_RCAS_TILE = '0'

# Frame Generation selection (MVFG avoids the 10-15 ms AMD Optical Flow GPU tax on RX 590)
if ($FG -eq 'off') {
    $env:LARP_FRAME_GENERATION = 'off'
    Remove-Item Env:LARP_FRAME_GENERATOR -ErrorAction SilentlyContinue
} else {
    $env:LARP_FRAME_GENERATION = '2x'
    $env:LARP_FRAME_GENERATOR  = $FG
}

if ($ProfileGPU) {
    $env:LARP_CARD_TIMES = '1'
} else {
    Remove-Item Env:LARP_CARD_TIMES -ErrorAction SilentlyContinue
}

# --- Custom Deep HDD DirectStorage NVMe Accelerators (verified in V3) ---
$env:LARP_DSTORAGE_ZLIB_CAP_MB = '20480'
$env:LARP_DSTORAGE_ZLIB_MIN_KB = '4'
$env:LARP_DSTORAGE_STORE_PLAIN = '1'
$env:LARP_KEEP_MIN_FREE_MB     = '12288'
$env:LARP_INFLATE_CACHE_MB     = '384'

# --- Clean Visual Fixes (kills Silver Surfer, indoor white floor snow, sunset brown air, green dots, blotchy SSAO grain) ---
$env:LARP_AMBIENT_SPEC_PROBE_CAP = '1.0'
$env:LARP_AMBIENT_CHROMA_SCRUB   = '1'
$env:LARP_AMBIENT_STABLE         = '1'
$env:LARP_AMBIENT_TINTED_FILL    = '1'
$env:LARP_AMBIENT_AIR_ROOM       = '1'
$env:LARP_AMBIENT_SHADE          = '0.55,0.35'

# --- Targeted Safe Pipeline Skips ONLY (opaque SSR indoor floor snow; zero character/world skips!) ---
$env:LARP_SKIP_PIPELINES = '7168dd781ca7efb9,4be59685cba35bdf'

# --- Heavy Pass Cuts (verified in V3) ---
$env:LARP_FOG_LOCAL_LIGHTS = if ($KeepFogLights) { '1' } else { '0' }

# --- Frame Pacing, 1% Low & VRAM Packing ---
# V7.1-Gold LARP_FG_RELAXED_CADENCE=1: rejects caught_up stalls cleanly (no 133/71ms sawtooth!) while allowing smooth 2.0x MVFG pairs up to 2*interval.
$env:LARP_FRAME_CATCH_UP     = '1'
$env:LARP_FLIP_REBASE        = '1'
$env:LARP_FG_RELAXED_CADENCE = if ($StrictFG) { '0' } else { '1' }
$env:LARP_POOL_PACK          = '1'
$env:LARP_COPY_SLAB_BUDGET   = '1'

# --- Mode-specific RX 590 Polaris Optimizations ---
$shadowPolicy = switch ($ShadowCascades) {
    0 { 'all' }
    1 { 'keep=1' }
    default { 'far' }
}
switch ($Mode) {
    'Safe' {
        $env:LARP_SKIP_SHADOW_MESH = $shadowPolicy
        Remove-Item Env:LARP_LEGACY_MUL_ADD_ZERO, Env:LARP_GCN_FLOAT, Env:LARP_AMBIENT_PROBE_GRID, Env:LARP_AMBIENT_AO_TAPS, Env:LARP_AMBIENT_FAST_RESOLVE, Env:LARP_AMBIENT_COHERENT_GATHER -ErrorAction SilentlyContinue
    }
    'Turbo' {
        if ($SafeFloat) {
            Remove-Item Env:LARP_LEGACY_MUL_ADD_ZERO, Env:LARP_GCN_FLOAT -ErrorAction SilentlyContinue
        } else {
            $env:LARP_LEGACY_MUL_ADD_ZERO = '1'
            $env:LARP_GCN_FLOAT           = '3'
        }
        $env:LARP_SKIP_SHADOW_MESH        = $shadowPolicy
        $env:LARP_AMBIENT_PROBE_GRID      = '64'
        $env:LARP_AMBIENT_AO_TAPS         = '12'
        $env:LARP_AMBIENT_FAST_RESOLVE    = '1'
        $env:LARP_AMBIENT_COHERENT_GATHER = '1'
    }
    'UltraFPS' {
        if ($SafeFloat) {
            Remove-Item Env:LARP_LEGACY_MUL_ADD_ZERO, Env:LARP_GCN_FLOAT -ErrorAction SilentlyContinue
        } else {
            $env:LARP_LEGACY_MUL_ADD_ZERO = '1'
            $env:LARP_GCN_FLOAT           = '3'
        }
        $env:LARP_SKIP_SHADOW_MESH        = $shadowPolicy
        $env:LARP_AMBIENT_PROBE_GRID      = '64'
        $env:LARP_AMBIENT_AO_TAPS         = '12'
        $env:LARP_AMBIENT_FAST_RESOLVE    = '1'
        $env:LARP_AMBIENT_COHERENT_GATHER = '1'
    }
}

$stamp   = Get-Date -Format 'yyyyMMdd-HHmmss'
$profTag = if ($ProfileGPU) { '-gpuprof' } else { '' }
$spTag   = if ($UseSparse)  { '-sparse' } else { '-wholegeom' }
$gsTag   = if ($UseGS)      { '-gs' } else { '' }
$sfTag   = if ($SafeFloat)  { '-safefloat' } else { '' }
$logFile = Join-Path $logsDir "rx590-v71gold-$($Mode.ToLower())-$Upscaler-$Scale-$FG$spTag$gsTag$sfTag$profTag-$stamp.log"

Write-Host "====================================================================" -ForegroundColor Cyan
Write-Host "  VODKA RX 590 V7.1-GOLD (v0.8.11 4-Arena + V3 Turbo + Smooth 2x MVFG + 2x Water Fix) [$Mode | $env:LARP_RESOLUTION $Upscaler $env:LARP_UPSCALER_SCALE | FG=$FG]" -ForegroundColor Cyan
Write-Host "====================================================================" -ForegroundColor Cyan
Write-Host "  Picture      : $env:LARP_RESOLUTION ($Upscaler $env:LARP_UPSCALER_SCALE -> 1280x720 internal, Sharpening=OFF, Full Textures)"
Write-Host "  Mesh Emu     : v0.8.11 4x${ArenaMB}MB Arenas (2 barriers/batch, Ring=$Ring, Adaptive=$env:LARP_MESH_ADAPTIVE, FastWide=0, Indexed-VS)"
Write-Host "  Polaris Safe : WholeGeom=$(-not $UseSparse.IsPresent) (LARP_SPARSE_BUFFERS=0), SafeFloat=$($SafeFloat.IsPresent), coherent-views=ON, 14 Wave64 + 2 Water Interfaces"
Write-Host "  GPU Cuts     : FogLights=$env:LARP_FOG_LOCAL_LIGHTS, Shadows=$shadowPolicy, SafeSkips=2 (SSR snow only)"
Write-Host "  GI / Visuals : 64-probe/12-tap AO (Shade=0.55,0.35), SpecProbeCap=1.0, TintedFill=1, ChromaScrub=1, StableAmbient=1"
Write-Host "  Frame Pacing : RelaxedFG=$env:LARP_FG_RELAXED_CADENCE, CatchUp=1, FlipRebase=1, PoolPack=1, CopySlabBudget=1"
Write-Host "  DStorage NVMe: Cap=20GB, Min=4KB, PlainCache=ON, RAM=384MB, Floor=12GB"
Write-Host "  Log          : $logFile"
Write-Host "  REMINDER     : Do NOT toggle Upscaler/FSR Mode/FG live in F10 (VRAM leak)!" -ForegroundColor Yellow
Write-Host "====================================================================" -ForegroundColor Cyan

$argList = @('run', '--execute', '--console', 'series-s', $gameExe)
$prevEap = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
& $vodkaExe @argList 2>&1 | Tee-Object -FilePath $logFile
$code = $LASTEXITCODE
$ErrorActionPreference = $prevEap

if ($code -ne 0) {
    Write-Host "[!] vodka.exe exited with code $code. Log: $logFile" -ForegroundColor Red
    exit $code
}
