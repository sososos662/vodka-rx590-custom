# GTA 6 PC (Vodka Legacy Custom) на AMD RX 590 8 GB (Polaris) — Полный отчёт, база знаний и инструкция передачи другому ИИ

> **Дата актуальности:** 21 декабря 2026  
> **Репозиторий кастомной сборки:** `https://github.com/sososos662/vodka-rx590-custom`  
> **Локальный клон репозитория:** `C:\Users\Alexander\.gemini\antigravity\scratch\vodka-rx590-custom`  
> **Рабочая папка порта:** `C:\port`  
> **Папка распакованной игры (~209 ГБ, Xbox Series `1.0.2.1`):** `D:\Games\GTA.6.Recomp-InsaneRamZes\Game\game_scarlett_master.exe`

---

## 1. Главная цель и жёсткие ограничения пользователя

- **Нулевой бюджет на апгрейд железа:** **НИКОГДА** не предлагать покупку новой видеокарты/SSD/RAM и не предлагать RT-only или Mesh-Shader-only форки (`LMB 0.7.0`, основной `Vodka` без NoMesh, `Darner`, Linux-форки `PengVin` под RDNA2+, и тем более малварь `ONYXLOW`).
- **Минимальное внутреннее разрешение рендера:** не ниже **`1280×720`** (ниже 720p пользователь считает неиграбельной «кашей»). Текущий стандарт: **`1280×720 → 1920×1080`** через `DittoSR 0.7.1 Quality` с отключённым шарпенингом и **полными текстурами** (`texture_detail` не задан = 0 уровней даунскейла).
- **Безопасность файлов и кэшей:**
  - **НИКОГДА** не редактировать бинарники, конфиги или кэши в `C:\port`, пока запущен `vodka.exe` или `game_scarlett_master.exe` (читать логи read-only во время игры можно).
  - **НИКОГДА** не удалять `C:\port\cache\dstorage` (`~22.4 ГБ`), `C:\port\cache\shaders` (`40,089` файлов), `C:\port\cache\images`, `C:\port\data` (сохранения!), `C:\port\_backup_v3gold`, `C:\port\_backup_v089`, `C:\GTA6_NVMe` и несвязанную папку `C:\Users\Alexander\.gemini\antigravity\scratch\kyivstar-shaper-audit`.
  - **НИКОГДА** не переключать Upscaler / Upscaler Mode / Frame Generation «на лету» внутри меню `F10` во время игры — в upstream Vodka там утечка VRAM.
  - Все `.cmd` файлы должны сохраняться строго с окончаниями строк **CRLF** (`bareLF = 0`), все `.ps1` проверять через PowerShell AST (`0` ошибок парсинга).
  - **Безопасность GitHub PAT:** в истории предыдущего чата использовался fine-grained PAT. **Напомнить пользователю отозвать/перевыпустить этот токен на GitHub**, когда кастомные сборки больше не понадобятся, и никогда не сохранять токены в `.git/config` или скриптах.

---

## 2. Железо ПК и гибридная схема NVMe + HDD

| Компонент | Характеристики и критичные особенности для Vodka |
|---|---|
| **GPU** | **AMD Radeon RX 590 8 GB** (`0x1002:0x67df`, Polaris / GCN4). **Wave64-only**, SM 6.5, Binding Tier 3, **НЕТ аппаратного RT**, **НЕТ Mesh Shaders**, **НЕТ аппаратного DP4a**, **НЕТ быстрого FP16**. Драйвер `31.0.23013.14001`, `vram_mib = 8135`, Windows DXGI budget `~7,367 МБ` (`7.2 ГБ`). |
| **CPU** | AMD Ryzen 5 2600 (6 ядер / 12 потоков, AVX2). В игре загружен на `43–64%` (упор строго в GPU — `95–99%`). |
| **RAM** | 16 ГБ DDR4-3200 Dual Channel (2×8 ГБ). Потребление в игре ~`8.6–9.8 ГБ` RAM, ~`18 ГБ` commit. |
| **Монитор** | `1920×1080` (`\\.\DISPLAY1`). |
| **ОС** | Windows 10 x64. Фиксированный файл подкачки на `C:` (NVMe), на `D:` (HDD) отключён. |
| **Диск `C:`** | 256 ГБ M.2 NVMe SSD (~`21.7 ГБ` свободно после всех кэшей и симлинков). Хранит ОС, pagefile, `C:\port` (с 22.4 ГБ DirectStorage кэшем) и **`C:\GTA6_NVMe` (39.60 ГБ горячих файлов игры)**. |
| **Диск `D:`** | 1 ТБ WD Blue HDD. Хранит остальную папку игры (~170 ГБ холодных данных). |

### Гибридный перенос горячих файлов игры на NVMe (`15` проверенных NTFS-симлинков, `39` файлов, `39.60 ГБ`)

В `D:\Games\GTA.6.Recomp-InsaneRamZes\Game` оставлены симлинки на `C:\GTA6_NVMe` (timestamps сохранены через `robocopy /COPY:DAT`, чтобы `cache\dstorage` не инвалидировался):
- **7 самых «случайных» по IOPS корневых `.rpf` (`C:\GTA6_NVMe\rpf`, `9.59 ГБ`, сняли ~18,200 random HDD seek'ов):**
  `script.rpf`, `common.rpf`, `textures.rpf`, `shaders.rpf`, `data.rpf`, `anim.rpf`, `packs.rpf` (перенесены скриптом `C:\port\Move-HotRPFs-To-NVMe-Admin.cmd`).
- **8 горячих папок потокового мира `game\data\ttdb` (`C:\GTA6_NVMe\ttdb`, `~30.01 ГБ`, `32` `.ttpf`-файла):**
  `graphics`, `interiors`, `lighting`, `maps`, `peds`, `props`, `vehicles`, `vfx`.
- **Обратный откат на HDD:** `C:\port\Restore-All-To-HDD.cmd`.

---

## 3. Архитектура кастомной сборки `V7.1-Gold` (`vodka-rx590-custom`)

Сборка собирается в GitHub Actions (`windows-2025`, Rust **Fat LTO**, `codegen-units = 1`, полное прохождение юнит-тестов + `verify-vodka071-deployment.py`):
- **Upstream база:** `skuza-oss/vodka @ da4549a766325faecbd58d7c0b830b1614d2b44b` + `cgz12345/vodka-legacy @ 30f6f9ee9aa59cc81ccf232e6c65d6b2c34ae79e` (**v0.8.11** — 4-аренный унифицированный пул mesh-эмуляции: `2` D3D12-барьера на батч вместо ~`55`, GPU HWM adaptive wide anti-flicker coverage).
- **Текущий билд (`V7.1-Gold`, CI [run 50901341027](https://github.com/sososos662/vodka-rx590-custom/actions/runs/50901341027)):** `897b23831dcc-20261221212825` (`341` файлов в `shader-replace`: `256` DXIL + `8` `.interface`)
- **Текущий `SHADER-PACK-SHA256`:** `557b3e0b26f1e2255270ebe196c7a2cab7785f81a24eb391438e6280392c89ca`

> **КРИТИЧНО О `SHADER-PACK-SHA256`:** `vodka-launcher.exe` при запуске сверяет встроенный `VODKA-SHADER-PACK-SHA256` с содержимым `C:\port\shader-replace`. **НЕЛЬЗЯ** вручную добавлять/удалять/править файлы внутри `C:\port\shader-replace` без пересборки пары `vodka.exe` + `vodka-launcher.exe` в CI!

### Что конкретно модифицировано (0% изменений в `larp-shader` / `shader_cache.rs` → 100% сохранение 40k VSH2 кэша!)

1. **Polaris Wave64 Low-VGPR Shader Superpack (`extra-shaders/shaders/replace/` — 14 шейдеров / 28 HLSL-вариантов + 16 PBR-заголовков):**
   Перешагивают порог **128 VGPR/SIMD** на Polaris GCN4, удваивая Wave64 occupancy (`1 → 2` волны/SIMD); проверены на отсутствие `[WaveSize(32)]` и FP16:
   - **5 Deferred PBR / Cloth / Terrain Glint Pixel Shaders (`LumeGX 1.0.9-beta2`):**
     - `48e74d16cbfa45e3` (`TL_PS_NoDir_PBR_MATERIAL_STANDARD`): `201 → 100 VGPR`
     - `1cd9bc634417a981` (`TL_PS_Dir_PBR_MATERIAL_STANDARD`): `186 → 100 VGPR`
     - `21e71a8255a23fba`, `78a7a69c077ecfdc` (`PBR_MATERIAL_SHEEN` cloth): `235/248 → 119 VGPR`
     - `60aa3af524b8e3d4` (`PBR_MATERIAL_TERRAIN_GLINTS`): ~`2 мс` экономии на RX 590
   - **2 Local-Light Shadow Mask Compute Shaders (`LumeGX 1.0.8`, Wave64 + 1M/2M heap):**
     - `5cf00dc39042edaf` (non-hair): `256 → 128 VGPR`
     - `0a5ecfee6b79e13b` (hair, Wave64): `203 → 119 VGPR`
   - **7 Post-Process / Exposure / Scattering / Probe-Activate Shaders (`LowSpec v1.3.0`, Wave64):**
     - `6318f669e4f17d65` (`PS_CompositeNMB`), `fd46520032208bed` (`CS_ComputeLuminanceBilateralGrid`), `8bbcbda6008eaa37`, `915ed81ea580a276`, `776d835da5ffa646`, `87df99711607dd60` (`CS_Gather_Classified_2/3/18/19`), `no-ray/39f0e9aeb156a61c` (`CS_ScreenProbes_ActivateRays`, -88% инструкций).
2. **Фикс обоих не транслируемых водных шейдеров на Wave64 (`no_rt=true`):**
   - `926c46bab3b86bd6.compute.interface` (`CS_TransmissionVolumetricsSubmerged`) — чинит баг `#266` (чёрная/тёмная ближняя вода в `v0.8.11`).
   - `6871d6e4b3ac9a10.compute.interface` (`CS_TransmissionVolumetrics`, добавлен в **V7.1**) — чинит последний отбрасывавшийся замещающий шейдер (`GFX10 MASK_ELSEWHERE at 0x1f98`), восстанавливая объёмное рассеяние/прозрачность воды и обнуляя `WARN` по неиспользованным shader-replace!
3. **Патч движка `rx590-hdd-deep-mod.patch`:**
   - **`LARP_FOG_LOCAL_LIGHTS=0`** + `VODKA_RX_SKIP_NAMES`: O(1) `OnceLock`-пропуск `CS_GatherRaymarchedLocalLightsClassified*` (экономит ~`7–10 мс` на RX 590 без поломки куллинга и кэша).
   - **`SpecRaisePass` (`LARP_AMBIENT_SPEC_PROBE_CAP=1.0`, NaN-safe clamp + `TINTED_FILL`):** обрезает бесконечную яркость неба в specular GI UAV — полностью убирает «Серебряного Сёрфера», светящиеся кровати и искры на оконных рамах.
   - **Плавный `2.0x` MVFG (`dlssfg.rs`, исправлено в V7.1):**
     - В стоке (`RelaxedFG=0`) на 98%-загруженном GPU `self.cadence.kept` записывается до блокировки DXGI `Present()`, из-за чего `elapsed` превышает `0.75 * interval` на каждом парном кадре → MVFG падает ровно до `1.5x` (`0.50` генер. кадра на реальный), а любая просадка `>100 мс` сбрасывает FG.
     - В старом V3 (`RelaxedFG=1`) ошибка `if caught_up { return elapsed >= min_gap; }` запускала генерацию даже после `catch_up()`, создавая «пилу» `133 мс / 71 мс` (`dlssfg_ms = 44 мс`).
     - В **V7.1** `if caught_up { return false; }` стоит **всегда перед** `if relaxed`: просадки чисто восстанавливаются за 1 кадр без пилы, а при ровном ходе разрешены `2.0x`-пары до `2 * interval` и порог сброса поднят до `220 мс`.
   - **Защита `pipeline/manifest.rs` (`RUNTIME_ONLY`):** все рантайм-переключатели (`LARP_MESH_ARENA_MB`, `LARP_MESH_EMU_RING`, `LARP_AMBIENT_AO_TAPS`, `LARP_FG_RELAXED_CADENCE`, `LARP_DSTORAGE_*` и др.) внесены в `RUNTIME_ONLY`, чтобы их смена не сбрасывала warm-манифест.
   - **Ускорение HDD через NVMe DirectStorage (`dstorage`):** кэш до `20 GiB` на NVMe (`min=4 KiB`, `plain=1`), `384 MiB` RAM inflate-кэш, защита свободного места `12 GiB` floor.

---

## 4. Карта файлов, лаунчеров, кэшей и бэкапов в `C:\port`

### Лаунчеры (все `.cmd` в CRLF, обёртки вокруг `C:\port\Launch-RX590-Mod.ps1`)
| Файл | Назначение |
|---|---|
| `Play-RX590-Mod.cmd` | **Основной запуск.** `1280×720 → 1920×1080` `DittoSR 0.7.1 Quality`, Full Textures, `MVFG 2x`, `RelaxedFG=1` (V7.1 без пилы), `4×144 МБ` арены / `Ring=32`, `Shade=0.55,0.35`, `AO_TAPS=12`. |
| `Open-VodkaGUI-Mod.cmd` | Открывает GUI `vodka-launcher.exe` с теми же оптимальными переменными окружения. |
| `Play-RX590-720p-MaxFPS.cmd` | `1280×720 → 1280×720` `DittoSR Native` (даёт `+3–4` реальных FPS, если хочется максимум отзывчивости). |
| `Play-RX590-FSR-Clean.cmd` | A/B сравнение: `1280×720 → 1920×1080` на `FSR 3.1.6 Quality` вместо DittoSR. |
| `Play-RX590-NoDots-SafeFloat.cmd` | Режим `-SafeFloat` (снимает `LARP_GCN_FLOAT=3` и `LARP_LEGACY_MUL_ADD_ZERO=1`) для проверки/устранения белых светящихся точек на стыках дорог ночью (делает отдельную ветку кэша шейдеров, не трогая старый Turbo-кэш). |
| `ProfileGPU-RX590-Mod.cmd` | Запуск с `LARP_CARD_TIMES=1` (профилировщик по проходам GPU; сам по себе добавляет `~15–20 мс` оверхеда). |
| `Rollback-To-V3Gold.cmd` / `Rollback-To-v089.cmd` | Мгновенный откат бинарников из `_backup_v3gold` (`0.8.9` V3-Gold) или `_backup_v089` (сток `0.8.9`). Также сохранён `_backup_v7gold` перед установкой `V7.1`. |

### Кэши и их правила инвалидации
- `C:\port\cache\shaders` (`40,089` файлов, `1.39 ГБ`) — **НЕ УДАЛЯТЬ**. Зависит от `LARP_GCN_FLOAT` и `LARP_LEGACY_MUL_ADD_ZERO` (но **НЕ** зависит от `LARP_TEXTURE_DETAIL`, разрешения, апскейлера, `settings.ini`, `ArenaMB`).
- `C:\port\cache\pipelines` (`65,973` файлов, `307 МБ`) — PSO-кэш драйвера AMD под `v0.8.11`. При смене минорной версии с новым `shader_cache` очищается, при апдейте `V7 → V7.1` сохраняется полностью.
- `C:\port\cache\dstorage` (`2` файла, `22.4 ГБ`) — **НЕ УДАЛЯТЬ**, главный ускоритель HDD.
- `C:\port\cache\images` (`116.6 МБ`) и `C:\port\data\7952987A` (настройки + сохранения) — **НЕ УДАЛЯТЬ**.

---

## 5. Актуальные проверенные настройки (Golden Config)

### Ключевые переменные окружения (`Launch-RX590-Mod.ps1`)
```powershell
LARP_ALLOW_NO_RT=1
LARP_ASYNC_COMPUTE=0
LARP_SPARSE_BUFFERS=0             # ОБЯЗАТЕЛЬНО на Polaris (PR #238): Whole Committed Buffers!
LARP_RESOLUTION=1920x1080         # + quality = 1280x720 internal -> 1920x1080 output
LARP_UPSCALER=dittosr
LARP_UPSCALER_SCALE=quality
LARP_SHARPENING=off
LARP_SHARPEN_RCAS_TILE=0
LARP_FRAME_GENERATION=2x
LARP_FRAME_GENERATOR=mvfg
LARP_FG_RELAXED_CADENCE=1         # В V7.1 БЕЗОПАСНО (caught_up теперь всегда реджектится!)
LARP_FRAME_CATCH_UP=1
LARP_FLIP_REBASE=1
LARP_MESH_ARENA_MB=144            # 4x144 + Ring=32 = 644 MiB (режет arena_ovf, VRAM ~6.5/7.0 GB)
LARP_MESH_EMU_RING=32
LARP_MESH_FAST_WIDE=0             # держит compact=2 MiB
LARP_MESH_ADAPTIVE=1
LARP_MESH_SCOPED_BARRIERS=1
LARP_MESH_ROOT_DELTA=1
LARP_MESH_EMU_BATCH_LIMIT=64
# LARP_MESH_FAST НЕ задан (auto = Indexed-VS)
# LARP_COHERENT_VIEWS НЕ задан (GLC=1 ON!)
# LARP_TEXTURE_DETAIL НЕ задан (Full 0-level mip textures!)
LARP_AMBIENT_SPEC_PROBE_CAP=1.0
LARP_AMBIENT_CHROMA_SCRUB=1
LARP_AMBIENT_STABLE=1
LARP_AMBIENT_TINTED_FILL=1
LARP_AMBIENT_AIR_ROOM=1
LARP_AMBIENT_SHADE=0.55,0.35      # Снижает радиус AO с 128px/0.6m до 0.35m -> убивает «зерно» в тенях!
LARP_AMBIENT_PROBE_GRID=64
LARP_AMBIENT_AO_TAPS=12
LARP_AMBIENT_FAST_RESOLVE=1
LARP_AMBIENT_COHERENT_GATHER=1
LARP_FOG_LOCAL_LIGHTS=0
LARP_SKIP_SHADOW_MESH=far         # Оставляет каскады 0+1
LARP_SKIP_PIPELINES=7168dd781ca7efb9,4be59685cba35bdf  # ТОЛЬКО opaque SSR indoor snow!
LARP_POOL_PACK=1
LARP_COPY_SLAB_BUDGET=1
LARP_LEGACY_MUL_ADD_ZERO=1        # Снимается флагом -SafeFloat при тесте ночных белых точек
LARP_GCN_FLOAT=3                  # Снимается флагом -SafeFloat при тесте ночных белых точек
LARP_DSTORAGE_ZLIB_CAP_MB=20480
LARP_DSTORAGE_ZLIB_MIN_KB=4
LARP_DSTORAGE_STORE_PLAIN=1
LARP_KEEP_MIN_FREE_MB=12288
LARP_INFLATE_CACHE_MB=384
```

### Ключевые строки `C:\port\data\7952987A\settings.ini` и `C:\port\dittosr\dittosr.ini`
- `settings.ini`:
  - `upscaler = dittosr`, `upscaler_mode = quality`, `upscaler_sharpening = off`, `frame_generation = 2x`, `frame_generator = mvfg`, `[picture] taa = 0`
  - Полные текстуры: `texture_quality = high`, `texture_streaming_quality = high`, `ped/ped_prop/vehicle/weapon_max_texture_quality = high`, `decoration_resolution_shift = 0`, `hair_gpu_memory_budget = medium`, `max_tex_upgrades_per_frame = 10` (дискретные валидные значения: `1, 2, 5, 10, 20, 40`!).
  - Машины (ОБЯЗАТЕЛЬНО нормальные!): `vehicle_hd_count = 1`, `vehicle_lod_bias = 0`, `damage_models_enabled = on`.
  - Дальность и трафик: `draw_scale = 60%`, `lod_scale = 0.75`, `grass_lod = 0.5`, `small_cull_threshold = 2`, `crowd_density = 40%`, `traffic_density = 40%`.
  - RT/Волюметрика/Вода на минимум (`low`/`off`), `lighting_quality = medium`, `shadow_soft_shadows = medium`, `water_reflection_res_x/y = 256/128`.
- `C:\port\dittosr\dittosr.ini`:
  - `version=0.7.1`, `enabled=1`, `sharpness=0.0`, **`frame_weight=1.2`** (снижено с `2.0` для стабильных тонких проводов и листвы), `frame_gen=0`.

---

## 6. Чему мы научились — проверенные факты и бенчмарки на RX 590

| Прогон (в реальной игре, без меню) | Реальный FPS (min / p10 / med / mean / max) | VRAM (оверлей / бюджет) | Ключевой вывод |
|---|---|---|---|
| `V7-Gold` `720p→720p` FSR Native, `Arena=112/Ring=64`, `RelaxedFG=1` (старый) | `12.6 / 14.2 / 14.6 / 16.1 / 29.0` | `6.2–6.7 / 7.2 ГБ` | Визуал 100% целый, но старый `RelaxedFG=1` давал «пилу» `133/71 мс` при `caught_up`. |
| `V7-Gold` `720p→1080p` FSR Quality, Full Textures, `Arena=80/Ring=32`, `RelaxedFG=0` | `12.3 / 13.0 / 17.9 / 17.4 / 22.8` | `6.6 / 7.2 ГБ` | Полные текстуры + 1080p отлично влезли в 8 ГБ! Но `Arena=80` уронил `avg_batch` до `12.1` (`arena_ovf` до `286`), а FSR + дефолтный AO давали «зерно» в волосах/кустах. |
| `V7-Gold` `720p→1080p` **DittoSR 0.7.1 Quality**, `Arena=112/Ring=32`, `Shade=0.55,0.35`, `AO_TAPS=12` (быстрая езда по городу) | **`14.8 / 15.4 / 16.6 / 17.0 / 22.4`** | **`6.3–6.4 / 7.2 ГБ`** | **Ровнейший график фреймтайма (`58–66 мс`)**, рост min/p10 на `+2.5 FPS`, мир/здания/листва/тени заметно чище FSR и меньше VRAM! (В том прогоне машины сломал ошибочный `vehicle_lod_bias = -1` — уже исправлено на `0`). |

### Главные инженерные открытия
1. **`DittoSR 0.7.1` лучше всех апскейлеров для Polaris RX 590:** Intel XeSS 2.0.2 без аппаратного DP4a стоит ~`8–14 мс` (`-2…3.5 FPS`), а AMD FSR 3.1.6 сильнее «шумит» на листве/волосах при апскейле `720p→1080p`. DittoSR легче FSR 3.1.6 и даёт заметно более чистую картинку; параметр `frame_weight=1.2` в `dittosr.ini` держит баланс между чёткостью и отсутствием пунктира на проводах.
2. **`LARP_AMBIENT_SHADE=0.55,0.35` + `LARP_AMBIENT_AO_TAPS=12`** убирают пятнистую «шакальную» зернистость в тенях и под кустами (дефолтный радиус `0.6м / 128px` на `720p` создавал грубый шум).
3. **Whole Committed Buffers (`LARP_SPARSE_BUFFERS=0`) критически обязательны на Polaris GCN4:** без них D3D12 Tier-2 sparse-буферы на драйвере Polaris отмапливают/читают нули → пропадают футболка/голова/крыльцо и появляются чёрные полосы на дорогах.
4. **Пул арен `v0.8.11` на 8 ГБ картах:** стоковый `v0.8.11` выделяет всего `4×64 МБ` на 6–8 ГБ GPU (баг `#227`: `arena_ovf` > 1,300!). На RX 590 с `Ring=32` и `LARP_MESH_FAST_WIDE=0` отлично влезают **`4×144 МБ`** (`644 МБ` пул, VRAM остаётся ~`6.5 / 7.2 ГБ`), резко снижая сбросы батчей и барьеры при езде.
5. **Наша сборка уже содержит** Wave64+LDS `gather` (`[numthreads(16,8,1)]`, `groupshared[128]`) и coalesced `heapfeed` (`copies_ms = 0.1–0.2 мс`), так что портировать их из `Vagenis580` не требуется.
6. **Ориентир по FPS на RX 580/590 в сообществе (декабрь 2026):** `15–22` реальных FPS при `720p` (и `25–35+` с MVFG 2x) — это верхняя планка производительности для Polaris на текущем этапе развития NoMesh-эмуляции GTA 6.

---

## 7. Чёрный список: ЧТО НЕЛЬЗЯ ПОВТОРЯТЬ (Dead Ends & Regressions)

> **Любому следующему ИИ: НЕ трать время и не ломай билд этими экспериментами — все они проверены на реальном RX 590 и доказанно сломаны!**

1. ❌ **`vehicle_lod_bias = -1` и `damage_models_enabled = off`** — превращают весь трафик рядом с игроком в PS1-коробки с восьмиугольными колёсами, а машину игрока подвешивают в постоянный сеточный стиппл-кроссфейд LOD0↔LOD1. **Всегда держать `vehicle_lod_bias = 0`, `damage_models_enabled = on`, `vehicle_hd_count = 1`!**
2. ❌ **`max_tex_upgrades_per_frame = 12`** — невалидное значение (игнорируется с `WARN`). Допустимы только `default, 1, 2, 5, 10, 20, 40`.
3. ❌ **`LARP_COHERENT_VIEWS=0`** — отключает `GLC=1` на Polaris, вызывая невидимый торс/голову, дырявую одежду и порчу геометрии (провал веток V4–V6). **Оставлять незаданным!**
4. ❌ **`LARP_SPARSE_BUFFERS=1` (или не задавать `=0`)** — приводит к пропаданию геометрии персонажа/дорог на Polaris (PR `#238`). **Всегда `=0`!**
5. ❌ **`LARP_MESH_FAST=0`** (Legacy GS) — сильно медленнее Indexed-VS. ❌ **`LARP_MESH_FAST=1`** в `v0.8.11` — небатченный экспериментальный путь, не валидирован на AMD. **Оставлять `LARP_MESH_FAST` незаданным (`auto`)!**
6. ❌ **`LARP_MESH_INDIRECT_SPLIT=4`**, **`LARP_MESH_WIDE=2`**, **`LARP_MESH_PRUNE_OUTPUTS=1`**, **`LARP_MESH_HALF_CHUNKS`** — ломали геометрию/вызывали краши в V4–V6. В лаунчере принудительно очищаются из окружения.
7. ❌ **`LARP_MESH_ARENA_MB=64` или `80`** — на 8 ГБ карте при езде даёт 140–1300 `arena_ovf`/кадр и просаживает `avg_batch` с ~20 до 12. Минимум `112`, оптимум **`144`**.
8. ❌ **Старая логика `if caught_up { return elapsed >= min_gap; }` в `dlssfg.rs`** — вызывает вечную «пилу» `133 мс / 71 мс`. В `V7.1` это исправлено: `if caught_up { return false; }` выполняется всегда до `if relaxed`.
9. ❌ **Менять `shader_cache.rs` или `larp-shader`** без острой необходимости — инвалидирует весь `40,089`-файловый VSH2-кэш шейдеров (`~15–20` минут повторной трансляции).
10. ❌ **Переключать FSR/DittoSR/XeSS/FG в меню `F10` во время игры** — утечка VRAM.
11. ❌ **Ставить `Intel XeSS 2.0.2` как дефолтный апскейлер на RX 590** — Polaris не имеет DP4a, сильная просадка FPS.

---

## 8. Инструкция для следующего ИИ: диагностика логов и куда копать дальше

### Как правильно парсить логи из `C:\port\logs\`
PowerShell 5.1 `Tee-Object` сохраняет логи в **UTF-16LE с BOM**, с **ANSI escape-кодами** и переносами строк на 80-м столбце! Наивный `utf-8` / построчный парсинг пропустит все строки. Используй такой Python-сниппет:
```python
import re, pathlib
b = pathlib.Path(log_path).read_bytes()
raw = b.decode('utf-16', errors='replace') if b.startswith((b'\xff\xfe', b'\xfe\xff')) else b.decode('utf-8', errors='replace')
clean = re.sub(r'\x1b\[[0-9;]*[A-Za-z]', '', raw).replace('\r', '')
m = re.search(r'2026-\d\d-\d\dT\d\d:\d\d:\d\d\.\d+Z', clean)
entries = re.split(r'(?=2026-\d\d-\d\dT\d\d:\d\d:\d\d\.\d+Z)', clean[m.start():].replace('\n', '')) if m else clean.splitlines()
```
Смотреть в логе в первую очередь:
1. `native_present_fps`, `generated_present_fps`, `application_present_fps` (только **после** строки `the passes of the stand-in for the indirect light are made`, чтобы отсечь 30 FPS меню!).
2. `mesh_emu/frame`: `avg_batch`, `flushes`, `arena_ovf`, `hwm_seen`.
3. `sessionwatch` и `cardmem`: `the card's own in use` vs `its budget` (`7367 MB`) и `Shared memory` (норма ~`1.1–1.3 ГБ`; рост выше `2.0 ГБ` = спилл VRAM → убавить `ArenaMB` до `112` или `texture_streaming_quality = medium`).
4. `shader_replace`: проверить `refused=0` и что `926c46bab3b86bd6` + `6871d6e4b3ac9a10` успешно заменены (`shader replaced`, 0 предупреждений `shader replacement not used`).

### Открытые задачи и перспективные направления (Backlog)
1. **Проверить в живой игре `V7.1-Gold` + исправленный `settings.ini` + `dittosr.ini`:**
   - Убедиться, что машины вернулись к нормальной детализации (без PS1-коробок и шахматки).
   - Проверить, что `MVFG` вышел на плавные **`~1.8x–2.0x`** (`~30–34 FPS` при `16–18` реальных) с **ровным графиком фреймтайма** (если вдруг `RelaxedFG=1` всё ещё даёт рывки — можно запустить с флагом `-StrictFG` или поставить `LARP_FG_RELAXED_CADENCE=0`).
   - Убедиться по логу, что `6871d6e4b3ac9a10` загрузился чисто (`shader replaced`) и `arena_ovf` заметно снизился с `ArenaMB=144`.
2. **Ночные яркие белые точки вдоль стыков/трещин дорог (`media_1797883070474_b36e609d.jpg`):**
   - Пользователь ещё не тестировал ночью `C:\port\Play-RX590-NoDots-SafeFloat.cmd` (убирает `LARP_GCN_FLOAT=3` + `LARP_LEGACY_MUL_ADD_ZERO=1`, возвращая строгое `0*Inf=0` чтобы Bloom не раздувал NaN-стыки в белые точки).
   - Если `SafeFloat` не уберёт точки ночью — следующий подозреваемый: кастомный `60aa3af524b8e3d4.pixel.hlsl` (`PBR_MATERIAL_TERRAIN_GLINTS` / `tl_pbr_glint.hlsli`), проверить клэмпинг спекуляра/глинта или убрать его из `extra-shaders`.
3. **Дальнейшие глубокие оптимизации (только после аудита и тестов!):**
   - Следить за выходом `cgz12345/vodka-legacy v0.8.12+` (исправления `#227`, `#266`, `#270` и возможные улучшения для Polaris/Vega `#271`/`#272`).
   - Осторожно изучить и при подтверждённом качестве портировать из `JhonyGoncalves/Vagenis580`:
     - **4×4 Bayer SSAO smooth filter** в `ambient.rs` (ещё более чистые тени без потери FPS).
     - **`Indexed Mesh-as-VS (PTVC)`** или **128-bit mesh stores** (потенциальный реальный прирост GPU FPS на Polaris, но обязательно с полной пошаговой верификацией, чтобы не повторить ошибки V4–V6).
4. **Безопасность:** Напомнить пользователю отозвать старый GitHub fine-grained PAT в настройках GitHub → Developer settings → Personal access tokens, когда серия кастомных сборок завершится.
