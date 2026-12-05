# Confirmed Bugs & Issues — VoltageOS 6.0 PORT v4 (`tulip`)

Device tested: **Xiaomi Redmi Note 6 Pro (`tulip`, Snapdragon 636, 4 GB RAM)**  
Build tested: `VoltageOS-6.0-tulip-PORT-v4.zip` (`SHA256: A48874C4...`)

---

## BUG-01: PowerHAL Loads Wrong SDM660 `powerhint.json` Instead of `powerhint_636.json` (Init Ordering Race)
- **Exact error message:**
  - `12-04 22:58:34.021   754   754 I powerhal-libperfmgr: Power oost DISPLAY_UPDATE_IMMINENT isBoostSupported: 0`
  - `12-04 22:58:34.920   754  3199 W libperfmgr: Slow writing to file: '/sys/class/kgsl/kgsl-3d0/devfreq/min_freq' with value: '266000000' took: 24 ms`
  - Live `dumpsys android.hardware.power.IPower/default`: exposes ONLY the 14 nodes of `/vendor/etc/powerhint.json` (`GPUMaxFreq=647000000/465000000`, `GPUMinFreq=.../266000000`, missing `GPUMinClockMhz`, `UClampTopAppBoost`, `SchedBoost`, `BigCoreCtlMinCpus`, `CPUBWMinFreq`, and reporting `GPUIdleTimer Current Value = 70`).
- **Component or subsystem:** `android.hardware.power-service.lineage-libperfmgr` / `/vendor/etc/init/hw/init.device.rc` / `vendor/etc/powerhint*.json`
- **Log source and timestamp:** [`v4_powerhal_full_dumpsys.txt`](v4_powerhal_full_dumpsys.txt), [`v4_vendor_power_thermal_details.txt`](v4_vendor_power_thermal_details.txt), [`logcat_v4_boot1_all.txt`](logcat_v4_boot1_all.txt) (`12-04 22:58:31.157` - `22:58:34.920`)
- **Reproduction steps:** Boot normally and run `adb shell dumpsys android.hardware.power.IPower/default` and `adb shell getprop ro.boottime.vendor.power-hal-aidl`.
- **Severity:** **High**
- **Suspected cause (PROVEN):** `android.hardware.power-service.lineage.rc` starts `vendor.power-hal-aidl` at **`on late-fs`** (`ro.boottime.vendor.power-hal-aidl = 9246889006` ns = ~9.25s), whereas `/vendor/etc/init/hw/init.device.rc` sets `setprop vendor.powerhal.config "powerhint_636.json"` only in **`on boot`** (~15s). When PowerHAL starts, `vendor.powerhal.config` is unset, so it falls back to `/vendor/etc/powerhint.json` (SDM660 config).
- **Evidence:** All 5 SDM636-specific nodes (`UClampTopAppBoost`, `SchedBoost`, `BigCoreCtlMinCpus`, `CPUBWMinFreq`, `GPUMinClockMhz`) exist and are readable/writable on the system (`v4_sysfs_overlay_validation.txt`), yet NONE of them appear in `dumpsys android.hardware.power.IPower/default`. GPU min frequency is locked at `266000000` Hz (instead of SDM636 idle `160000000` Hz), and `EXPENSIVE_RENDERING` writes invalid Adreno 512 frequencies (`465000000`/`647000000`) unsupported by Adreno 509 (`430000000 370000000 266000000 160000000`). SystemUI drops **46.15%–57.14%** of frames (`50th percentile: 32–40 ms`, `95th: 105 ms`).
- **Recommended fix:** Set `vendor.powerhal.config=powerhint_636.json` in `PRODUCT_VENDOR_PROPERTIES` (`/vendor/build.prop`) or in `on early-init` / `on init` before `late-fs`.

---

## BUG-02: Missing `Thermal HAL` Service (`IThermal`) Causing PowerHAL Listener Failure
- **Exact error message:**
  - `12-04 22:58:34.888   754   762 E powerhal-libperfmgr: Thermal HAL service not declared`
  - `12-04 22:58:34.888   754   762 E powerhal-libperfmgr: Failed to initialize the thermal state listener!`
  - `12-04 22:58:30.214  1670  1670 E ThermalManagerService$ThermalHalWrapper: Thermal HAL 2.0 service not connected.`
  - `12-04 22:58:30.216  1670  1670 E ThermalManagerService$ThermalHalWrapper: Thermal HAL 1.1 service not connected.`
  - `12-04 22:58:30.217  1670  1670 E ThermalManagerService$ThermalHalWrapper: Thermal HAL 1.0 service not connected.`
  - `12-04 22:58:30.217  1670  1670 W ThermalManagerService: No Thermal HAL service on this device`
- **Component or subsystem:** `android.hardware.thermal` HAL / VINTF manifest / PowerHAL / Framework `ThermalManagerService`
- **Log source and timestamp:** [`logcat_v4_boot1_all.txt`](logcat_v4_boot1_all.txt) (`12-04 22:58:30.214`, `22:58:34.888`), [`v4_vendor_power_thermal_details.txt`](v4_vendor_power_thermal_details.txt)
- **Reproduction steps:** Boot device and run `adb shell service check android.hardware.thermal.IThermal/default` and `adb shell lshal | grep thermal`.
- **Severity:** **High**
- **Suspected cause (PROVEN):** No `android.hardware.thermal` AIDL or HIDL binary or VINTF manifest XML is included in `/vendor/bin/hw/` or `/vendor/etc/vintf/manifest/`.
- **Evidence:** `service check android.hardware.thermal.IThermal/default` returns `not found`; `vendor/etc/vintf/manifest/` contains 0 thermal XMLs; `ThermalManagerService` and `powerhal-libperfmgr` both fail initialization on every boot (13 log occurrences confirmed across Boot #1 and Boot #2).
- **Recommended fix:** Add Pixel/Lineage AIDL Thermal HAL (`android.hardware.thermal-service.pixel` or QTI thermal HAL 2.0/AIDL) + `thermal_info_config.json` tailored to `tulip` thermal zones (`xo-therm-adc`, `quiet-therm-adc`, `cpu-1-3-usr`).

---

## BUG-03: No Preinstalled Camera Application (Orphaned Aperture Overlay)
- **Exact error message:** None in logcat (`pm list packages` shows `com.android.cameraextensions` and `org.lineageos.aperture.auto_generated_rro_vendor__`, while no launchable camera APK exists).
- **Component or subsystem:** Preinstalled system/product apps (`/product`, `/system`, `/system_ext`, `/vendor/overlay`)
- **Log source and timestamp:** [`v4_system_packages.txt`](v4_system_packages.txt), [`v4_camera_apk_and_blur_delta.txt`](v4_camera_apk_and_blur_delta.txt)
- **Reproduction steps:** Flash unmodified v4, inspect Launcher or run `adb shell pm list packages | grep -iE "camera|aperture|snap"`.
- **Severity:** **High**
- **Suspected cause (PROVEN):** Camera HAL exposes 6 logical/physical camera devices (`device@1.1/internal/0..5`) and `/vendor/overlay/Aperture__infinity_bouquet__auto_generated_rro_vendor.apk` is built and installed, but `Aperture` (or another Camera app) was omitted from `PRODUCT_PACKAGES` or stripped from `/product`/`/system_ext` when building/repacking the ROM, along with `ro.com.google.lens.oem_camera_package` and `vendor.camera.aux.packagelist` being removed from `build.prop`.
- **Evidence:** Recursive APK search across `/system`, `/product`, `/system_ext`, `/vendor` found only `CameraExtensionsProxy.apk` and `Aperture__infinity_bouquet__auto_generated_rro_vendor.apk`; `monkey -p ...` could not launch any camera UI.
- **Recommended fix:** Include `Aperture` (or MiuiCamera / GCam Go) in `PRODUCT_PACKAGES` and restore `vendor.camera.aux.packagelist` in `tulip` properties.

---

## BUG-04: `build.prop` Files Packed with `0600` (`-rw-------`) Permissions and Debug Flags Enabled (`ro.debuggable=1`, `ro.adb.secure=0`)
- **Exact error message:**
  - `cat: /system/build.prop: Permission denied`
  - `cat: /product/etc/build.prop: Permission denied`
  - `cat: /system_ext/etc/build.prop: Permission denied`
  - `cat: /vendor/build.prop: Permission denied`
- **Component or subsystem:** Image packaging / `/system/build.prop`, `/product/etc/build.prop`, `/system_ext/etc/build.prop`, `/vendor/build.prop`
- **Log source and timestamp:** [`v4_sysfs_overlay_validation.txt`](v4_sysfs_overlay_validation.txt), [`v4_camera_vibrator_blur_test.txt`](v4_camera_vibrator_blur_test.txt), recovery `stat` output (`2026-12-05 09:36:21 UTC`).
- **Reproduction steps:** From non-root `adb shell` (`uid=2000`), run `cat /system/build.prop` or check `adb shell getprop ro.debuggable`.
- **Severity:** **High** (security/compatibility)
- **Suspected cause (PROVEN):** When editing and repacking the prop files at `2026-12-05 09:36:21 UTC`, permissions were set to `0600` instead of `0644`, and `userdebug` ADB bypass flags (`ro.debuggable=1`, `ro.adb.secure=0`, `persist.sys.usb.config=adb`) were baked into `system/build.prop` and `system_ext/etc/build.prop`.
- **Evidence:** `stat` confirms `600 0 0` on all 4 `build.prop` files (`3` files in `system`/`product`/`system_ext` plus `vendor/build.prop`); unprivileged UID `2000` (`shell`) fails to read them; `adb root` works without authorization prompt even on clean boot (`ro.adb.secure=0`).
- **Recommended fix:** Restore `0644` (`-rw-r--r-- root:root`) via `fs_config` / `chmod 0644` before packing ext4 images; for public user/release builds set `ro.adb.secure=1` and `ro.debuggable=0`.

---

## BUG-05: Kernel Battery Data Profile Mismatch (`3000mah` Selected for 4000mAh `tulip` Battery; `charge_full=0`)
- **Exact error message:**
  - `[    3.891920] of_batterydata_get_best_profile: itech_b00826lf_3000mah_ver1660_jan10th2017 found`
  - `Charge counter: 0`, `Maximum capacity: 0`, `/sys/class/power_supply/bms/charge_full = 0`, `/sys/class/power_supply/bms/charge_full_design = 0`
- **Component or subsystem:** Kernel Fuel Gauge (`fg_gen3`) / Device Tree batterydata (`qcom,battery-data`)
- **Log source and timestamp:** [`dmesg_v4_boot1.txt`](dmesg_v4_boot1.txt) (`3.891920s`), [`v4_hardware_subsystems_audit.txt`](v4_hardware_subsystems_audit.txt), [`v4_powerhal_lpm_bms_audit.txt`](v4_powerhal_lpm_bms_audit.txt)
- **Reproduction steps:** Check `dmesg | grep batterydata` and `dumpsys battery` / `cat /sys/class/power_supply/bms/charge_full*`.
- **Severity:** **High**
- **Suspected cause (PROVEN driver selection; DT hypothesis):** The `SouthWest-NG` kernel (`boot.img`, shared/bouquet kernel) device tree or battery-id resistance matching selects `itech_b00826lf_3000mah_ver1660_jan10th2017` (a 3000mAh curve) instead of `tulip`'s 4000mAh profile, and BMS fails to populate `charge_full` / `charge_full_design` (`0`) while framework falls back to `Design capacity: 4000`.
- **Evidence:** Observed directly in `dmesg` at `[3.891920]` and live sysfs `bms/charge_full=0`, `bms/charge_full_design=0`, `battery/charge_full=0`.
- **Recommended fix:** Verify `tulip` batterydata DTS (`xiaomi/tulip` FG gen3 nodes & `qcom,batt-id-kohm`) matches Redmi Note 6 Pro (`BN4A` 4000mAh cell profiles).

---

## BUG-06: Severe SystemUI / Settings UI Jank (Background Blur Enabled by Default on Adreno 509 Without PowerHAL Boost)
- **Exact error message:** `RenderEngine chosen blur algorithm: KawaseDualFilterV2`, `override disableBackgroundBlur=false`; `Janky frames: 8 (57.14%)`, `50th percentile: 40ms`, `95th percentile: 105ms` (`com.android.systemui`); `Janky frames (legacy): 64 (55.17%)`, `99th percentile: 350ms` (`com.android.settings`).
- **Component or subsystem:** SurfaceFlinger / SystemUI / Property conflicts in `/system/build.prop`
- **Log source and timestamp:** [`v4_performance_thermal_bench.txt`](v4_performance_thermal_bench.txt), [`v4_camera_apk_and_blur_delta.txt`](v4_camera_apk_and_blur_delta.txt), [`v4_system_build.prop`](v4_system_build.prop) lines 118, 198-200.
- **Reproduction steps:** Boot with animations `0`, open Settings, scroll, expand notification shade, run `dumpsys gfxinfo com.android.systemui`.
- **Severity:** **High**
- **Suspected cause (PROVEN):** Conflicting properties in `/system/build.prop`: line 118 sets `ro.surface_flinger.blur_disabled_by_default=true`, but lines 198-200 overwrite it with `ro.custom.blur.enable=true` and `persist.sysui.disableBlur=false`. Combined with BUG-01 (`PowerHAL` missing `UClampTopAppBoost`/`SchedBoost`/`BigCoreCtlMinCpus` and `gpu_load_up_for_blurs: false`), SystemUI exceeds the 16.67ms frame budget on ~46–57% of frames (with blur disabled, SystemUI 95th percentile drops from `105ms` to `61ms`, remaining jank coming from missing PowerHAL boosts/ADPF).
- **Evidence:** Measured empirically via `gfxinfo` before and after `settings put global disable_window_blurs 1`.
- **Recommended fix:** Disable background blur by default (`ro.custom.blur.enable=false`, `persist.sysui.disableBlur=true`, `ro.surface_flinger.supports_background_blur=0`) on SDM636 AND fix BUG-01 so `powerhint_636.json` boosts trigger.

---

## BUG-07: `init.qcom.power.rc` Targets Non-Existent `/sys/block/sda` (UFS) Instead of `/sys/block/mmcblk0` (eMMC) & Missing `lpm_levels/parameters/sleep_disabled`
- **Exact error message:** None logged by `init` (`write` silently fails on missing sysfs paths); `cat /sys/module/lpm_levels/parameters/sleep_disabled: No such file or directory`.
- **Component or subsystem:** `/vendor/etc/init/hw/init.qcom.power.rc`
- **Log source and timestamp:** [`v4_cpuidle_io_sleep_test.txt`](v4_cpuidle_io_sleep_test.txt), [`system_kernel_info_v4.txt`](system_kernel_info_v4.txt), `init.qcom.power.rc` lines 34-43, 66-70, 72.
- **Reproduction steps:** Inspect `ls /sys/block/` (`mmcblk0`, no `sda`), check `cat /sys/block/mmcblk0/queue/scheduler` (`[bfq]`, `nr_requests=64` instead of `cfq`, `nr_requests=128`), and check `/sys/module/lpm_levels/parameters/sleep_disabled`.
- **Severity:** **Medium**
- **Suspected cause (PROVEN):** `init.qcom.power.rc` was inherited from a UFS/older-LPM device config and writes to `/sys/block/sda/queue/*` and `/sys/module/lpm_levels/parameters/sleep_disabled`, neither of which exists on `tulip` (`c0c4000.sdhci` eMMC + 4.19 `cpuidle`).
- **Recommended fix:** Replace `/sys/block/sda/` with `/sys/block/mmcblk0/` (and tune `bfq`/`mq-deadline` instead of non-existent `cfq`), and remove dead `lpm_levels` sysfs write / kernel cmdline flag.

---

## BUG-08: SLPI Firmware Load Failure (`slpi_load_fw: SLPI image loading failed`)
- **Exact error message:** `[   15.159574] slpi_load_fw: SLPI image loading failed` (preceded in logcat by `E : can't get fw name.`)
- **Component or subsystem:** Kernel PIL / SLPI loader
- **Log source and timestamp:** [`dmesg_v4_boot1.txt`](dmesg_v4_boot1.txt) (`15.159574s`), [`v4_log_analysis_summary.txt`](v4_log_analysis_summary.txt) line 390, [`logcat_v4_boot2_all.txt`](logcat_v4_boot2_all.txt) (`23:04:28.119`)
- **Reproduction steps:** Boot device and inspect `dmesg | grep slpi`.
- **Severity:** **Low / Medium** (SDM636 `tulip` routes sensors via ADSP `sensors_pdr_adsprpc` — all 45 logical/26 physical sensors initialize via ADSP, so SLPI isn't used on SDM636; however the kernel probes SLPI unconditionally and logs failure on every boot).
- **Suspected cause (PROVEN):** Kernel/vendor attempts to probe or load SLPI firmware (`can't get fw name`) on an SoC/board where sensors run on ADSP.
- **Recommended fix:** Disable `slpi` DT/loader trigger on `tulip` or align `subsys` service config so it doesn't probe non-existent SLPI firmware.

---

## BUG-09: Broken Kernel Thermal Zone Bindings (`errno -22`)
- **Exact error message:**
  - `[    0.362105] thermal thermal_zone20: binding zone quiet-therm-step with cdev thermal-cpufreq-4 failed:-22`
  - `[    0.574659] thermal thermal_zone26: binding zone mpm-lowf with cdev thermal-devfreq-0 failed:-22`
  - `[    0.574677] thermal thermal_zone27: binding zone camera-lowf with cdev thermal-devfreq-0 failed:-22`
- **Component or subsystem:** Kernel Thermal Framework / Device Tree (`thermal-zones`)
- **Log source and timestamp:** [`dmesg_v4_boot1.txt`](dmesg_v4_boot1.txt) (`0.362105s`, `0.574659s`, `0.574677s`)
- **Reproduction steps:** Boot device and run `dmesg | grep -E "binding zone|failed:-22"`.
- **Severity:** **Medium**
- **Suspected cause (PROVEN kernel error; DT trip/cdev mismatch):** Invalid cooling device trip/state parameters (`EINVAL = -22`) when binding `thermal-cpufreq-4` and `thermal-devfreq-0` in DTS.
- **Recommended fix:** Audit `thermal-zones` DTS entries (`quiet-therm-step`, `mpm-lowf`, `camera-lowf`) in the kernel source for valid cooling-device state bounds.

---

## BUG-10: Kernel BPF JIT Unsupported Atomic Opcode (`bpf_jit : unknown atomic op code f1`) & Netlink ENOENT (`-2`)
- **Exact error message:**
  - `[   14.37x] bpf_jit : unknown atomic op code f1` (`12-04 23:04:27.364 0 0 E bpf_jit : unknown atomic op code f1`)
  - `12-04 23:04:41.081 1669 2312 E NetlinkUtils: receiveNetlinkAck, errmsg=NetlinkErrorMessage{ ... nlmsgerr{StructNlMsgErr{ error{-2}, msg{StructNlMsgHdr{ ... nlmsg_type{37()} ... }} }} }` (28 occurrences)
- **Component or subsystem:** Kernel eBPF JIT (`arch/arm64/net/bpf_jit_comp.c`) / Android 17 `Netd`/`Connectivity` (SDK 37, `ro.bpf.kver_override=5.10.239`)
- **Log source and timestamp:** [`v4_boot2_vendor_hal_errors.txt`](v4_boot2_vendor_hal_errors.txt) lines 122-145, [`logcat_v4_boot1_all.txt`](logcat_v4_boot1_all.txt) (`22:58:17.230`)
- **Reproduction steps:** Boot device and search `logcat`/`dmesg` for `bpf_jit` and `NetlinkUtils`.
- **Severity:** **Medium**
- **Suspected cause (PROVEN):** Android 17 (`ro.bpf.kver_override=5.10.239`) loads eBPF bytecode containing newer atomic instructions (`0xf1` / `BPF_CMPXCHG` or atomic fetch-add variants) not supported by the 4.19 ARM64 BPF JIT compiler; affected eBPF programs fall back to interpreter or fail JIT.
- **Recommended fix:** Backport ARM64 eBPF atomic opcodes (`BPF_FETCH`, `BPF_XCHG`, `BPF_CMPXCHG` — Linux 5.x commits to `arch/arm64/net/bpf_jit_comp.c`) into the 4.19 kernel.

---

## BUG-11: Multiple Devices/Identity Mix (`bouquet` + `whyred` + `tulip`)
- **Exact error message / symptom:**
  - `/vendor/build.prop` & `/odm/etc/build.prop` identify device as `Xiaomi/infinity_bouquet/bouquet` and `vendor.usb.product_string=Bouquet`.
  - `/data/resource-cache` contains mixed overlays: `*__voltage_whyred__*`, `*__infinity_bouquet__*`, and `Tulip*Overlay`.
  - `/vendor/lib/` contains both `tulip_*` and `whyred_*` chromatix libraries (`libchromatix_whyred_*`).
- **Component or subsystem:** Device tree / vendor tree packaging
- **Log source and timestamp:** [`v4_performance_thermal_bench.txt`](v4_performance_thermal_bench.txt), step 1454 (`/data/resource-cache`), step 1483 (`/vendor/lib/`).
- **Reproduction steps:** `adb shell getprop | grep -iE "bouquet|whyred|tulip"`.
- **Severity:** **Low / Medium** (causes USB host naming `"Bouquet"`, bloated `/vendor`, and potential wrong-device overlay precedence if whyred/bouquet RRO values differ from tulip).
- **Recommended fix:** Cleanly inherit or unify `tulip` product/vendor props, remove unused `whyred` chromatix libs (~tens of MB wasted on tight 680MB `/vendor` partition at 100% usage!), and align `vendor.usb.product_string` to `Redmi Note 6 Pro`.

---

## BUG-12: Missing `IUsbGadget` HAL & USB `mtp`/`ptp` Ep0 Control Errors
- **Exact error message:**
  - `12-04 22:58:29.078  1670  2253 I UsbDeviceManager: failed to write to /sys/class/android_usb/android0/f_rndis/ethaddr`
  - `12-04 22:58:29.084  1670  2253 E UsbDeviceManager: connectToProxy: usb gadget hidl hal service not found.`
  - `12-04 22:58:29.085  1670  2253 E UsbDeviceManager: Failed to open control for mtp`
  - `12-04 22:58:29.085  1670  2253 E UsbDeviceManager: Failed to open control for ptp`
  - `[    0.552965] dwc3 a800000.dwc3: Failed to get clk 'ref': -2`
  - `[    0.562945] usb_qcrndis_init: failed to register diag -17`
  - `[   14.756400] gsi_set_inst_name: failed to find prot id for ncm instance`
- **Component or subsystem:** USB HAL (`android.hardware.usb@1.3-service.basic`), `UsbDeviceManager`, Kernel `dwc3`/`gsi`
- **Log source and timestamp:** [`v4_logcat_errors_by_tag.txt`](v4_logcat_errors_by_tag.txt) lines 136-144, step 1457, [`dmesg_v4_boot1.txt`](dmesg_v4_boot1.txt) (`0.552965`, `0.562945`, `14.756400`)
- **Reproduction steps:** Boot with USB connected and inspect `logcat | grep UsbDeviceManager`.
- **Severity:** **Medium**
- **Suspected cause (PROVEN):** Vendor provides `android.hardware.usb@1.3-service.basic` without implementing `android.hardware.usb.gadget.IUsbGadget`, and uses legacy `f_rndis`/MTP/PTP sysfs paths alongside FunctionFS configfs (`mtp`/`ptp` control nodes unavailable when `persist.sys.usb.config=adb` only).
- **Recommended fix:** Migrate USB HAL to a proper `android.hardware.usb` + `android.hardware.usb.gadget` (QTI or AIDL configfs gadget HAL) aligned with Android 17 `UsbDeviceManager`.

---

## BUG-13: Missing `bootctrl v1.0` HAL Warning in `vold`
- **Exact error message:** `01-16 12:25:15.016   712   712 E vold    : Error getting bootctrl v1.0 module.` (repeated at `12-04 22:58:34.069`)
- **Component or subsystem:** `vold` / BootControl HAL
- **Log source and timestamp:** [`v4_logcat_errors_by_tag.txt`](v4_logcat_errors_by_tag.txt) lines 217-219
- **Severity:** **Low** (harmless on Non-A/B `tulip`, though noisy; `bootctrl` is A/B-only unless OTA/update_engine expects it).

---

## BUG-14: Invalid Vibrator Frequency Profile (`NaN`)
- **Exact error message:** `12-04 22:58:20.746   900   900 E VibratorInfo: Invalid frequency profile received from HAL. resonantFrequencyHz=NaN, frequenciesHz=null, outputAccelerationsGs=null` (8 occurrences per boot + `AudioVibratorInfo{resonantFrequency: nan}`)
- **Component or subsystem:** `vendor.qti.hardware.vibrator.service` (AIDL `IVibrator` v2)
- **Log source and timestamp:** [`v4_logcat_errors_by_tag.txt`](v4_logcat_errors_by_tag.txt) lines 154-162
- **Reproduction steps:** Boot and filter `logcat | grep VibratorInfo`. Basic vibration works via `/dev/input/event2` (`qti-haptics`), `cmd vibrator_manager` returns `Unknown command: vibrate` for legacy subcommand.
- **Severity:** **Low**
- **Recommended fix:** Return valid empty/unsupported capability flags instead of `NaN` `resonantFrequencyHz` in QTI AIDL vibrator HAL `getResonantFrequency()` / `getFrequencyToOutputAccelerationMap()`, or switch to `android.hardware.vibrator-service.xiaomi_sdm660` / standard LED/QTI vibrator.

---

## BUG-15: Audio ACDB Missing Input Devices & Invalid Volume Curve Indices (`-1..-1`)
- **Exact error message:**
  - `12-04 23:04:32.397   975  1040 E platform_info: process_acdb_id: Device SND_DEVICE_IN_VOICE_SPEAKER_DMIC_ECHO in platform info xml not found, no ACDB ID set!` (+ `SND_DEVICE_IN_MAIN_MIC`, `TOP_MIC`, `FRONT_MIC`, `HANDSET_DMIC_*`, `VOICE_SPEAKER_TMIC_CONF` — 41 `platform_info` + 39 `msm8974_platform` errors)
  - `12-04 23:04:36.839  1038  1038 E APM_AudioPolicyManager: invalid volume index range in the curve 1..N (Index Min -1 Index Max -1)` (33 errors)
  - `[   18.847534] sdm660-asoc-snd ... ASoC: Failed to add route SPK1 OUT -> direct -> SpkrLeft IN` (+ `SpkrRight IN`, `AUDIO_REF_EC_UL30 MUX`, `MM_DL23..25`)
  - `[    3.083729] tas2557 6-004c: Looking up ti,bypass-tmax property in node tas2557@4c failed -22`
- **Component or subsystem:** Vendor Audio HAL (`audio_platform_info.xml`, `audio_policy_volumes.xml`), ASoC mixer/DTS
- **Log source and timestamp:** [`v4_boot2_vendor_hal_errors.txt`](v4_boot2_vendor_hal_errors.txt) lines 28-55, [`dmesg_v4_boot1.txt`](dmesg_v4_boot1.txt) (`3.083729`, `16.318721`, `18.847534`)
- **Severity:** **Medium**
- **Suspected cause (PROVEN):** `audio_platform_info.xml` / `mixer_paths` / `audio_policy_volumes.xml` inherited generic/bouquet templates containing unmapped QTI SDM660/MIUI mic & speaker routing names and `-1` volume curve ranges (`DEVICE_OUT_HEARING_AID` / `0x40000000`).
- **Recommended fix:** Clean `audio_platform_info.xml` to match `tulip`'s actual ACDB device table (`tasha`/`pmic_analog_codec` + `tas2557`) and fix `-1` min/max volume index curves in `audio_policy_volumes.xml`.

---

## BUG-16: SurfaceFlinger / HWC 2.1 Unsupported Queries & MDP Peak Clock Vote Failure
- **Exact error message:**
  - `E SurfaceFlinger: getDisplayConnectionType: getDisplayConnectionType failed for display 0: UNSUPPORTED (8)`
  - `E SurfaceFlinger: setActiveColorMode: setColorMode(ColorMode::SRGB, RenderIntent::COLORIMETRIC) failed for display 0: UNSUPPORTED (8)`
  - `E SurfaceFlinger: getSupportedContentTypes: ... UNSUPPORTED (8)` / `getDisplayDecorationSupport: ... UNSUPPORTED (8)` / `trackPendingFrame: Invalid present fence`
  - `[   18.797021] mdss_mdp_cxipeak_vote: cxipeak api fail ret:-22 set_vote :0 new_rate:171428571 prev_rate:412500000`
- **Component or subsystem:** QTI HWC 2.1 (`vendor.qti.hardware.display.composer@2.1`) / `mdss_mdp`
- **Log source and timestamp:** [`v4_boot2_vendor_hal_errors.txt`](v4_boot2_vendor_hal_errors.txt) lines 78-88, [`dmesg_v4_boot1.txt`](dmesg_v4_boot1.txt) (`18.797021`)
- **Severity:** **Low / Medium** (display works at `1080x2280 @ 60.0 Hz` with proper notch cutout `Rect(263, 0 - 817, 88)`, but `SRGB` fallback fails because only `DISPLAY_P3 (9)` is exposed).

---

## BUG-17: SELinux Enforcing Denials (59–69 AVC Denials per Boot)
- **Exact error message:** See [`v4_log_analysis_summary.txt`](v4_log_analysis_summary.txt) lines 5-60 (`59` AVCs in Boot #1, `69` AVCs in Boot #2, all `permissive=0`):
  - `hal_audio_default` -> `config_prop` (8x), `mnt_vendor_file` (1x)
  - `hal_bluetooth_qti` -> `default_prop` (6x), `config_prop` (1x)
  - `wcnss_service` (`cnss-daemon`) -> `default_prop` (5x), `init:unix_stream_socket` `/dev/socket/property_service` (2x)
  - `vendor_init` -> `default_prop` (4x), `config_prop` (3x), `vendor_cgroup_follow_prop` (1x)
  - `system_server` -> `sysfs` (4x), `sysfs_livedisplay_tuneable` `cabc` (1x)
  - `system_app` -> `sysfs_graphics` (4x)
  - `mediacodeclist_generator` -> `vendor_sys_video_prop` (4x)
  - `qtidataservices_app` -> `default_prop` (4x)
  - `hal_sensors_default` -> `default_prop` (2x), `gpuservice` -> `fs_bpf` (2x), `thermal-engine` -> `config_prop` (1x), `hal_camera_default` -> `sysfs` (1x), `fsck` -> `sysfs` (1x), `ueventd` -> `tmpfs:lnk_file` (`logdump`, 1x).
- **Component or subsystem:** Vendor/system SELinux policy (`sepolicy`)
- **Log source and timestamp:** [`v4_log_analysis_summary.txt`](v4_log_analysis_summary.txt), [`logcat_v4_boot1_all.txt`](logcat_v4_boot1_all.txt), [`logcat_v4_boot2_all.txt`](logcat_v4_boot2_all.txt)
- **Severity:** **Medium** (causes `vendor_init` property writes like `ro.vendor.qti.cgroup_follow.enable` and `cnss-daemon` property-service IPC to fail silently; system_server cannot read `cabc` LiveDisplay node).

---

## BUG-18: Legacy OMX / Codec2 / Radio Compat / GNSS / IPA Non-Fatal Errors
- **Exact error message:**
  - `OMX-VDEC-1080P`: `Enable/Disable allocate-native-handle allowed only on input port!` (`0x80001019`) + `Custom drain ioctl failed rc : -1, errno : 25`; `Codec2-ComponentInterface: We have a failed config`
  - `radiocompat`: `setNullCipherAndIntegrityEnabled` / `setCellularIdentifierTransparencyEnabled` / `setSecurityAlgorithmsUpdatedEnabled is unsupported by HIDL HALs`
  - `LocSvc_misc_utils`: `dlopen failed: library "libloc_qwes_iface.so" not found`; `LocSvc_GnssAdapter: Feature constellation enablement not supported`
  - `KernelCpuThreadReader`: `java.nio.file.NoSuchFileException: /proc/self/time_in_state` (`20x`)
  - `ipa2_uc_state_check: 293 uC is not loaded`, `ipa_sps_irq_control_all: 957 EP (5) not allocated` (early boot pre-IPA uC load)
  - `cnss-daemon`: `Couldn't resolve family id`, `Failed to find BDF file regdb.bin`, `not read /data/vendor/wifi/wlfw_cal_00..04.bin`; `WifiHAL`: `getSarVersion / supported_radio_combinations_matrix / twt / usable_channels Error:-3`
  - `SystemServiceRegistry`: `No service published for: personal_context` / `UiLatencyStatsManager` / `AppOpService: Blocked setUidMode call for runtime permission app op: uid = 1073, code = FINE_LOCATION`
- **Component or subsystem:** Android 17 framework expectations vs Android Pie/legacy QTI vendor blobs & 4.19 kernel.
- **Severity:** **Low / Medium** (boot completes and subsystems initialize, though `KernelCpuThreadReader` per-thread CPU accounting and QTI extended Wi-Fi 6/TWT/SAR/GNSS v2+ features cannot function).
