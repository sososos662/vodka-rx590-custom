# Vodka RX 590 Custom V2 (Polaris Wave64 + Visual Fix + HDD NVMe Mod)

Custom patch & Win64 Fat-LTO CI builder on top of `cgz12345/vodka-legacy` (`vodka-dev` `aaa0446`, Vodka 0.8.1 base) with **0% VSH2 shader cache invalidation** vs V1.

## Included Deep Modifications (V2)
1. **Window/Indoor White-Character & Specular GI Fix (`SpecRaisePass`)**: Ported from LowSpec v1.3.0 (`LARP_AMBIENT_SPEC_PROBE_CAP=1.0`, default ON when RT is off). Bounds raw 20-60+ HDR sky radiance leaks in `outSpec2P` / `outSpecP` / `outSpecAlways` on non-RT GPUs (eliminates Silver Surfer characters, silver beds, and window-frame speckles).
2. **7 Wave64-Adapted Optimized GPU Shader Replacements (14 DXIL variants)**:
   - `PS_CompositeNMB` (`6318f669e4f17d65`) — 2x faster post-process composite
   - `CS_ComputeLuminanceBilateralGrid` (`fd46520032208bed`) — 0 LDS atomics
   - `CS_Gather_Classified_2 / _18 / _3 / _19` (`8bbcbda6008eaa37`, `776d835da5ffa646`, `915ed81ea580a276`, `87df99711607dd60`) — `groupshared march_k[]` volumetric fog/clouds (Wave64-compatible `[numthreads(32,1,1)]`)
   - `CS_ScreenProbes_ActivateRays` standalone `no-ray` (`39f0e9aeb156a61c`) — -88% GPU instructions (`11,930 -> 1,429`), Wave64-compatible
3. **Relaxed Low-FPS Frame Generation Cadence (`LARP_FG_RELAXED_CADENCE=1`) + Win32 Event FG Wait (`PR #169 Part 2`)**: Fixes 50% generated-frame ping-pong drops (`1.5x -> 2.0x`) on GPU-bound cards (<30 real FPS) and eliminates 200 us sleep-poll stalls.
4. **HDD DirectStorage NVMe Accelerators**: `LARP_DSTORAGE_ZLIB_MIN_KB=4` and `LARP_DSTORAGE_STORE_PLAIN=1` (Format-1 compatible NVMe caching of small zlib & uncompressed reads under `LARP_DSTORAGE_ZLIB_CAP_MB`).
5. **Polaris Wave64 Shader Fast-Path (`LARP_LEGACY_MUL_ADD_ZERO=1`) + Custom GI Grids (`32`/`48`/`64` probes, `4`/`6`/`8`/`12` AO taps) + Fat LTO (`lto=fat`, `codegen-units=1`)**.
