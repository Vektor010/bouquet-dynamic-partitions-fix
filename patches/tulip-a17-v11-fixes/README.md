# Android 17 (`bouquet` -> `tulip`) Verified Fix Pack (`v11` / Infinity X `v4.3` Findings)

This folder contains live-verified fixes and configuration templates discovered during physical hardware testing of **VoltageOS v11 (`SanKernel 1.2.1`)** and **Project Infinity X v4.3 (`SouthWest-NG-0.23.0`, Dec 7, 2026)** on **Xiaomi Redmi Note 6 Pro (`tulip`)**.

---

## 1. Enable Hardware IR Blaster on `tulip` (`/dev/spidev7.1`)

- **Problem:** Unified `bouquet` ROMs ship `/vendor/bin/hw/android.hardware.ir-service.lineage.xiaomi_sdm660` and `/vendor/lib64/hw/consumerir.spi.sdm660.so`, and the kernel already exposes `/dev/spidev7.1` (`crw-rw---- 1 system system`). However, on `tulip` (`ro.boot.bouquet_device=tulip`), two things disable IR completely:
  1. `vendor/etc/init/android.hardware.ir-service.lineage.xiaomi_sdm660.rc` gates `chown` behind `property:ro.boot.bouquet_device=whyred` and keeps `disabled` on `service vendor.ir-default`.
  2. `vendor/etc/permissions/android.hardware.consumerir.xml` ships an empty `<permissions />` stub instead of `<feature name="android.hardware.consumerir" />`.
- **Live Verification on `tulip`:**
  - Starting `vendor.ir-default` registers `android.hardware.ir.IConsumerIr/default: found` with `0` SELinux AVC denials, and `ConsumerIr` logs `Using SPI device /dev/spidev7.1`.
- **Drop-In Files Included:**
  - [`android.hardware.ir-service.lineage.xiaomi_sdm660.rc`](android.hardware.ir-service.lineage.xiaomi_sdm660.rc)
  - [`android.hardware.consumerir.xml`](android.hardware.consumerir.xml)

---

## 2. Fix `SystemUI` / `PowerHub` UI Jank (`init.uclamp.rc` + `surfaceflinger`)

- **Problem:** Both `VoltageOS v11` (`12.25%` Shade jank) and `Infinity X v4.3` (`13.45–16.56%` Shade jank) pin `surfaceflinger` inside `cpuset:/system-background` (`cpus=0-3` LITTLE cores only) and `cpu:/foreground` (`uclamp.min=0`, `latency_sensitive=0`).
- **Fix:**
  1. Move `surfaceflinger` out of `0-3` (`0-3,4-5` or `top-app`).
  2. Use [`init.uclamp.tulip.rc`](init.uclamp.tulip.rc) to uncap `foreground` / `foreground_window` / `system` / `system-background` (`uclamp.max max`, `min 10` on foreground UI groups, `latency_sensitive 1`).
  3. Ensure `cameraserver` / HAL processes can write `0` to `/dev/cpuctl/top-app/cpu.uclamp.min` and `foreground/cpu.uclamp.min` cleanly without `libprocessgroup: Permission denied`.

---

## 3. `PRODUCT_DEXPREOPT_SPEED_APPS`, Blur, `gps.conf`, `UFFD GC` & Build Hygiene

| Item | Verified Symptom | Recommended Fix |
| :--- | :--- | :--- |
| **Preopt (`verify` vs `speed`)** | Leaving `Launcher3QuickStep`, `Aperture`, `Wallpaper` at `verify` degraded `Launcher3` jank from `0–0.98%` (`VoltageOS v11`) to `7.74–12.24%` (`Infinity X v4.3`), and slowed `Settings` cold launch from `580.6 ms` to `909–945 ms`. | Add `Launcher3QuickStep`, `SystemUI`, `Settings`, `Aperture`, and `ThemePicker` / `Wallpaper` to `PRODUCT_DEXPREOPT_SPEED_APPS`. |
| **Background Blur (`Adreno 509`)** | Setting `persist.sys.sf.disable_blurs=1` while leaving `ro.surface_flinger.supports_background_blur=1` caused `376x` `ResourcesCompat` / `WallpaperBlurView` errors in `Settings` & `InfinitySuite`. | Explicitly set `ro.surface_flinger.supports_background_blur=0` alongside `ro.sf.blurs_are_expensive=1` and `ro.launcher.blur.appLaunch=0`. |
| **`UFFD GC` (`MMAP_TRYLOCK`)** | Neither `SanKernel 1.2.1` nor `SouthWest-NG-0.23.0` (`4.19.325`) supports `MMAP_TRYLOCK` in `userfaultfd` (`artd: MMAP_TRYLOCK is not supported in uffd`). | Keep `ro.dalvik.vm.enable_uffd_gc=false` unless the `4.19` kernel explicitly cherry-picks `ANDROID: userfaultfd: add MMAP_TRYLOCK` commits. |
| **Default Thermal Config** | `/vendor/etc/thermal-engine.conf` often ships as an empty `84`-byte placeholder stub. | Populate `/vendor/etc/thermal-engine.conf` with [`../tulip-v7-baseline/thermal-engine-tulip.conf`](../tulip-v7-baseline/thermal-engine-tulip.conf). |
| **`gps.conf` NTP Pool** | `/vendor/etc/gps.conf` includes `NTP_SERVER_3=0.cn.pool.ntp.org`, triggering `LocSvc_xtra2` DNS failures outside China. | Replace `0.cn.pool.ntp.org` with `pool.ntp.org` / `0.pool.ntp.org`. |
| **`powerhint.json`** | `libperfmgr` warns `Device does not support 'PreferIdleSet' task profile` and `Slow writing to kgsl-3d0/devfreq/min_freq (72 ms)`. | Remove unsupported `PreferIdleSet` hints from `powerhint.json`. |
| **File Permissions** | `/system/build.prop` & `/product/etc/build.prop` shipped with mode `0600`. | Enforce `0644` permissions on all `build.prop` files. |
