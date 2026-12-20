# Vodka RX 590 Custom Build V4 (Polaris Breakthrough / Legacy 0.8.10)

Custom Win64 build of **Vodka Legacy 0.8.10 (`3d62898`, Vodka 0.8.1 + `vodka-dev`)** deeply engineered for **AMD Radeon RX 590 8 GB (Polaris / GCN4 Wave64-only, no RT, no Mesh Shaders, no FP16)** + **Ryzen 5 2600 (6C/12T)** + **16 GB RAM** + **Hybrid NVMe/HDD**.

## What is new in V4 (0% VSH2 Shader Cache Rebuild — `larp-shader` untouched vs V1/V3)

### 1. Rebased onto Vodka Legacy `0.8.10` (`3d62898`)
- Single wide mesh dispatch (`LARP_MESH_WIDE=2`, 8 × 32 MiB slots), stable tinted ambient fill (`LARP_AMBIENT_TINTED_FILL=1`), Wave64 underwater tile guard (`a929109552ce1e84`), and upstream Win32 `PresentEvent` waiting.

### 2. True `FastMeshPipeline` (Mesh-as-Vertex-Shader) Breakthrough for Polaris
- **Unblocked `FastMeshPipeline` without requiring Windows SDK (`pipeline/host.rs`):** replaces 5 per-PSO `Validator::load(...).ok()?` calls with a lock-free per-thread cached `validate_mesh_dxil()` that validates via `dxil.dll` when present (`LARP_DXIL`) and gracefully relies on retail `container::hash` signing + D3D12 `compiler_guard` when absent (opt-in strict mode via `LARP_MESH_FAST_REQUIRE_VALIDATOR=1`). Previously `FastMeshPipeline` had **0 activations** without `dxil.dll`.
- **No-GS Polaris Fast-Path (`VODKA_RX_MESH_FAST_NO_GS=1`):** omits `mesh_position_guard_gs` Geometry Shader on `FastMeshPipeline` so vertices stream straight `VS -> Rasterizer` without hitting Polaris's slow off-chip GS ring buffer — while keeping `LARP_MESH_EMU_GUARD_POS` untouched (**zero `VSH2` cache invalidation**).
- **Indirect Split + 6 MiB Compact Pool + Scoped UAV Barriers (`draw.rs`, `mesh_emu.rs`):**
  - `VODKA_RX_MESH_FAST_INDIRECT_SPLIT=1` unblocks `execute_indirect_mesh_fast` under `0.8.10`'s 4-chunk indirect split (`PREP_FAST` `first_group` + `fast_indirect_chunks`).
  - Upgrades `compact_size` to **6 MiB/slot** in 8-slot wide FastMesh mode (48 MiB total, budget-checked) so `fast_group_cap` hits the full `4,096` groups in a single indirect dispatch for `max_primitives <= 128`.
  - Replaces unconditional global `uav_barrier_all` in `execute_indirect_mesh_fast` with scoped `fast_args_barrier(l, args_res, counter_res)` when `LARP_MESH_SCOPED_BARRIERS=1`.

### 3. MVFG `1% Low` Pacing Fix (`dlssfg.rs`)
- Under `LARP_FG_RELAXED_CADENCE=1`, `Show::due_with` and `Presenting::kept` now anchor deadlines to post-`Present` **`returned`** instead of pre-DXGI-block `entered`, eliminating the `4.4 ms <-> 146 ms` clumping (`1% low = 7 FPS`) when GPU-bound DXGI `Present` stalls.

### 4. Clean `191ecaed` Legacy Shadow Replacement Skip (`shader_replace.rs`)
- Implements `LARP_NVIDIA_SHADOW_REPLACE=0` and `VODKA_RX_SKIP_REPLACE=<hex,...>` directly in `Replacements::active()` and `needs_sidecar()`, letting Polaris use the 71-VGPR `CS_ShadowRenderTiledCascades` translation (6.6x faster than the 165-VGPR replacement) cleanly without manual file moves.

## Carried Forward from V3 (100% Preserved)
- **14 Polaris Wave64 Low-VGPR Shaders** (28 HLSL variants + 16 PBR headers): 5 deferred PBR/cloth/glint PS (`201 -> 100 VGPRs`), 2 local-light shadow mask CS (`256 -> 128` / `203 -> 119 VGPRs`), 7 post-process/exposure/scattering/probe-activate shaders (`39f0e9aeb156a61c` -88% instructions).
- **Fog Local-Lights & By-Name Pipeline Skip (`LARP_FOG_LOCAL_LIGHTS=0`, `VODKA_RX_SKIP_NAMES`).**
- **`SpecRaisePass` (`LARP_AMBIENT_SPEC_PROBE_CAP=1.0`)** eliminating Silver Surfer / white specular snow.
- **Warm-Manifest Protection (`pipeline/manifest.rs`)** for V2/V3/V4 runtime-only switches.
- **DirectStorage NVMe Cache (`dstorage`):** 20 GiB NVMe cache, 4 KiB min block, plain cache, 384 MiB RAM inflate cache, 12 GiB free-space floor.
- **Fat LTO Win64 Release Build (`CARGO_PROFILE_RELEASE_LTO=fat`, `codegen-units=1`).**
