# Vodka Legacy Custom Build — RX 590 8 GB (Polaris / GCN4) + Hybrid NVMe/HDD

Custom GPL-3.0 patch set built on top of `cgz12345/vodka-legacy` (`vodka-dev` `aaa0446`, Vodka `0.8.1`) specifically tailored for AMD Polaris (`Wave64`-only, 8 GB VRAM, 1M SRV heap) + Ryzen 5 2600 + 16 GB RAM + Hybrid NVMe/HDD storage.

## Included Custom Patches (`rx590-hdd-deep-mod.patch`)
1. **Event-Driven Frame Generation Fence Wait (`crates/larp-gpu/src/dlssfg.rs`, PR `#169` by `lucabae`)**: replaces 200 µs sleep-poll loop with owned Win32 auto-reset event + `ID3D12Fence::SetEventOnCompletion` (+7.4% FPS with FSR FG 2x on Polaris).
2. **Opt-in `LARP_LEGACY_MUL_ADD_ZERO=1` (`crates/larp-shader`, PR `#169` by `lucabae`)**: single-instruction `a * b + 0.0` for GCN legacy float products (+4.0% FPS on Polaris), isolated via `LATER_SWITCHES`.
3. **HDD DirectStorage NVMe Accelerators (`crates/larp-hle/src/modules/dstorage/`)**:
   - `LARP_DSTORAGE_ZLIB_MIN_KB`: lowers minimum cached zlib block size (default `16`, set `4` for HDD so small 4–16 KiB blocks cache on NVMe).
   - `LARP_DSTORAGE_STORE_PLAIN=1`: opt-in NVMe caching for uncompressed file-backed DirectStorage reads (`4 KiB..=4 MiB`), reusing Format-1 `Key` (`decoding = 0`) with 100% existing cache compatibility.
4. **Extra Polaris No-RT Ambient GI Presets (`crates/larp-gpu/src/ambient.rs`)**: adds opt-in `LARP_AMBIENT_PROBE_GRID=32` and `LARP_AMBIENT_AO_TAPS=4`.
5. **All Post-0.8.9 `vodka-dev` Fixes (`40e6092..aaa0446`)**: Wave64 single-group `no-ray64` shader pack, GCN sparse/alias barrier fixes (`#238`), dynamic SRV slot reuse, `LARP_GCN_FLOAT=3`, underwater Wave64 HDR guard, ambient stabilization, local shadow isolation.
