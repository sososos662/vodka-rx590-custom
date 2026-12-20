# Vodka RX 590 Custom Build V3 (Polaris Wave64 Turbo)

Custom Win64 build of **Vodka Legacy (Vodka 0.8.1 + vodka-dev `aaa0446`)** deeply optimized for **AMD Radeon RX 590 8 GB (Polaris / GCN4 Wave64-only, no RT, no Mesh Shaders, no FP16)** + **Ryzen 5 2600 (6C/12T)** + **16 GB RAM** + **Hybrid NVMe/HDD**.

## What is in V3 (0% VSH2 Shader Cache Rebuild)

### 1. Polaris Wave64 Low-VGPR Shader Superpack (14 Shaders / 28 HLSL Variants + 16 PBR Headers)
Crosses Polaris GCN4's 128-VGPR/SIMD occupancy cliff (doubling Wave64 occupancy from 1 to 2 waves/SIMD on the heaviest passes), all audited for zero `[WaveSize(32)]` and zero FP16:
- **5 Deferred PBR / Cloth / Terrain Glint Pixel Shaders (`LumeGX 1.0.9-beta2` / SonicRaT):**
  - `48e74d16cbfa45e3` (`TL_PS_NoDir_PBR_MATERIAL_STANDARD`): `201 -> 100 VGPRs`
  - `1cd9bc634417a981` (`TL_PS_Dir_PBR_MATERIAL_STANDARD`): `186 -> 100 VGPRs`
  - `21e71a8255a23fba` & `78a7a69c077ecfdc` (`PBR_MATERIAL_SHEEN` cloth): `235/248 -> 119 VGPRs`
  - `60aa3af524b8e3d4` (`PBR_MATERIAL_TERRAIN_GLINTS`): ~0.9 ms saved on 5700 XT (~2 ms on RX 590)
- **2 Local-Light Shadow Mask Compute Shaders (`LumeGX 1.0.8`, Wave64 + 1M/2M heap adapted):**
  - `5cf00dc39042edaf` (checkerboard non-hair): `256 -> 128 VGPRs` (`1.78 -> 1.01 ms` on 5700 XT)
  - `0a5ecfee6b79e13b` (hair, native 64-lane Wave64): `203 -> 119 VGPRs` (`0.40 -> 0.23 ms` on 5700 XT)
- **7 Post-Process, Exposure, Scattering & Probe-Activate Shaders (`LowSpec v1.3.0`, Wave64 adapted):**
  - `6318f669e4f17d65` (`PS_CompositeNMB`), `fd46520032208bed` (`CS_ComputeLuminanceBilateralGrid`)
  - `8bbcbda6008eaa37`, `915ed81ea580a276`, `776d835da5ffa646`, `87df99711607dd60` (`CS_Gather_Classified_2/3/18/19`)
  - `no-ray/39f0e9aeb156a61c` (`CS_ScreenProbes_ActivateRays`, -88% instructions `11,930 -> 1,429`)

### 2. Engine-Level Rust Modifications (`rx590-hdd-deep-mod.patch`)
- **Fog Local-Lights & By-Name Pipeline Skip (`LARP_FOG_LOCAL_LIGHTS=0`, `VODKA_RX_SKIP_NAMES`):** O(1) `OnceLock`-cached skip of `CS_GatherRaymarchedLocalLightsClassified*` (saves ~4.3 ms on 5700 XT / ~7-10 ms on RX 590) without touching culling chain or shader cache.
- **`SpecRaisePass` (`LARP_AMBIENT_SPEC_PROBE_CAP=1.0`):** clamps unclamped HDR sky radiance in screen-probe specular GI UAVs (eliminates glowing white "Silver Surfer" enemies, silver beds, and window-frame sparkles).
- **`LARP_FG_RELAXED_CADENCE=1` + Win32 Event Wait (`dlssfg.rs`):** fixes GPU-bound 50% ping-pong frame drops (`1.5x -> true 2.0x`) and improves 1% lows.
- **Warm-Manifest Protection (`pipeline/manifest.rs`):** registers V2/V3 runtime-only switches in `RUNTIME_ONLY` so toggling runtime knobs never forces a warm-manifest rebuild.
- **DirectStorage NVMe Cache (`dstorage`):** 20 GiB NVMe cache, 4 KiB min block, plain cache, 384 MiB RAM inflate cache, 12 GiB free-space floor.
- **Fat LTO Win64 Release Build (`CARGO_PROFILE_RELEASE_LTO=fat`, `codegen-units=1`).**
