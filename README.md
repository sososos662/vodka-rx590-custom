# Vodka RX 590 Custom Build V5 (Polaris FastMesh Breakthrough + Crystal 720p / Legacy 0.8.10)

Custom Win64 build of **Vodka Legacy 0.8.10 (`3d62898`, Vodka 0.8.1 + `vodka-dev`)** deeply engineered for **AMD Radeon RX 590 8 GB (Polaris / GCN4 Wave64-only, no RT, no Mesh Shaders, no FP16)** + **Ryzen 5 2600 (6C/12T)** + **16 GB RAM** + **Hybrid NVMe/HDD**.

## What is new in V5 (0% VSH2 Shader Cache Rebuild — `larp-shader` untouched vs V1–V4)

### 1. Root-Cause Fix That Finally Unlocks `FastMeshPipeline` + `mesh_output_pruned` (`shader_cache.rs` + `pipeline/host.rs`)
- **The 59 ms Bottleneck Found via `LARP_CARD_TIMES=1`:** Emulated mesh shaders (`compute 31.8 ms + raster 24.4 ms + prepare 2.9 ms = 59.1 ms`, **59.4% of RX 590 GPU frame time**) had **0** `FastMeshPipeline` and **0** `mesh_output_pruned` activations in stock `vodka-legacy 0.8.9/0.8.10`!
- **Root Cause:** `pipeline/host.rs` enforces `LeanStages::All` (`emit::with_promote_cbvs_disabled`) on all emulated mesh pipelines, so `ms_translated.host` always has `promoted_* == []`. Meanwhile, `shader_cache.rs`'s 5 emulated-mesh helpers (`mesh_vertex_shader`, `mesh_indices_shader`, `mesh_output_pruned_shader`, `mesh_depth_packed_shader`, `mesh_fused_index_shader`) translated **with promotions enabled**, causing `mesh_fast_interface_matches` to reject **100% of all mesh pipelines** before `validate_mesh_dxil` was ever reached!
- **V5 Fix:** Wraps all 5 mesh emulation helpers in `emit::with_promote_cbvs_disabled(...)` with `-unpromoted.dxil` scoped cache IDs (zero collision, zero `VSH2` cache rebuild), plus milestone telemetry counters in `pipeline/host.rs`. Combined with V4's `VODKA_RX_MESH_FAST_NO_GS=1` (no slow Polaris off-chip Geometry Shader), `VODKA_RX_MESH_FAST_INDIRECT_SPLIT=1`, and `LARP_MESH_PRUNE_OUTPUTS=1`, this targets the 59 ms mesh bottleneck directly.

### 2. True Native `1280x720` Intel XeSS 2.0.2 Native AA & DittoSR on Series S (`dlss.rs`)
- Expands `native_allowed` on Series S (`720p..1440p`) to include `XESS` and `DITTO` alongside `DLSS | FSR`. Unlocks true `1280x720 -> 1280x720` Intel XeSS 2.0.2 Native AA (`preset 106`) with sharpening OFF to eliminate FSR 3.1.6 checkerboard foliage/shadow dithering grain and mush.

### 3. Restored Smooth MVFG Pacing & 16-Slot Wide FastMesh Pool (`dlssfg.rs`, `mesh_emu.rs`)
- Keeps V3's proven `LARP_FG_RELAXED_CADENCE=1` (`220 ms` discontinuity window + `2x` paired tolerance) while reverting V4's `returned`-time `Show::due` anchor (eliminating the `dlssfg_ms = 129 ms` / `gpu_wait_ms = 65 ms` title-thread stall).
- Enables `6 MiB` FastMesh compact index slots for `ring <= 16` (`LARP_MESH_WIDE=1` -> `16 x 16 MiB` + `6 MiB` compact = 2x larger mesh batches than `0.8.10`'s 8-slot default AND full `4,096` FastMesh groups in 1 dispatch).

## Carried Forward from V3 / V4 (100% Preserved)
- **14 Polaris Wave64 Low-VGPR Shaders** (28 HLSL variants + 16 PBR headers) + `0.8.10` underwater Wave64 guard (`a929109552ce1e84`).
- **Fog Local-Lights & By-Name Pipeline Skip (`LARP_FOG_LOCAL_LIGHTS=0`, `VODKA_RX_SKIP_NAMES`).**
- **`SpecRaisePass` (`LARP_AMBIENT_SPEC_PROBE_CAP=1.0`)** eliminating Silver Surfer / white specular snow.
- **Per-thread lock-free `dxil.dll` validator + No-GS FastMesh (`VODKA_RX_MESH_FAST_NO_GS=1`) + Scoped UAV Barriers.**
- **DirectStorage NVMe Cache (`dstorage`):** 20 GiB NVMe cache, 4 KiB min block, plain cache, 384 MiB RAM inflate cache, 12 GiB free-space floor.
- **Fat LTO Win64 Release Build (`CARGO_PROFILE_RELEASE_LTO=fat`, `codegen-units=1`).**
