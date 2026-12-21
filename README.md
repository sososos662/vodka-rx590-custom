# Vodka RX 590 Custom Build V6 (Polaris True FastMesh Breakthrough + L1 Direct / Legacy 0.8.10 `46ea0d58`)

Custom Win64 build of **Vodka Legacy 0.8.10 (`46ea0d58`, Vodka 0.8.1 + `vodka-dev`)** deeply engineered for **AMD Radeon RX 590 8 GB (Polaris / GCN4 Wave64-only, no RT, no Mesh Shaders, no FP16)** + **Ryzen 5 2600 (6C/12T)** + **16 GB RAM** + **Hybrid NVMe/HDD**.

## What is new in V6 (One-Time Clean Shader Cache Rebuild)

### 1. Root-Cause Fix for Upstream 0.8.1 Rebase Bug That Blocked 2,998 / 3,000 `FastMeshPipeline` Shaders (`lower.rs` + `pipeline/host.rs`)
- **The Discovery:** V5.1 telemetry proved `candidates=3000 accepted=0 rej_vs=2998` with `mesh vertex mode: a wave operation is not supported`. When `vodka-legacy` rebased onto `Vodka 0.8.1`, the `if let Some(vs) = &self.vs` guard inside `v_readfirstlane_b32` (`lower.rs`) was accidentally dropped, causing every mesh shader reading `Input::MeshGroup` (`v5`) via `v_readfirstlane_b32` to emit `dx.op.waveReadLaneFirst.i32` and fail `vertex_refusal("wave")`.
- **V6 Shader Compiler Fix (`lower.rs`):**
  - Restores the `self.vs` fast-path in `v_readfirstlane_b32` (accepts proven group-uniform VGPRs, `Input::MeshGroup`, non-mask scalars/constants; safely rejects lane-varying reads).
  - Adds `lane_uniform_mesh_vs(...)` seeded with `Input::MeshGroup` (`vs.group`) and propagating across unguarded VALU arithmetic plus read-only `buffer_load_*` and `global_load_*` from group-uniform addresses (strictly excluding `scratch_*`, LDS, TFE, stores, and atomics).
  - Eliminates spurious `waveReadLaneFirst.i32` in `code_smem` (`s_load_dword`) when `self.vs.is_some()` and the dynamic offset is proven group-uniform.
- **V6 D3D12 Subset Interface Check (`pipeline/host.rs`):**
  - Adds `mesh_fast_interface_compatible(superset, sub)` so DCE-specialized FastMesh VS and indices-only CS stages aren't rejected when they drop unused root/user-data/slot bindings from `ms_translated.host` (enforcing exact static-sampler prefix, matching promotions/shifts, and `!m.reads_group_id || emu_meta.reads_group_id`).

### 2. Rebased onto Upstream `vodka-legacy 0.8.10` (`46ea0d58`) + Harmonized Wide FastMesh (`draw.rs`, `mesh_emu.rs`, `manifest.rs`)
- Integrates upstream `mesh-wide-vertex-recompute.patch` (`LARP_MESH_FAST_WIDE=1`) cleanly alongside V4/V5's `VODKA_RX_MESH_FAST_INDIRECT_SPLIT=1`, `6 MiB` FastMesh compact slots (`ring <= 16`), `VODKA_RX_MESH_FAST_NO_GS=1` (skips Polaris off-chip Geometry Shader), and scoped `fast_args_barrier`.
- Runtime scripts keep `LARP_MESH_PRUNE_OUTPUTS` **unset** (eliminating missing Jason torso/legs & missing house floor/wall regression) and set `LARP_COHERENT_VIEWS=0` (Polaris single-CU L1 vector cache optimization).

## Carried Forward from V3 / V4 / V5.1 (100% Preserved)
- **NaN-Safe `SpecRaisePass` (`LARP_AMBIENT_SPEC_PROBE_CAP=1.0`)** eliminating white wall fireflies and Silver Surfer specular snow.
- **True Native `1280x720` FSR 3.1.6 Native AA / XeSS 2.0.2 Native AA / DittoSR on Series S (`dlss.rs`)** + **Smooth MVFG Pacing (`LARP_FG_RELAXED_CADENCE=1`, `dlssfg.rs`)**.
- **14 Polaris Wave64 Low-VGPR Shaders** (28 HLSL variants + 16 PBR headers) + `0.8.10` underwater Wave64 guard (`a929109552ce1e84`).
- **Fog Local-Lights & By-Name Pipeline Skip (`LARP_FOG_LOCAL_LIGHTS=0`, `VODKA_RX_SKIP_NAMES`).**
- **DirectStorage NVMe Cache (`dstorage`):** 20 GiB NVMe cache, 4 KiB min block, plain cache, 384 MiB RAM inflate cache, 12 GiB free-space floor.
- **Fat LTO Win64 Release Build (`CARGO_PROFILE_RELEASE_LTO=fat`, `codegen-units=1`).**
