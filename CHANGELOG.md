# Project Changelog

All notable technical updates to this toolkit are documented in this file.

---

## [2.5.0] - 2026-12-07

### Changed
* **Repository Rename & International `bouquet` SEO Alignment:**
  * Renamed GitHub repository from `Vektor010/tulip-dynamic-partitions-fix` to **`Vektor010/bouquet-dynamic-partitions-fix`** (preserving full Git history and automatic HTTP 301 redirect from the legacy URL).
  * Rewrote GitHub About (`280` chars) to accurately cover `tulip`, `whyred`, `bouquet`/`SDM636`, Dynamic Partitions, `Error 1` (`Block device cust size is too small`), `F2FS` Recovery Bootloop, `Android 15/16/17`, `OrangeFox`, and `TWRP` without unverified device or Android `18` claims.
  * Updated GitHub Topics (`bouquet`, `sdm636`, `android-rom`, `whyred`, `redmi-note-5-pro`, `tulip`, `redmi-note-6-pro`, `dynamic-partitions-fix`, etc.) and replaced legacy repository URLs across documentation.

---

## [2.4.1] - 2026-12-07

### Added & Verified
* **Dual-Device SEO & `Tulip` / `Whyred` / `Bouquet` Audit:**
  * Added clear, dedicated sections for **Xiaomi Redmi Note 6 Pro (`tulip` — `Tested`)**, **Xiaomi Redmi Note 5 Pro (`whyred` — `Untested` boundaries)**, and **Unified `bouquet` (`SDM636` shared architecture)** in [`README.md`](README.md), [`README.ru.md`](README.ru.md), [`docs/en/DEVICE_COMPATIBILITY.md`](docs/en/DEVICE_COMPATIBILITY.md), [`docs/ru/DEVICE_COMPATIBILITY.md`](docs/ru/DEVICE_COMPATIBILITY.md), [`docs/en/AUTOMATIC_PATCH_GUIDE.md`](docs/en/AUTOMATIC_PATCH_GUIDE.md), and [`docs/ru/AUTOMATIC_PATCH_GUIDE.md`](docs/ru/AUTOMATIC_PATCH_GUIDE.md).
  * Updated GitHub description and 20 indexed Topics to include `whyred`, `redmi-note-5-pro`, `bouquet`, and `dynamic-partitions-fix` alongside `tulip` and `redmi-note-6-pro`.
  * Explicitly marked `whyred` compatibility boundaries (`patch_tulip_dynamic_rom.*`, `tulip-post-rom-fix-patch.zip`, `clean_whyred_bloat.sh`, and `tulip_diag.ps1` must NOT be applied to `whyred` hardware).

---

## [2.4.0] - 2026-12-07

### Added & Changed
* **Vektor010 Dark Cyber-Obsidian Visual Standard & Bilingual Standardization:**
  * Added standardized Russian root documentation [`README.ru.md`](README.ru.md) alongside [`README.md`](README.md) (`style=flat-square` badges in `#00F0FF`/`#8B5CF6`/`#10B981`/`#F59E0B`, `<a id="...">` HTML anchors, bilingual `RU`/`EN` header switchers, and unified NexCore PC / Vektor010 community promo footer). Preserved legacy [`README_RU.md`](README_RU.md) as a clean redirect notice.
  * Replaced all static text `mermaid` blocks in [`README.md`](README.md), [`README.ru.md`](README.ru.md), [`docs/en/GETTING_STARTED.md`](docs/en/GETTING_STARTED.md), [`docs/ru/GETTING_STARTED.md`](docs/ru/GETTING_STARTED.md), and [`docs/diagrams/architecture.md`](docs/diagrams/architecture.md) with native 60fps animated Cyber-Obsidian SVGs (`cyber_60fps_divider.svg`, `cyber_60fps_flow_en.svg`, `cyber_60fps_flow_ru.svg`, `cyber_60fps_partitions_en.svg`, upgraded `cyber_60fps_partitions.svg`, `cyber_60fps_recovery_en.svg`, and `cyber_60fps_recovery_ru.svg`).
  * Unified user guides (`docs/en/` and `docs/ru/`) with top breadcrumb trails, language switcher badges, compatibility passport tables, explicit `<a id="...">` anchors, 9 standardized beginner-friendly sections, One-Click Copy Safe code blocks, and bottom Previous/Home/Next navigation bars.
  * Updated live GitHub repository description and indexed 20 SEO GitHub Topics (`tulip`, `redmi-note-6-pro`, `retrofit-dynamic-partitions`, `error-1`, `bootloop-fix`, etc.).

---

## [2.3.0] - 2026-12-07

### Added
* **Android 17 Verified Fix Pack ([`patches/tulip-a17-v11-fixes/`](patches/tulip-a17-v11-fixes/README.md)):**
  * Live-verified Lineage **IR AIDL SPI (`/dev/spidev7.1`)** drop-in templates ([`android.hardware.ir-service.lineage.xiaomi_sdm660.rc`](patches/tulip-a17-v11-fixes/android.hardware.ir-service.lineage.xiaomi_sdm660.rc) & [`android.hardware.consumerir.xml`](patches/tulip-a17-v11-fixes/android.hardware.consumerir.xml)), removing the `whyred` property lock and `disabled` flag.
  * Reference [`init.uclamp.tulip.rc`](patches/tulip-a17-v11-fixes/init.uclamp.tulip.rc) + guidance for moving `surfaceflinger` out of `0-3` LITTLE cores, enforcing `ro.surface_flinger.supports_background_blur=0`, dexpreopting `Launcher3`/`Aperture`/`Wallpaper` (`speed`), keeping `ro.dalvik.vm.enable_uffd_gc=false` without `MMAP_TRYLOCK`, fixing `0.cn.pool.ntp.org` in `gps.conf`, and fixing `0644` `build.prop` permissions.
* **`v9` Reference Architecture ([`patches/tulip-v9-reference/README.md`](patches/tulip-v9-reference/README.md)):** Isolated Layer 1–4 portability reference (DTB thermal trips, `expose.aux=0`, `PowerHAL`, Android 17 VINTF/BPF notes).
* **Head-to-Head A17 Audit (`VoltageOS v11` vs `Infinity X v4.3`):** Added [`docs/reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md`](docs/reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md) with `1.0x` vs `0.5x` UI frame-jank, 7-app RAM multitasking (`0` `lmkd` kills), 60s thermal stress (`58.8 °C`, `0%` throttling), full camera suite, and bug proofs.
* **`SouthWest-NG-0.23.0` Kernel `IKCONFIG` Audit ([`kernels/README.md`](kernels/README.md)):** Documented extracted `6,040`-line `.config` (`Clang 22.0.2`, `ThinLTO`, `PSI=y`, `UCLAMP=y`, `ZRAM lzo-rle`, `# CONFIG_DEBUG_FS is not set`, missing `MMAP_TRYLOCK`).
* **Diagnostic, Regression & Benchmark Suite (`scripts/`):** Added modular [`scripts/tulip_diag.ps1`](scripts/tulip_diag.ps1), [`scripts/tulip_regression_suite.ps1`](scripts/tulip_regression_suite.ps1), [`scripts/gates.json`](scripts/gates.json), and [`scripts/bench/`](scripts/bench/Run-TulipBenchmark.ps1) for repeatable UI/thermal/logcat checks and safe `boot.img` backup/rollback.

---

## [2.2.0] - 2026-12-05

### Added
* **Overclocked Kernels & 3-Way Comparison Table ([`kernels/`](kernels/README.md)):** Included the recommended daily **`2.2 GHz Perf-noroot`** image (`boot-sankernel-1.2.1-perf-noroot-2.2GHz-voltage-v7.img`, `18.6 MB` extracted from VoltageOS v7) alongside the universal AROMA ZIP (`SanKernel-sdm660-4.19-tulip-1.2.1-log-aroma.zip`), plus a verified benchmark comparison table (**Stock `SouthWest-NG` vs `2.45 GHz Perf-log` vs `2.2 GHz Perf-noroot`**).
* **Beginner-Friendly Porting (Manual DIY + Patched) & ROM Builder Guides (`v7` Quality):** Added [`docs/ru/PORTING_TO_V7_BEGINNER_GUIDE.md`](docs/ru/PORTING_TO_V7_BEGINNER_GUIDE.md), [`docs/en/PORTING_TO_V7_BEGINNER_GUIDE.md`](docs/en/PORTING_TO_V7_BEGINNER_GUIDE.md), [`docs/ru/ROM_BUILDER_SOURCE_GUIDE.md`](docs/ru/ROM_BUILDER_SOURCE_GUIDE.md), and [`docs/en/ROM_BUILDER_SOURCE_GUIDE.md`](docs/en/ROM_BUILDER_SOURCE_GUIDE.md) detailing step-by-step manual unpacking/editing (`sdat2img`, `magiskboot`, `powerhint_636.json`, `init.qcom.power.rc`, `thermal-engine.conf`, `0644` perms) as well as source-tree integration.
* **Ready Configs & Tree Templates (`patches/tulip-v7-baseline/`):** Included verified [`powerhint_636.json`](patches/tulip-v7-baseline/powerhint_636.json) (GPU OC `630 MHz` + `160 MHz` floor, no failing `core_ctl` node), [`init.qcom.power.tulip.snippet.rc`](patches/tulip-v7-baseline/init.qcom.power.tulip.snippet.rc) (`schedutil` `0/20000` + `mmcblk0` `mq-deadline` / `nr_requests 64` / `read_ahead_kb 512`), [`tulip_tree_properties.prop`](patches/tulip-v7-baseline/tulip_tree_properties.prop), [`thermal-engine-tulip.conf`](patches/tulip-v7-baseline/thermal-engine-tulip.conf), and [`clean_whyred_bloat.sh`](patches/tulip-v7-baseline/clean_whyred_bloat.sh).
* **Universal Post-ROM Recovery Patch `v2.2.0` (`tulip-post-rom-fix-patch.zip`):** Upgraded `patch_src/META-INF/com/google/android/update-binary` to also tune `schedutil` (`0/20000`), switch `mmcblk0` from `bfq/cfq` -> `mq-deadline` + `nr_requests 64` + `read_ahead_kb 512`, set `ro.soc.model=SDM636` & `dalvik.vm.usap_pool_enabled=true`, trigger `vendor.powerhal.config` at `on early-init`, and prune the 4 clean-boot `idmap2d`-crashing `whyred` product RROs.

### Fixed
* Fixed `$PSScriptRoot` default parameter evaluation bug in [`scripts/build_tulip_post_rom_patch.ps1`](scripts/build_tulip_post_rom_patch.ps1) and updated main `README.md` / `README_RU.md` navigation links.

---

## [2.1.0] - 2026-12-05

### Added
* **Bilingual Whyred-to-Tulip Porting & Fix Guide:** Added [`docs/en/WHYRED_TO_TULIP_PORTING_AND_PATCH.md`](docs/en/WHYRED_TO_TULIP_PORTING_AND_PATCH.md) and [`docs/ru/WHYRED_TO_TULIP_PORTING_AND_PATCH.md`](docs/ru/WHYRED_TO_TULIP_PORTING_AND_PATCH.md).
* **Experimental Post-ROM Recovery Patch Template (`patch_src/` + `scripts/build_tulip_post_rom_patch.ps1`):** Automates syncing `ro.build.version.security_patch` with `boot.img` `OS_PATCH_LEVEL` (offset `44..47`), fixing the PowerHAL `late-fs` vs `on boot` config race (`vendor.powerhal.config=powerhint_636.json`), disabling forced background blur on Adreno 509, switching `/sys/block/sda` -> `mmcblk0` in `init.qcom.power.rc`, and fixing `0600` -> `0644` `build.prop` permissions.
* **VoltageOS 6.0 (`tulip`) PORT v4 Engineering Diagnostics (`docs/reference/voltageos-v4/`):** Added [`DEVELOPER_REPORT.md`](docs/reference/voltageos-v4/DEVELOPER_REPORT.md), [`BUGS.md`](docs/reference/voltageos-v4/BUGS.md), [`CHANGES.md`](docs/reference/voltageos-v4/CHANGES.md), and [`RECOMMENDED_FIXES.md`](docs/reference/voltageos-v4/RECOMMENDED_FIXES.md) verified on physical Redmi Note 6 Pro hardware.

### Changed
* Updated `README.md` and `README_RU.md` release badges, repository structure, and navigation index for `v2.1.0`.

---

## [2.0.0] - 2026-11-20

### Added
* Full bilingual documentation architecture: dedicated `docs/ru/` and `docs/en/` directories with 10 structured guides each.
* Visual storage architecture diagrams and error troubleshooting workflows (`docs/diagrams/architecture.md`).
* Official signed USB drivers (`drivers/xiaomi_usb_driver` and `drivers/google_usb_driver`) with a 1-click installer (`drivers/install_drivers.cmd`).
* Strict CRC32 archive integrity testing (`testzip()`) in `scripts/patch_tulip_dynamic_rom.py`.
* Safety verification in `patch_tulip_dynamic_rom.py` ensuring byte substitution only modifies `cust` block device entries.

### Changed
* Redesigned root `README.md` to professional 2026 open-source standards with clear scope limitations and capability tables.
* Re-organized reference telemetry dumps, baseline benchmarks, and technical reports into `docs/reference/`.

### Fixed
* Corrected PowerShell string interpolation syntax issues in `optimize_android17.ps1` and `restore_android17.ps1` for Windows PowerShell 5.1 compatibility.
* Corrected technical conflation between recovery partition wipes and physical GPT block device checks.
