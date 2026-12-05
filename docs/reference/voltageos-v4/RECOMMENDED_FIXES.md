# Recommended Fixes for VoltageOS 6.0 (`tulip` SDM636) Developers

Actionable, prioritized engineering fixes based on confirmed root causes in **VoltageOS v4 (`VoltageOS-6.0-tulip-PORT-v4.zip`)**.

---

## Priority 1 — Immediate Fixes (Performance, UX, Security & Packaging)

### 1. Fix PowerHAL `powerhint_636.json` Loading Race (Fixes UI Jank & Wrong GPU Clock Floor)
**Why:** `vendor.power-hal-aidl` starts at `on late-fs` (`ro.boottime.vendor.power-hal-aidl = 9.25s`), before `/vendor/etc/init/hw/init.device.rc` sets `vendor.powerhal.config = "powerhint_636.json"` at `on boot` (~15s). As a result, `libperfmgr` always falls back to SDM660 `/vendor/etc/powerhint.json`, locking GPU `min_freq` at `266 MHz`, writing non-existent `465`/`647 MHz` GPU clocks for `EXPENSIVE_RENDERING`, and skipping `UClampTopAppBoost`, `SchedBoost`, `BigCoreCtlMinCpus`, `CPUBWMinFreq`, and `GPUMinClockMhz`.

**Option A (Recommended — in `device/xiaomi/tulip` or `vendor.prop`):**
Set the property before `late-fs` via `PRODUCT_VENDOR_PROPERTIES` (`vendor/build.prop`):
```makefile
PRODUCT_VENDOR_PROPERTIES += \
    vendor.powerhal.config=powerhint_636.json
```
And/or move the `setprop` in `/vendor/etc/init/hw/init.device.rc` from `on boot` to `on early-init` (or `on init`):
```rc
on init
    setprop vendor.powerhal.config powerhint_636.json
```
*(Verification check after next build: `adb shell dumpsys android.hardware.power.IPower/default` MUST list `UClampTopAppBoost`, `SchedBoost`, `BigCoreCtlMinCpus`, `CPUBWMinFreq`, and `GPUMinClockMhz` under `Begin perfmgr nodes`.)*

### 2. Restore Default Background Blur Off on SDM636 (`Adreno 509`)
**Why:** Even though `/system/build.prop` line 118 sets `ro.surface_flinger.blur_disabled_by_default=true`, lines 198-200 override it (`ro.custom.blur.enable=true`, `persist.sysui.disableBlur=false`), forcing `KawaseDualFilterV2` SurfaceFlinger blurs on Adreno 509 and contributing to 46–57% SystemUI jank (`95th percentile: 105ms` vs `61ms` with blur disabled).

In `tulip` `system.prop` / product configuration:
```prop
ro.surface_flinger.supports_background_blur=0
ro.surface_flinger.blur_disabled_by_default=true
ro.custom.blur.enable=false
persist.sysui.disableBlur=true
```

### 3. Add a Preinstalled Camera Application
**Why:** `/vendor/overlay/Aperture__infinity_bouquet__auto_generated_rro_vendor.apk` and all 6 Camera HAL devices (`device@1.1/internal/0..5`) are present, yet no camera app (`org.lineageos.aperture` or `Camera2` / `MiuiCamera`) is installed.
```makefile
PRODUCT_PACKAGES += \
    Aperture
```
*(Also restore `vendor.camera.aux.packagelist=org.lineageos.aperture,com.android.camera` if auxiliary sensors `2..5` are intended for third-party/GCam use.)*

### 4. Fix `0600` File Permissions on `build.prop` & Clean Release Props
**Why:** Repacked `/system/build.prop`, `/product/etc/build.prop`, `/system_ext/etc/build.prop` (and `/vendor/build.prop`) have mode `0600` (`-rw-------`), causing `Permission denied` for non-root UIDs, and `userdebug` ADB bypass flags (`ro.debuggable=1`, `ro.adb.secure=0`, `persist.sys.usb.config=adb`) are currently baked in.
- **If repacking ext4 images manually:** preserve `0644` permissions (`chmod 0644` + SELinux context `u:object_r:system_file:s0` / `u:object_r:vendor_file:s0`) rather than overwriting with `umask 077`.
- **When releasing production/user builds:** remove `ro.adb.secure=0` and keep `ro.debuggable=0` (`user` build) unless explicitly shipping a debug test build.

---

## Priority 2 — Hardware, HAL & Vendor Tree Fixes

### 5. Implement/Declare `android.hardware.thermal` AIDL or HIDL 2.0 HAL
**Why:** Both `ThermalManagerService` (`system_server`) and `powerhal-libperfmgr` fail thermal listener setup (`Thermal HAL service not declared` — 13 errors/boot).
- Add `android.hardware.thermal-service.pixel` (or Lineage/QTI thermal AIDL/2.0 HAL) to `PRODUCT_PACKAGES`, add its VINTF fragment under `vendor/etc/vintf/manifest/`, and supply a `thermal_info_config_tulip.json` mapping `quiet-therm-adc`, `xo-therm-adc`, and `cpu-1-3-usr` sensors + cooling devices.

### 6. Fix `init.qcom.power.rc` eMMC Block Tuning (`sda` -> `mmcblk0`) & Dead `lpm_levels` Write
**Why:** Redmi Note 6 Pro uses **eMMC (`/sys/block/mmcblk0`)**, not UFS (`/sys/block/sda`). All `on init` / `on property:sys.boot_completed=1` writes to `/sys/block/sda/queue/*` silently fail, and `/sys/module/lpm_levels/parameters/sleep_disabled` does not exist.
```rc
# Replace /sys/block/sda/queue/* with /sys/block/mmcblk0/queue/*
on property:sys.boot_completed=1
    write /sys/block/mmcblk0/queue/nr_requests 128
    write /sys/block/mmcblk0/queue/iostats 1
    write /sys/block/mmcblk0/queue/scheduler bfq
```
- Remove `write /sys/module/lpm_levels/parameters/sleep_disabled 1` (and remove dead `lpm_levels.sleep_disabled=1` from `BoardConfig` kernel cmdline if unused by 4.19 `cpuidle`).

### 7. Fix Vibrator HAL Frequency Profile (`NaN` Errors)
**Why:** `vendor.qti.hardware.vibrator.service` returns `resonantFrequencyHz=NaN`, causing 8 `E VibratorInfo: Invalid frequency profile received from HAL` errors per boot.
- Either guard/omit unsupported resonant frequency capability reporting in the QTI vibrator HAL AIDL wrapper, or switch to standard Lineage/Xiaomi SDM660 AIDL `vibrator` HAL matching `qti-haptics`.

### 8. Add `IUsbGadget` HAL (or Align `usb@1.3-service`)
**Why:** `UsbDeviceManager` logs `usb gadget hidl hal service not found` and `Failed to open control for mtp/ptp` on every boot because `android.hardware.usb@1.3-service.basic` provides `IUsb` without `IUsbGadget`.
- Bundle `android.hardware.usb.gadget` (QTI or Lineage basic configfs gadget AIDL/HIDL HAL) matching Android 17 expectations.

### 9. Clean Mixed `bouquet` / `whyred` Vendor Blobs & Audio Configs
1. **Camera blobs:** Remove unused `libchromatix_whyred_*` libraries from `/vendor/lib` (`vendor` is currently at `678M / 680M`, **100% full** with `0` free bytes!). Reclaiming `whyred` chromatix libs frees critical `/vendor` headroom.
2. **Device identity:** Set `ro.product.vendor.device=tulip` (or conditional `odm`/SKU props matching `ro.boot.bouquet_device=tulip`) and fix `vendor.usb.product_string` (`Redmi Note 6 Pro` instead of `Bouquet`).
3. **Audio HAL XMLs:** Remove unmapped QTI `SND_DEVICE_IN_*` names from `audio_platform_info.xml` (41 `platform_info` errors + 39 `msm8974_platform` errors) and fix `-1..-1` index ranges in `audio_policy_volumes.xml` (33 `APM_AudioPolicyManager` errors).

---

## Priority 3 — Kernel (`4.19.325`) & SELinux Policy Fixes

### 10. Fix `tulip` Fuel Gauge / Battery Data Profile in Kernel DTS
**Why:** Kernel currently matches `itech_b00826lf_3000mah_ver1660_jan10th2017` instead of a 4000mAh `tulip` profile, and `/sys/class/power_supply/bms/charge_full` & `charge_full_design` report `0`.
- Audit `arch/arm64/boot/dts/qcom/tulip/` (or `xiaomi/sdm636-tulip`) `qcom,battery-data` (`batt-id-kohm` ranges) so the actual 4000mAh battery profiles (`coslight` / `sunwoda` / `scud` `tulip` cells) bind cleanly and populate `charge_full`.

### 11. Backport ARM64 eBPF Atomic Opcodes to `4.19` Kernel
**Why:** `ro.bpf.kver_override=5.10.239` triggers `bpf_jit : unknown atomic op code f1` (`dmesg`) and `NetlinkUtils: error{-2}` (`28x` in Boot #2) when Android 17 loads newer eBPF networking programs.
- Backport the ARM64 eBPF `BPF_ATOMIC` / `BPF_CMPXCHG` / `BPF_FETCH` JIT patches (`arch/arm64/net/bpf_jit_comp.c`) from Linux 5.10+ / android12-4.19-lts, and enable `CONFIG_TASK_PROFILES` / `CONFIG_CPUSETS` / `CONFIG_CPU_FREQ_TIMES` (`CONFIG_PROC_UID_CPUTIME` / `/proc/self/time_in_state` if supported by 4.19 scheduler patches) to eliminate `KernelCpuThreadReader` exceptions.

### 12. Audit & Fix Kernel Thermal-Zone Bindings & Disable Unused SLPI Probe
- Fix `-22` invalid binding args on `thermal_zone20` (`quiet-therm-step` -> `thermal-cpufreq-4`) and `thermal_zone26`/`27` (`mpm-lowf`/`camera-lowf` -> `thermal-devfreq-0`) in DTS.
- Disable unused SLPI subsystem load trigger (`slpi_load_fw: SLPI image loading failed`) on `tulip` (sensors operate cleanly via ADSP).

### 13. Resolve SELinux Enforcing AVC Denials (59–69 denials/boot)
- Add targeted sepolicy rules (without `neverallow` violations) for:
  - `vendor_init` property sets (`vendor_cgroup_follow_prop`, etc. — move non-vendor `ro.min.fling_velocity` / `ro.sys.fw.bg_apps_limit` out of vendor `.rc` files into `/system` or `/product` props!).
  - `wcnss_service` (`cnss-daemon`) reading needed vendor Wi-Fi props instead of `default_prop` / raw `property_service` socket.
  - `system_server` read permission for `sysfs_livedisplay_tuneable` (`cabc`) if LiveDisplay CABC is used, and `system_app` for `sysfs_graphics` if XiaomiParts/Settings uses it.
  - Proper `logdump` / `tmpfs:lnk_file` rule or avoid `ueventd` symlink read denial.
