[🏠 Home](../../README.md) › **Guides Index**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](README.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](../ru/README.md)

# 📚 Documentation Index (English) — `bouquet-dynamic-partitions-fix`

Complete beginner-to-developer documentation hub for fixing **`Error 1: Block device cust size is too small`** and **F2FS Recovery Bootloops** on **Xiaomi Redmi Note 6 Pro (`tulip`)**.

![Divider](../../assets/branding/cyber_60fps_divider.svg)

---

<a id="recommended"></a>
## 🚀 Recommended Path for Beginners

| Step | Guide | What You Will Do |
| :---: | :--- | :--- |
| **1** | **[Getting Started Guide](GETTING_STARTED.md)** | Understand ADB, Fastboot, GPT, Retrofit Dynamic Partitions, F2FS, and the full roadmap |
| **2** | **[Backup & Restore Guide](BACKUP_AND_RESTORE.md)** | Back up `EFS`, `Persist`, `Modem`, and `Boot` onto MicroSD/USB-OTG + learn MiFlash `clean all` rollback |
| **3** | **[Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md)** | Fix `Error 1` on any Android `15/16/17` ROM ZIP with built-in Windows PowerShell (`.NET`) or Python |
| **4** | **[Recovery Installation & F2FS Guide](RECOVERY_INSTALLATION.md)** | Flash OrangeFox `R11.1` / TWRP, install your patched ZIP, switch `Data`/`Cache` to **F2FS**, and `Format Data` |
| **5** | **[GSI Installation Guide (Beginner)](GSI_INSTALLATION.md)** | Install ARM64 `A/B` GSI `.img` files via OrangeFox (`Install Image`) or `fastbootd` with safe Windows driver steps |

---

<a id="reference"></a>
## 🧩 Reference, Compatibility & Troubleshooting

| Guide | Purpose |
| :--- | :--- |
| **[Device Compatibility](DEVICE_COMPATIBILITY.md)** | Hardware-verified `tulip` ROMs (`VoltageOS 6.0`, `Infinity-X v4.2/v4.3`) vs pattern-compatible `SDM636` builds |
| **[Errors & Solutions](ERRORS_AND_SOLUTIONS.md)** | Diagnostic fixes for Errors `1–6` (`cust` size, `0PLA` SHA-256, F2FS bootloop, `R12` splash hang, `.bat` admin rights) |
| **[Partitions Explained](PARTITIONS_EXPLAINED.md)** | Why `tulip` (`871,366,656` B) vs `whyred` (`872,415,232` B) triggers `Error 1` & why wiping `Cust` never helps |
| **[Manual Binary Patch Guide](MANUAL_PATCH_GUIDE.md)** | Edit `00 00 00 34 00 00 00 00` ➔ `00 00 F0 33 00 00 00 00` in HxD + recompute `0PLA` SHA-256 hashes |
| **[Fastboot Cheat Sheet](FASTBOOT_CHEAT_SHEET.md)** | Safe Fastboot commands, `ARB 4` warnings, EDL mode, and AMD Ryzen USB `2.0` troubleshooting |
| **[FAQ](FAQ.md)** | Answers on data loss, monthly updates, `R11.1` `FBE` `/data`, Magisk/KernelSU, and safety |
| **[Architecture Diagrams (60fps SVG)](../diagrams/architecture.md)** | Animated `60fps` Dark Cyber-Obsidian SVG architecture & diagnostic flows |

---

<a id="dev"></a>
## 🔧 Developer Reports, Patches & Kernel Engineering

| Document | Scope |
| :--- | :--- |
| **[VoltageOS v11 vs Infinity X v4.3 Report](../reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md)** | Deep runtime comparison, `IKCONFIG`, GPU/CPU/ZRAM/binder telemetry, and UI/thermal audits |
| **[Tulip A17 v11 Overlay & IR Fixes](../../patches/tulip-a17-v11-fixes/README.md)** | ConsumerIR (`HAL` / permission XML) + `init.uclamp.tulip.rc` overlay fixes |
| **[Kernel Comparison (`SanKernel 1.2.1` vs `SouthWest-NG-0.23.0`)](../../kernels/README.md)** | Verified `4.19` kernel benchmarks, clock ceilings, and `IKCONFIG` comparison |
| **[Kernel Dev Improvements (`KERNEL_IMPROVEMENTS_FOR_DEV.md`)](../../kernels/KERNEL_IMPROVEMENTS_FOR_DEV.md)** | Concrete kernel config recommendations for `SDM636` Android `16/17` maintainers |
| **[Tulip v9 Reference (`patches/tulip-v9-reference`)](../../patches/tulip-v9-reference/README.md)** | Upstream ROM maintainer fix pack (`powerhint_636.json`, `thermal-engine.conf`, props) |
| **[Tulip v7 Baseline (`patches/tulip-v7-baseline`)](../../patches/tulip-v7-baseline/README.md)** | Baseline `SDM636` device-tree reference patches |
| **[Optimization Report](../reference/optimization_report.md)** | Post-flash `optimize_android17.ps1` verification report |
| **[Driver Installation (`drivers/README.md`)](../../drivers/README.md)** | Qualcomm/Xiaomi Fastboot/ADB Windows driver setup (`install_drivers.cmd`) |

---

[🏠 Home](../../README.md) | ➡️ **Start:** [Getting Started Guide](GETTING_STARTED.md)
