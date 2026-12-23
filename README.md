# Vodka RX 590 Custom — V7.1-Gold + early-exit candidate

Built on `cgz12345/vodka-legacy` `v0.8.11` (`30f6f9ee9aa59cc81ccf232e6c65d6b2c34ae79e`) + verified V3-Gold Polaris optimizations (14 Wave64 Low-VGPR shaders, `LARP_FOG_LOCAL_LIGHTS=0`, `LARP_SKIP_SHADOW_MESH=far`, `LARP_AMBIENT_SPEC_PROBE_CAP=1.0`, `LARP_FG_RELAXED_CADENCE=1`, NVMe DirectStorage plain/zlib cache, `LARP_LEGACY_MUL_ADD_ZERO=1`, Fat LTO) + near-field water interface fixes (`926c46bab3b86bd6`, `6871d6e4b3ac9a10`) + V7.1-Gold smooth 2x MVFG cadence.

## Early-exit candidate (2026-12-22)

`crates/larp-gpu/src/dlssfg.rs` in `rx590-hdd-deep-mod.patch` now skips the wasted MVFG generation on `caught_up` frames: after `catch_up` has shown the kept picture and cleared what waited, it records the drop via `aside(&DROPPED)`, resets `failures = 0`, sets `cadence.kept = Some(Instant::now())`, and returns `false` (host fallback, `paired = false` preserved).

Status: locally compiled; `dlssfg` 36/36 unit tests and `cargo check -p larp` passed. Same-route RX 590 gameplay playtest was not completed before this snapshot. The previous V7.1-Gold snapshot without early-exit is commit `897b238` (tag `v7.1-gold`).

## Repository layout

- `rx590-hdd-deep-mod.patch` — full source patch against the assembled Vodka 0.8.1 + Legacy v0.8.11 base (includes V7.1-Gold and the early-exit candidate).
- `extra-shaders/` — 14 Wave64-adapted optimized GPU replacement shaders (28 HLSL variants + 16 PBR headers) and water interface fixes.
- `runtime/Launch-RX590-Mod.ps1`, `runtime/dittosr.ini` — snapshot of the local RX 590 launch setup (1280x720 internal render -> 1920x1080 DittoSR Quality, sharpening off, MVFG 2x, 4x144 MB mesh arenas, NVMe DirectStorage cache).
- `.github/workflows/build-rx590-custom.yml` — Win64 CI build (Fat-LTO `vodka.exe` + matching `vodka-launcher.exe` + compiled `shader-replace` artifact, retention 14 days). It fetches the Vodka 0.8.1 base from the self-hosted upstream mirrors `git.vodka.build` / `git.gtahub.st` and Legacy from `cgz12345/vodka-legacy`.

Not included in this repository: the game files, Vodka Legacy runtime binaries/DLLs, DittoSR/MVFG binaries, shader caches, logs, and local `_backup_*` binaries.
