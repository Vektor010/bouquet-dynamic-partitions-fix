# Android 17 Hardware Benchmark: VoltageOS v11 (`SanKernel 1.2.1`) vs Infinity X v4.3 (`SouthWest-NG-0.23.0`)

Verified on physical **Xiaomi Redmi Note 6 Pro (`tulip`)** (`4 GB` RAM, Adreno 509, Android `17` SDK `37.0`, `CP2A.260605.016`, clean F2FS flash).

---

## 1. Head-to-Head Comparison

| Metric / Subsystem | VoltageOS v11 (`SanKernel 1.2.1`) | Infinity X v4.3 (`SouthWest-NG-0.23.0`, 2026-12-07 Vanilla) | Winner / Notes |
| :--- | :---: | :---: | :--- |
| **`Settings` Cold Launch** | **`580.6 ms`** | `909–945 ms` (`1.0x`), `909–925 ms` (`0.5x`) | **VoltageOS v11** (`~1.6x` faster) |
| **`Launcher3` Frame Jank** | **`0–0.98%`** | `7.74%` (`1.0x`), `8.24%` (`0.5x`), `12.24%` (RAM load) | **VoltageOS v11** (`Launcher3` at `verify` in InfX) |
| **`SystemUI` Shade Jank** | `12.25%` | `13.45%` (`1.0x`), `16.56%` (`0.5x`), `6.02%` (RAM load) | Tie (`surfaceflinger` on `0-3` in both) |
| **`ShadeOverAperture` Jank** | `69.32%` | **`14.36%` (`1.0x`) / `20.13%` (`0.5x`)** | **Infinity X / SouthWest-NG** (major win) |
| **Preopt (`speed` apps)** | `SystemUI`, `Launcher3`, `Settings`, Camera | `SystemUI`, `Settings` only (`7/9` core apps at `verify`) | **VoltageOS v11** |
| **Built-In Root (`KernelSU`)** | ✅ Included (`BakaSU` / `4.2.0-rc3`) | ❌ Not built in | **VoltageOS v11** |
| **RAM Multitasking (7 Apps)** | — | `1,697 MB` -> `1,100 MB` free, **`0` `lmkd` kills**, HOT switch `202–228 ms` | 🟢 PASS on `4 GB` RAM |
| **60s CPU Thermal Stress** | `<= 77.1 °C` (passive DTB cap) | `38.2 °C -> 58.8 °C` peak, **`0%` CPU throttling** | 🟢 PASS |
| **Camera (`Aperture`)** | `0/10` controlled photo/video passes | Rear `3/3` (`17M`), Flash, Front (`s5k3T1`), Video (`8.5M .mp4`) OK; close errors in `dmesg` | Functional (`0` crashes) |
| **IR Blaster (`/dev/spidev7.1`)** | Works manually when `vendor.ir-default` started | 🔴 Disabled by default (`whyred` `.rc` gate + empty `consumerir.xml`) | Requires 2-file `tulip` fix |
| **`UFFD GC` (`MMAP_TRYLOCK`)** | `enable_uffd_gc=false` (`CollectorTypeCC`) | `enable_uffd_gc=true`, **but** `artd` logs `MMAP_TRYLOCK` unsupported | Keep `false` until kernel patched |

---

## 2. `SouthWest-NG-0.23.0` (`4.19.325`) Kernel `.config` Audit (`IKCONFIG` from `boot.img`)

- **Compiler:** Android Clang `22.0.2` (`+pgo +bolt +lto +mlgo`), `CONFIG_THINLTO=y`, `CONFIG_CC_OPTIMIZE_FOR_PERFORMANCE=y`, `CONFIG_PREEMPT=y`.
- **Scheduler / Memory:** `CONFIG_UCLAMP_TASK=y`, `CONFIG_UCLAMP_TASK_GROUP=y` (`20` buckets), `CONFIG_PSI=y`, `CONFIG_CPU_FREQ_GOV_SCHEDUTIL=y`, `CONFIG_ZRAM=y` (`lzo-rle` + `ZRAM_WRITEBACK=y`).
- **Missing / Limitations:**
  - `CONFIG_USERFAULTFD=y` enabled, **but** Android `MMAP_TRYLOCK` / `MREMAP_DONTUNMAP` patches are absent.
  - `# CONFIG_DEBUG_FS is not set` (`/sys/kernel/debug/wakeup_sources` and `rpm_stats` unavailable).
  - `CONFIG_HZ=100`; `policy4` Big-cluster floor `1,113.6 MHz` (`94.6%` idle residency).
  - `52` DTBs bundled (`nt36672a` panel & `SPI_QUP=y` present).

---

## 3. Verified Bugs & Root Causes Observed on Infinity X v4.3 (`07/12`)

1. 🔴 **IR Blaster Dead Out-of-Box:** `/dev/spidev7.1` present, `vendor.ir-default` gated on `whyred` + `disabled`, empty `100`-byte `android.hardware.consumerir.xml`.
2. 🔴 **`84`-Byte Empty `thermal-engine.conf`:** Default thermal fallback config is an empty comment stub.
3. 🟡 **`surfaceflinger` on `0-3` + `7/9` Core Apps at `verify`:** `Launcher3QuickStep`, `Aperture`, `Wallpaper`, `DocumentsUI`, `DeskClock`, `Contacts`, `Calculator2` lack `speed` preopt; `cameraserver` logs `libprocessgroup: Failed to write '0' to /dev/cpuctl/top-app/cpu.uclamp.min: Permission denied`.
4. 🟡 **Conflicting Blur Props & Resource Spam:** `ro.surface_flinger.supports_background_blur=1` despite `disable_blurs=1` -> `376x` `ResourcesCompat` / `WallpaperBlurView` errors in `Settings`/`InfinitySuite`; `CustomizationPickerActivity` (`2427 ms` cold) logs `0xffffffff` (`10x`).
5. 🟡 **Camera Close & HAL Warnings:** `msm_actuator_park_lens: Failed to park lens`, `msm_camera_config_single_vreg can't disable cam_vaf`, `msm_camera_power_down: seq_val:3 > num_vreg: 3`, `CAM_STREAM_TYPE_DEPTH not set`, `QCamera cacheOpsInternal`.
6. 🟡 **`gps.conf`, BPF, Audio & Build Hygiene:** `NTP_SERVER_3=0.cn.pool.ntp.org` causes `LocSvc_xtra2` DNS failures; `system_server` logs `27x` missing `/sys/fs/bpf/dmabuf/prog_dmabufIter_iter_dmabuf`; Audio HAL logs `INT4_MI2S_RX Format`; `/system/build.prop` and `/product/etc/build.prop` are `0600`; `/vendor` is `100%` full.
7. ⚪ **Not Tested (`[NOT RUN]`):** Unplugged `8–12h` overnight Doze drain, voice calls / mobile data throughput, and live GPS outdoor TTFF.
