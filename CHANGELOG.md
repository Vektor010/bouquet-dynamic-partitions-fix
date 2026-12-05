# Project Changelog

All notable technical updates to this toolkit are documented in this file.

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
