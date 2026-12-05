# Project Changelog

All notable technical updates to this toolkit are documented in this file.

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
