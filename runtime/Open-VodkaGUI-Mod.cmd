@echo off
title VODKA RX 590 V7.1-GOLD (v0.8.11 4-Arena + V3 Turbo + Smooth 2x MVFG) - GUI Launcher
echo ====================================================================
echo   VODKA RX 590 V7.1-GOLD (v0.8.11 4-Arena + V3 Turbo + 2x Water Fix)
echo ====================================================================
echo   Resolution    : 1280x720 to 1920x1080 (DittoSR 0.7.1 Quality, Full Textures)
echo   Polaris Safe  : WholeGeom (LARP_SPARSE_BUFFERS=0), coherent-views=ON
echo   Mesh Emu      : 4x144MB Arenas, Ring=32 (644MB pool, low arena_ovf), Adaptive=1
echo   GPU Cuts      : 14 Wave64 Shaders, FogLights=0, Shadows=far
echo   Visual Safety : 64-probe/12-tap AO (Shade=0.55,0.35), SpecProbeCap=1.0, TintedFill=1
echo   Frame Pacing  : V7.1 RelaxedFG=1 (smooth 2x MVFG, caught_up stall rejected), CatchUp=1
echo   DStorage NVMe : Cap=20GB, Min=4KB, PlainCache=ON, RAM=384MB
echo ====================================================================
echo.

set "LARP_ALLOW_NO_RT=1"
set "LARP_ASYNC_COMPUTE=0"
set "LARP_COHERENT_VIEWS="
set "LARP_DXIL="
set "LARP_MESH_PRUNE_OUTPUTS="
set "LARP_MESH_INDIRECT_SPLIT="
set "LARP_MESH_WIDE="
set "LARP_MESH_HALF_CHUNKS="
set "LARP_SWAP_BUFFERS="
set "LARP_UNDERWATER_GUARD="
set "VODKA_RX_MESH_FAST_NO_GS="
set "VODKA_RX_MESH_FAST_INDIRECT_SPLIT="

rem --- V7-Gold (v0.8.11) 4-Arena Mesh Emulation + Polaris Whole Committed Buffers ---
set "LARP_RESOLUTION=1920x1080"
set "LARP_UPSCALER=dittosr"
set "LARP_UPSCALER_SCALE=quality"
set "LARP_TEXTURE_DETAIL="
set "LARP_MESH_FAST="
set "LARP_MESH_ARENA_MB=144"
set "LARP_MESH_EMU_RING=32"
set "LARP_MESH_FAST_WIDE=0"
set "LARP_MESH_ADAPTIVE=1"
set "LARP_MESH_SCOPED_BARRIERS=1"
set "LARP_MESH_ROOT_DELTA=1"
set "LARP_MESH_EMU_BATCH_LIMIT=64"
set "LARP_SPARSE_BUFFERS=0"

rem --- Custom Deep HDD DirectStorage NVMe Accelerators ---
set "LARP_DSTORAGE_ZLIB_CAP_MB=20480"
set "LARP_DSTORAGE_ZLIB_MIN_KB=4"
set "LARP_DSTORAGE_STORE_PLAIN=1"
set "LARP_KEEP_MIN_FREE_MB=12288"
set "LARP_INFLATE_CACHE_MB=384"
set "LARP_DISABLE_ECOQOS=1"

rem --- Clean Visual Fixes (zero Silver Surfer, zero snow, zero RCAS grain) ---
set "LARP_SHARPENING=off"
set "LARP_SHARPEN_RCAS_TILE=0"
set "LARP_AMBIENT_SPEC_PROBE_CAP=1.0"
set "LARP_AMBIENT_CHROMA_SCRUB=1"
set "LARP_AMBIENT_STABLE=1"
set "LARP_AMBIENT_TINTED_FILL=1"
set "LARP_AMBIENT_AIR_ROOM=1"
set "LARP_AMBIENT_SHADE=0.55,0.35"

rem --- Safe Opaque SSR Skips ONLY (keeps 100%% of character heads/meshes) ---
set "LARP_SKIP_PIPELINES=7168dd781ca7efb9,4be59685cba35bdf"

rem --- Verified V3 Polaris Wave64 + NoMesh + No-RT Optimizations ---
set "LARP_FOG_LOCAL_LIGHTS=0"
set "LARP_FRAME_CATCH_UP=1"
set "LARP_FLIP_REBASE=1"
set "LARP_FG_RELAXED_CADENCE=1"
set "LARP_POOL_PACK=1"
set "LARP_COPY_SLAB_BUDGET=1"
set "LARP_LEGACY_MUL_ADD_ZERO=1"
set "LARP_GCN_FLOAT=3"
set "LARP_SKIP_SHADOW_MESH=far"
set "LARP_AMBIENT_PROBE_GRID=64"
set "LARP_AMBIENT_AO_TAPS=12"
set "LARP_AMBIENT_FAST_RESOLVE=1"
set "LARP_AMBIENT_COHERENT_GATHER=1"

start "" /D "C:\port" "C:\port\vodka-launcher.exe"
if errorlevel 1 (
    echo [ERROR] Failed to start C:\port\vodka-launcher.exe
    pause
    exit /b 1
)
exit /b 0
