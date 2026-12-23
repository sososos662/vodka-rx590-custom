# Vodka RX 590 Custom — V7.1-Gold + early-exit candidate

Custom Win64 build for **AMD Radeon RX 590 8 GB (Polaris / GCN4 Wave64-only)** on top of `cgz12345/vodka-legacy` **v0.8.11** (`30f6f9ee9aa59cc81ccf232e6c65d6b2c34ae79e`) + Vodka **0.8.1** base (`da4549a766325faecbd58d7c0b830b1614d2b44b`).

Includes the verified V3-Gold Polaris Turbo stack (14 Wave64 Low-VGPR shaders, 28 HLSL variants + 16 PBR headers, `LARP_FOG_LOCAL_LIGHTS=0`, `LARP_SKIP_SHADOW_MESH=far`, `LARP_AMBIENT_SPEC_PROBE_CAP=1.0`, `LARP_FG_RELAXED_CADENCE=1`, NVMe DirectStorage plain/zlib cache, `LARP_LEGACY_MUL_ADD_ZERO=1`, Fat LTO), near-field water interface fixes (`926c46bab3b86bd6`, `6871d6e4b3ac9a10`), and V7.1-Gold smooth 2x MVFG cadence.

## Early-exit candidate (2026-12-22)

`crates/larp-gpu/src/dlssfg.rs` in `rx590-hdd-deep-mod.patch` now skips the wasted MVFG generation on `caught_up` frames: after `catch_up` has shown the kept picture and cleared what waited, it records the drop via `aside(&DROPPED)`, resets `failures = 0`, sets `cadence.kept = Some(Instant::now())`, and returns `false` (host fallback, `paired = false` preserved).

Status: compiled locally; `dlssfg` 36/36 unit tests and `cargo check -p larp` passed. Same-route RX 590 gameplay playtest was not completed before this snapshot. The previous V7.1-Gold baseline without early-exit is commit `897b238` (tag `v7.1-gold`).

## Repository layout

- `rx590-hdd-deep-mod.patch` — full source patch against the assembled Vodka 0.8.1 + Legacy v0.8.11 base (includes V7.1-Gold and the early-exit candidate).
- `extra-shaders/` — 14 Wave64-adapted optimized GPU replacement shaders (28 HLSL variants + 16 PBR headers) and water interface fixes.
- `runtime/` — RX 590 launch scripts, wrapper `.cmd` files, `launcher-config.json`, `bindings.ini`, `dittosr/dittosr.ini`, and the hybrid NVMe/HDD helper scripts.
- `docs/GTA6_RX590_Vodka_Handoff_Guide_20261221.md` ? archived 2026-12-21 handoff / knowledge-base snapshot (historical; describes the pre-deletion local layout and V7.1-Gold state).
- `.github/workflows/build-rx590-custom.yml` — Win64 CI build (Fat-LTO `vodka.exe` + matching `vodka-launcher.exe` + compiled `shader-replace` artifact, retention 14 days). It fetches the Vodka 0.8.1 base from the upstream mirrors `git.vodka.build` / `git.gtahub.st` (fallback order) and Legacy from `cgz12345/vodka-legacy`.

## Releases (durable binaries)

GitHub Actions artifacts expire after 14 days, so the compiled drop-in files are also attached to Releases.

### `v7.1-early-exit-20261222` (prerelease — latest candidate)

| Asset | SHA-256 |
| --- | --- |
| `vodka-v7.1-early-exit-candidate-local-20261222.exe` | `CE362D623835D37F64C9A999CF088BFF5B2C7B62A5C3985E7C49AB0F334F4014` |
| `vodka-launcher.exe` | `1BBB5443A9DAA417F4FB815FAAA24FFCF8ABA81662C564A7095ADB7BDA94B0BA` |
| `shader-replace-v7.1-20261221-557b3e0b.zip` | `07D326757B3A87F972112F43B6000FC9D6AF05364671E12EA21E58F27CE4D1A6` |
| `rx590-runtime-config-20261222.zip` | `B9192F6768438370FF0644AB773BCBADDC2A348DB316E71A8B01E8DF4CAC5FA8` |
| `rx590-port-data-saves-20261222.zip` | `F837D81D21F84A925A0082F3E0921886DAD733A90D95403576301010C59005C6` |

`vodka-v7.1-early-exit-candidate-local-20261222.exe` is the original locally built candidate (37,546,496 bytes). `vodka-launcher.exe` and the shader pack (SHA-256 folder fingerprint `557b3e0b26f1e2255270ebe196c7a2cab7785f81a24eb391438e6280392c89ca`) are byte-identical to all files in the successful CI artifact from run #11.

### `v7.1-gold` (known baseline / rollback)

| Asset | SHA-256 |
| --- | --- |
| `vodka-v7.1-gold-897b238.exe` | `4A410CF94915DE589218D055AFF8839A09B4AB8625956ACB333662B39F806C8D` |
| `vodka-launcher.exe` | `1BBB5443A9DAA417F4FB815FAAA24FFCF8ABA81662C564A7095ADB7BDA94B0BA` |

The rollback executable is byte-identical to the CI run #11 artifact built from `897b238`.

`rx590-port-data-saves-20261222.zip` (627,608 bytes, 23 files, 2.7 MB uncompressed) is a full backup of `C:\port\data`: saves (`7952987A\saves`), `settings.ini`, profile storage/settings and `vram-observed.json`. It is attached to both releases; extract it into `C:\port` to restore `C:\port\data`.

## Restoring the RX 590 setup after local deletion

Game data, third-party runtime binaries, logs and shader caches are not stored in this repository. Saves/settings (`C:\port\data`) are archived in the release asset `rx590-port-data-saves-20261222.zip`.

1. **Restore game files** (not hosted here): `D:\Games\GTA.6.Recomp-InsaneRamZes\Game` with `game_scarlett_master.exe`. The optional hybrid layout uses `C:\GTA6_NVMe` plus symlinks/junctions recreated by `Move-HotRPFs-To-NVMe-Admin.cmd`; `Restore-All-To-HDD.cmd` reverses it.
2. **Create `C:\port`** and place:
   - `vodka.exe` — rename the chosen release executable (`vodka-v7.1-early-exit-candidate-local-20261222.exe`, or `vodka-v7.1-gold-897b238.exe` to roll back) to `vodka.exe`.
   - `vodka-launcher.exe` from the release.
   - Extract `shader-replace-v7.1-20261221-557b3e0b.zip` into `C:\port` (creates `C:\port\shader-replace`).
   - Extract `rx590-runtime-config-20261222.zip` into `C:\port` (creates the launch scripts, wrapper `.cmd` files, config files and `dittosr\dittosr.ini`).
   - Extract `rx590-port-data-saves-20261222.zip` into `C:\port` (restores `C:\port\data` with saves, settings and profile storage).
3. **Restore third-party dependencies** into `C:\port` from official vendor/upstream packages: `dittosr\` (DittoSR 0.7.1), `fsr\`, `xess\`, `dlss\`, `streamline\`, `D3D12\`, `webview\` and `licenses\`. `launcher-config.json` and `Launch-RX590-Mod.ps1` assume the `C:\port` layout.
4. **Launch**: double-click `Play-RX590-Mod.cmd` (Turbo, DittoSR Quality `1280x720 -> 1920x1080`, sharpening off, 2x MVFG) or `Open-VodkaGUI-Mod.cmd`. Logs are written to `C:\port\logs\`. Do not switch Upscaler/Mode/FG live via F10.
5. **Caches/data**: `C:\port\data` comes from the saves archive above (or is recreated if starting fresh); `C:\port\cache` is recreated automatically and the first launch rebuilds the shader/DirectStorage cache (up to 20 GiB plain cache).
6. **Rebuild from source**: run the `Build Vodka RX 590 Custom (Win64)` GitHub Actions workflow; its artifact is kept for 14 days. Releases above are the durable copies.

## Not included

Game files, Vodka Legacy runtime third-party binaries/DLLs, DittoSR/MVFG binaries, shader caches, logs, and local `_backup_*` directories.
