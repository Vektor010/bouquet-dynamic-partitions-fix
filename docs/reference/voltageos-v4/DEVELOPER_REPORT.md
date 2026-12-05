# VoltageOS 6.0 Port (`tulip`) v4 — Technical Diagnostic Report

**Target Device:** Xiaomi Redmi Note 6 Pro (`tulip`)  
**ROM Evaluated:** `VoltageOS-6.0-tulip-PORT-v4.zip`  
**Test Date:** 2026-12-05 (`+05:00` local / `UTC` logs)  
**Diagnostics Directory:** `C:\Users\User\Downloads\Yurigram\VoltageOS-v4-Diagnostics\`

---

## 1. Device Information and Hardware Configuration

Verified directly from live device (`serial: 6357460b`) in [`system_kernel_info_v4.txt`](system_kernel_info_v4.txt), [`device_partitions.txt`](device_partitions.txt), [`v4_hardware_subsystems_audit.txt`](v4_hardware_subsystems_audit.txt), [`vintf_mounts_services_v4.txt`](vintf_mounts_services_v4.txt), and [`recovery_v4_install.log`](recovery_v4_install.log):

| Parameter | Observed Value |
|---|---|
| **Device Codename / Hardware** | `tulip` (`Xiaomi Redmi Note 6 Pro`, Global `androidboot.hwc=Global`, `hwversion=4.20.0`, `hwlevel=0`) |
| **SoC / CPU** | `Qualcomm Technologies, Inc SDM636` (`soc_id=345`, 8x Kryo 260 cores: `cpu0-3` part `0x801` @ `633.6–1612.8 MHz`, `cpu4-7` part `0x800` @ `1113.6–1804.8 MHz`) |
| **GPU** | Adreno 509 (`kgsl-3d0`, `available_frequencies`: `430000000 370000000 266000000 160000000` Hz) |
| **RAM & ZRAM** | `MemTotal: 3748060 kB` (~3.57 GiB usable, 4 GB physical), ZRAM `1855592 kB` (`1900130304` B, `lzo-rle` active) |
| **Storage Layout** | Retrofitted dynamic partitions on eMMC (`mmcblk0`, 64 GB: `mmcblk0p61` `system`, `mmcblk0p62` `vendor`, `mmcblk0p64` `userdata` F2FS `47G` w/ `utf8-12.1.0` casefolding + `fileencryption=ice`, `mmcblk0p60` `cache` F2FS `254M`, `mmcblk0p53` `persist` EXT4 `32M`, `mmcblk0p55` `metadata` EXT4 `55M`, `mmcblk0p63` `cust` `ext4`) |
| **Display Panel** | `qcom,mdss_dsi_nt36672a_e7t_shenchao_fhdplus_video`, `1080x2280 @ 60.000004 Hz`, `440 dpi`, Notch cutout `Rect(263, 0 - 817, 88)` |
| **Fingerprint Sensor** | Goodix (`androidboot.fpsensor=gdx`, `gf_spi V1.2.10`, `/dev/input/event3` `uinput-goodix`) |
| **Touchscreen** | Novatek `NVT-ts 1-0062` (`NVTCapacitiveTouchScreen`, `/sys/touchpanel/double_tap` present) |
| **Sensors** | Bosch `BMI120` Accel/Gyro, AKM `AK09918` Mag, Sensortek `stk3x1x` ALS/Prox (`45` total registered sensor handles via ADSP) |
| **Audio Hardware** | `sdm660-snd-card` (PMIC analog codec + `tas2557` smart PA) |
| **WLAN / BT / Modem** | `icnss` (`wlan_hdd` `v5.2.05.23C`, `WCNSS`), Cherokee BT (`BTFM.CHE.2.1.1.c2-00171-QCACHROMZ-1`), Baseband `3.1-00777-SDM660_GEN_PACK-1.336736.1.337834.1` |
| **Bootloader / Security** | `androidboot.secureboot=1`, `verifiedbootstate=orange` (unlocked), `veritymode=enforcing`, `SELinux Enforcing` |
| **Recovery Installed** | OrangeFox `R11.1` (`4.19-A12-231014_143743`, dynamic partition enabled) |

---

## 2. ROM Build Information

| Property / Artifact | Value |
|---|---|
| **ZIP Filename** | `VoltageOS-6.0-tulip-PORT-v4.zip` |
| **ZIP Size / SHA-256** | `1,512,660,661` bytes / `A48874C46F1DF5514D528D30BF1A326E0D650EE44EB94BE8FE14BAFB5957E20C` |
| **ROM / Android Version** | `VoltageOS-6.0-UNOFFICIAL` (`org.voltage.version=6.0`), Android `17` (`API / SDK 37.0`), `CP2A.260605.016` |
| **Build Date (System/Product)** | `Tue Aug 11 18:50:44 UTC 2026` (`ro.build.date.utc=1786474244`), edited prop mtime `2026-12-05 09:36:21 UTC` |
| **Build Type / Flavor** | `userdebug` (`voltage_tulip-userdebug`, `ro.debuggable=1`, `ro.adb.secure=0`) |
| **System / Product Fingerprint** | `xiaomi/tulip/tulip:9/PKQ1.180904.001/V12.0.2.0.PEKMIFK:user/release-keys` (`security_patch=2026-11-01`) |
| **Vendor / ODM Identity** | `Xiaomi/infinity_bouquet/bouquet:17/CP2A.260605.016/eng.androi:userdebug/release-keys` (`Thu Nov 19 15:58:02 UTC 2026`) |
| **Kernel** | `Linux 4.19.325-cip136-st20-SouthWest-NG-0.23.0 #3 SMP PREEMPT Fri Nov 20 04:53:57 UTC 2026 aarch64` (`clang 22.0.2`, `LLD 22.0.2`), `boot.img` SHA-256 `DA7C1CFC...87E58BE03` (`36,368,384` B) |
| **Dynamic Partition Sizes (Mapped)** | `system` `1.3G` (`14M` free, `99%`), `system_ext` `800M` (`84M` free, `90%`), `product` `2.3G` (`1.8G` free, `21%`), `vendor` `680M` (`0` free, **`100%`**), `odm` `1.4M` (`0` free, **`100%`**) |

---

## 3. Installation and Flashing Procedure

1. **Pre-flash Integrity & Backups:** Verified ZIP readability (`26` entries, zero corrupt entries) and hashed all `3,564` pre-flash files (`v3_exact_sha256.txt`). Created host backups of live `boot` (`64 MB`), `persist` (`32 MB`), `modemst1` (`8 MB`), `modemst2` (`8 MB`), and `fsg` (`8 MB`) in `backups/`.
2. **Note on Recovery Decryption:** OrangeFox R11.1 cannot decrypt Android 17 FBE `/data` (`I:Error making /sdcard/Fox/ directory: Required key not available`, `E:prepdecrypt::Unable to mount vendor to temporary folder`). Because `/data` was kept intact (`no wipe` / dirty flash over v3), installation was performed cleanly via **`adb sideload`**, which bypasses `/data` encryption completely.
3. **Sideload Execution (`2026-12-05 14:52:19` -> `14:55:20 +05:00`):**
   - Ran **unmodified** `VoltageOS-6.0-tulip-PORT-v4.zip` (`Total xfer: 1.00x`, exit code `0`).
   - Installer log ([`recovery_v4_install.log`](recovery_v4_install.log)) confirmed all 5 dynamic partitions (`system` `1,444,491,264` B, `vendor` `714,260,480` B, `product` `2,550,140,928` B, `odm` `1,568,768` B, `system_ext` `805,310,464` B) flashed cleanly with **`super_dummy.img`** fixed for `tulip_cust`:
     `script succeeded: result was [1.000000]`, `I:Install took 179 second(s).`
   - Note: Upon sideload completion, OrangeFox `recovery` PID `456` exited/restarted cleanly (`pid 1094`, `I:OrangeFox crashed; disabling MTP as a precaution`) after `script succeeded`. All `.UPDATED` markers were already written in `/cache/recovery/`.

---

## 4. Changes Identified Between Previous Build (`v3`) and `v4`

Full file-by-file and SHA-256 details are documented in [`CHANGES.md`](CHANGES.md) and [`v4_integrity_and_sha256_vs_v3.txt`](v4_integrity_and_sha256_vs_v3.txt).

- **ZIP Container Diff (26 entries total):** Only **5 entries changed**: `super_dummy.img`, `unsparse_super_empty.img`, `system.new.dat.br`, `product.new.dat.br`, and `system_ext.new.dat.br`. **All other 21 entries (`boot.img`, `vendor.new.dat.br`, `odm.new.dat.br`, `updater-script`, `dynamic_partitions_op_list`, etc.) have 100% identical SHA-256 digests to `v3`.**
- **`super_dummy.img` & `unsparse_super_empty.img`:** `whyred_cust` (`872415232` B) was replaced with **`tulip_cust`** (`0` `whyred_cust` hits in v4). This resolves the v2/v3 flashing/super blocker completely.
- **Filesystem Diff (`3,564` files hashed across `/system`, `/product`, `/system_ext`):**
  - Relative to original unmodified v3 (`voltageos_*_build.prop.bak`):
    - `/system/build.prop` (`9808 B -> 9322 B`): updated `ro.build.version.security_patch=2026-08-01` -> **`2026-11-01`** (resolves Keymaster `@3.0` `-38` bootloop); replaced `whyred` / `miuicamera-whyred` prop sections with `# from device/xiaomi/tulip/properties/system.prop` header (removing `ro.miui.notch=1`, `sys.brightness.disable_gamma_conversion=true`, `camera.aux.packagelist`, `vendor.camera.aux.packagelist`, `persist.vendor.camera.privapp.list`); enabled `ro.debuggable=1`, `ro.adb.secure=0`, `persist.sys.usb.config=adb`.
    - `/product/etc/build.prop` (`3951 B -> 3767 B`): updated `ro.build.version.security_patch=2026-08-01` -> **`2026-11-01`**; replaced `whyred` / `miuicamera-whyred` header.
    - `/system_ext/etc/build.prop` (`1192 B`): contains `persist.sys.usb.config=adb` and `ro.adb.secure=0`.
  - **Side-effect introduced in v4:** All three modified `build.prop` files (plus `/vendor/build.prop`) carry mode **`0600` (`-rw------- root:root`)** with mtime `2026-12-05 09:36:21 UTC` (`COUNT_0600=3` across system/product/system_ext), denying read access to non-root processes (`cat` as `shell` fails with `Permission denied`).
  - Relative to our pre-flash patched `v3` system already on the phone: **0 file content differences** across all 3,564 hashed files (`v3_vs_v4_file_diffs.txt` = 0 lines), proving no other system/product/system_ext binaries, APKs, or overlays were changed in v4.

---

## 5. Boot Process Analysis

Both **Boot #1 (First Boot after unmodified sideload)** and **Boot #2 (Verification Warm Reboot)** booted cleanly into Android UI without any manual intervention or bootloop:

| Stage / Metric | Boot #1 (Post-Flash) | Boot #2 (Verification Reboot) |
|---|---:|---:|
| **Reboot command issued** | `14:57:53.31 +05:00` | `15:04:00.47 +05:00` |
| **`adb` device online** | `+28.48 s` | `+30.03 s` |
| **`sys.boot_completed=1` & `bootanim=stopped`** | **`+41.33 s`** | **`+44.51 s`** |
| **SELinux Mode** | `Enforcing` (`1`) | `Enforcing` (`1`) |
| **`/sys/fs/pstore` / Tombstones / ANRs** | Empty / `0` crashes | Empty / `0` crashes |
| **SELinux AVC Denials (`permissive=0`)** | `59` | `69` |
| **Logcat `E`/`F` lines** | `2,281` (`0` Fatal `F` lines) | `2,102` (`0` Fatal `F` lines) |
| **`idmap` / `resource-cache` missing errors** | >`1,000` (Boot #1 dirty-flash cache regen) | **`0`** (fully cleared after Boot #1) |

**Notable Boot Sequence Issue:** `vendor.power-hal-aidl` launches during `on late-fs` (`ro.boottime.vendor.power-hal-aidl = 9.247 s`), `libperfmgr`'s `NodeLooperThread` does not finish starting until `~24.8 s` (`12-04 22:58:34.885`), logging `NodeLooperThread is not running, request LAUNCH / cancel LAUNCH / request INTERACTION` during early boot and missing `vendor.powerhal.config=powerhint_636.json` completely (which isn't set until `on boot` in `init.device.rc`).

---

## 6. Complete Errors and Warnings

Full raw logs and extracted summaries are preserved in [`logcat_v4_boot1_all.txt`](logcat_v4_boot1_all.txt) (`3.91 MB`, `28,434` lines), [`logcat_v4_boot2_all.txt`](logcat_v4_boot2_all.txt) (`1.44 MB`, `10,902` lines), [`dmesg_v4_boot1.txt`](dmesg_v4_boot1.txt), [`dmesg_v4_boot2.txt`](dmesg_v4_boot2.txt), [`v4_log_analysis_summary.txt`](v4_log_analysis_summary.txt), [`v4_non_idmap_errors.txt`](v4_non_idmap_errors.txt), and [`v4_boot2_vendor_hal_errors.txt`](v4_boot2_vendor_hal_errors.txt).

### Summary of Persistent Non-Transient Errors (Reproduced Across Boot #1 & Boot #2)
- **`0` Fatal (`F`) crashes**, `0` native tombstones, `0` ANRs, `0` watchdog resets.
- **`SystemServiceRegistry`** (`307x` in Boot #2, `50x` in Boot #1): early startup queries before services publish (`user`, `jobscheduler`, `keyguard`, `personal_context`, `UiLatencyStatsManager`).
- **`AppOpService`** (`216x` in Boot #1 & #2): `Blocked setUidMode call for runtime permission app op: uid = 1073, code = FINE_LOCATION, mode = foreground, callingUid = 1000, oldMode = allow` (`PermissionPolicyService` stacktrace at `22:58:30.685`).
- **`mm-camera`** (`180x` in Boot #2): verbose `<SENSOR><ERROR>` debug logging from chromatix/EEPROM calibration parser (`tulip_s5k5e8_ofilm_i_eeprom_format_wbdata: Invalib flag (0x0)!!!`), plus **`CamComm1.0-MD`** (`12x`: `Unknown tag -2145976319`, `-2145976317`).
- **`OMXNodeInstance` / `OMX-VDEC-1080P` / `Codec2-ComponentInterface`** (`45x`/`26x`/`9x` in Boot #1; `88x`/`52x` in Boot #2): `UnsupportedSetting(0x80001019)` for param `0x7f00005d` (`allocate-native-handle` on output port), `Custom drain ioctl failed rc : -1, errno : 25`.
- **`platform_info` / `msm8974_platform`** (`41x` / `39x` in Boot #2) & **`APM_AudioPolicyManager`** (`33x`): missing ACDB IDs for 10+ input mic names (`SND_DEVICE_IN_*`) and invalid `-1..-1` volume curves.
- **`ThermalManagerService` / `powerhal-libperfmgr`**: `Thermal HAL 2.0/1.1/1.0 service not connected` & `Thermal HAL service not declared` (`13x` / boot).
- **`UsbDeviceManager`** (`16x`): `usb gadget hidl hal service not found`, `Failed to open control for mtp/ptp`.
- **`NetlinkUtils`** (`28x` in Boot #2): `nlmsghdr nlmsg_type=37` returning `ENOENT (-2)`.
- **`VibratorInfo`** (`8x`): `Invalid frequency profile received from HAL. resonantFrequencyHz=NaN`.
- **`WifiHAL`** (`12x` in Boot #2) & **`cnss-daemon`** (`15x` in Boot #2): `Secure NAN not supported`, `getSarVersion / twt / usable_channels / radio_combinations Error:-3`, `Failed to init genl`, `Failed to find BDF file regdb.bin`, `wlfw_cal_00..04.bin` absent.
- **`adsprpcd`** (`11x`): missing optional `.farf` debug files & `fastrpc_apps_user.c` `0x4e`.
- **`SurfaceFlinger`** (`13x`): HWC 2.1 returns `UNSUPPORTED (8)` for `getDisplayConnectionType`, `setColorMode(SRGB)`, `getSupportedContentTypes`, `getDisplayDecorationSupport`, plus `Invalid present fence`.
- **`KernelCpuThreadReader`** (`20x`): `NoSuchFileException: /proc/self/time_in_state`.
- **`vold`** (`2x`): `Error getting bootctrl v1.0 module`.
- **SELinux AVC Denials (`59x` Boot #1, `69x` Boot #2):** primarily `vendor_init`, `hal_audio_default`, `hal_bluetooth_qti`, `wcnss_service`, `system_server`, `system_app`, `mediacodeclist_generator`, `hal_sensors_default`, `gpuservice`, `thermal-engine`, `hal_camera_default`.

---

## 7. Kernel and Driver Issues

Verified in [`dmesg_v4_boot1.txt`](dmesg_v4_boot1.txt) & [`dmesg_v4_boot2.txt`](dmesg_v4_boot2.txt):
1. **Battery Data Selection Mismatch (`3.891920s`):** `of_batterydata_get_best_profile: itech_b00826lf_3000mah_ver1660_jan10th2017 found` (3000mAh curve for 4000mAh hardware) + `bms/charge_full = 0`, `bms/charge_full_design = 0`.
2. **Thermal Zone Cooling Bind Failures (`0.362s`, `0.574s`):** `thermal_zone20` (`quiet-therm-step` -> `thermal-cpufreq-4`), `thermal_zone26` (`mpm-lowf` -> `thermal-devfreq-0`), `thermal_zone27` (`camera-lowf` -> `thermal-devfreq-0`) all fail with `-22` (`EINVAL`).
3. **eBPF JIT Unsupported Atomic Opcode (`~14.37s` / `23:04:27.364`):** `bpf_jit : unknown atomic op code f1` triggered by Android 17 `bpfloader` (`ro.bpf.kver_override=5.10.239`) on 4.19 kernel.
4. **SLPI Image Load Failure (`15.159574s`):** `slpi_load_fw: SLPI image loading failed` (unnecessary SLPI probe on ADSP-sensor SDM636 board).
5. **USB DWC3 & GSI Errors (`0.552s`, `0.562s`, `14.756s`):** `dwc3 a800000.dwc3: Failed to get clk 'ref': -2`, `usb_qcrndis_init: failed to register diag -17`, `gsi_set_inst_name: failed to find prot id for ncm instance`.
6. **Camera DT / Probe Warnings (`0.798s–2.49s`):** `cam_vdig get failed` / fallback to dummy regulator (`camera@3`), `qcom,eeprom@2` probe error `-22`, `msm_actuator_platform_probe: No/Error Actuator GPIOs`, `mem resource vfe_fuse not found`, `torch-light0` name collision renamed to `torch-light0_1`.
7. **Display Peak Clock Vote (`18.797021s`):** `mdss_mdp_cxipeak_vote: cxipeak api fail ret:-22`.
8. **ASoC & Codec (`3.08s`, `16.32s`, `18.84s`):** `tas2557@4c` missing `ti,bypass-tmax` (`-22`), invalid routes (`SPK1 OUT -> SpkrLeft IN`, `SPK2 OUT -> SpkrRight IN`, `AUDIO_REF_EC_UL30 MUX`, `MM_DL23..25`).
9. **Dead Init Paths (`init.qcom.power.rc`):** Targets non-existent `/sys/block/sda` (device only has `mmcblk0`) and non-existent `/sys/module/lpm_levels/parameters/sleep_disabled` (while kernel cmdline also carries `lpm_levels.sleep_disabled=1`).
10. **SCM / QCrypto / SMMU Early Init Warnings (`0.006s–0.539s`):** `Failed to enable shmbridge, rsp = 0, ret = -95`, duplicate `arm-smmu` / `qcrypto` driver registration aborts, `sdhci_msm` `Failed to get dll hsr settings from dt`.

---

## 8. Hardware Compatibility Issues

| Subsystem | Status | Observed Details |
|---|---|---|
| **Boot / Keymaster / Gatekeeper / Verified Boot** | **Working** | `keymaster-3-0`, `gatekeeper-1-0`, `keystore2`, `qseecomd`, `soter-1-0` running; `SELinux Enforcing`. |
| **RIL / Baseband / Modem / Telephony** | **Working (No SIM tested)** | Both `qcrild` (`slot1`) & `qcrild2` (`slot2`) running; `vendor.peripheral.modem.state=ONLINE`; `gsm.version.baseband` populated; Cell radio actively scanning/detecting `25002 MegaFon RUS` UMTS/HSPA `-93 dBm` (Emergency-only w/ `ABSENT` SIM). Note `radiocompat` logs 3 unsupported security toggles on HIDL 1.5. |
| **Wi-Fi (`wlan0`)** | **Working (Scan verified)** | Driver `v5.2.05.23C` loaded (`MAC 48:2c:a0:ac:1d:cc`), `cmd wifi start-scan` discovered both **2.4 GHz** (`2412–2457 MHz`) and **5 GHz** (`5180`, `5200 MHz`) APs cleanly. Association/throughput untested in this session (no AP credentials). |
| **Bluetooth** | **Working (Init & Enable verified)** | Cherokee `qti` HAL (`BTFM.CHE.2.1.1...`), State `ON`, `MAC XX:XX:XX:XX:63:8C`, `0` crashes, `cmd bluetooth_manager enable` succeeded, `bt_gpio_sw_ctrl not configured` kernel warning only. Audio pairing/SCO untested. |
| **Camera Hardware HAL** | **HAL Working / NO Camera App** | `vendor.camera.provider` running, exposes **6 cameras** (`internal/0..5`). **CRITICAL UX GAP:** No camera app APK is preinstalled (only orphaned `Aperture__infinity_bouquet__auto_generated_rro_vendor.apk` RRO + `CameraExtensionsProxy.apk`), and `/vendor/lib/` is bloated (`100%` full) with leftover `whyred` chromatix libs. |
| **Audio** | **Working w/ Config Warnings** | `sdm660-snd-card` active, `AudioOut_D` 48kHz (`0` FIFO underruns, `0` HAL errors); 41 missing ACDB mic entries + 33 invalid volume curve `-1` ranges in config XMLs. Live speaker/mic recording not physically listened to. |
| **Sensors** | **Working** | All `45` logical / `BMI120` + `AK09918` + `stk3x1x` sensors enumerated via ADSP, live events actively updating (`stk3x1x` ALS `21` events, accel/orientation active clients). |
| **Fingerprint** | **HAL Working** | `vendor.fps_hal` running (`FingerprintProvider/defaultHIDL`, Goodix `gf_spi`, `0` HAL deaths). Enrollment/touch requires manual finger interaction. |
| **GNSS / GPS** | **Initialized** | `gnss_service` (`@2.1::IGnss/default`, `vendor.qti.gnss@4.3`), Modem GPS HW version reported; `libloc_qwes_iface.so` missing warning. Outdoor TTFF fix not tested indoors. |
| **Display & Touch** | **Working** | `1080x2280 @ 60 Hz`, Notch cutout & rounded corners properly mapped; `DISPLAY_P3` active (`SRGB` unsupported by HWC 2.1); touch `NVT-ts` + `double_tap` active. |
| **USB** | **ADB Working / Gadget HAL Missing** | `adb` works reliably; `IUsbGadget` missing (`@1.3-service.basic`), `MTP`/`PTP` ep0 control errors during boot, `usb_product_string=Bouquet`. |
| **Battery / Charging** | **Mismatch in Fuel Gauge** | Charging works (`AC/USB_CDP`, `4.23–4.31 V`, `temp 31.0–32.0°C`); kernel selects `3000mah` batterydata curve instead of `4000mAh`, `bms/charge_full=0`. |
| **IR / LEDs / Vibrator** | **Nodes Present** | `/dev/spidev7.1`, `red/green/blue/lcd-backlight/torch` sysfs present (`torch-light0_1` collision warning); Vibrator AIDL reports invalid `NaN` resonant frequency. |

---

## 9. Battery, Thermal and Performance Analysis

Verified in [`v4_performance_thermal_bench.txt`](v4_performance_thermal_bench.txt), [`v4_cpuidle_io_sleep_test.txt`](v4_cpuidle_io_sleep_test.txt), [`v4_powerhal_full_dumpsys.txt`](v4_powerhal_full_dumpsys.txt), and [`v4_camera_apk_and_blur_delta.txt`](v4_camera_apk_and_blur_delta.txt):

- **CPU & GPU Frequency Scaling:**
  - Under 8-worker SHA-256 stress (`15 s`): All 8 cores scaled cleanly to peak clocks (`cpu0–3` = **`1612.8 MHz`**, `cpu4–7` = **`1804.8 MHz`**).
  - **Idle GPU Floor Bug:** Adreno 509 `min_freq` is pinned at **`266 MHz`** (instead of `160 MHz`) due to PowerHAL loading SDM660 `powerhint.json`.
  - **PowerHAL Hint Status:** `INTERACTION` (`57` calls), `LAUNCH` (`5` calls), `EXPENSIVE_RENDERING` (`1` call) hit `powerhint.json` only — `UClampTopAppBoost`, `SchedBoost`, `BigCoreCtlMinCpus`, `CPUBWMinFreq`, `GPUMinClockMhz` are **completely inactive**; `IsAdpfSupported: No`; `DISPLAY_UPDATE_IMMINENT`, `GAME`, `GAME_LOADING` unsupported.
- **Thermals Under 15s All-Core Load:**
  - Idle baseline: `pm660-tz` `31.6°C`, `cpu-1-3-usr` `35.9°C`, `cpu-1-3-step` `37.9°C`, `battery` `32.0°C`.
  - Peak during load: `cpu-1-3-step` **`50.1°C`** (+12.2°C), `cpu-1-3-usr` **`48.8°C`**, `cpuss-2-usr` **`48.5°C`**, `battery` stable at `32.0°C` — normal thermal rise, zero unexpected throttling or panics. Note that Android `ThermalManagerService` has **no Thermal HAL**, so framework thermal mitigation (`thermalservice`) cannot subscribe to SoC skin temperatures.
- **eMMC Storage I/O (`/data/local/tmp`, `256 MB`):**
  - Sequential Write (`conv=fsync`): **`142 MB/s`** (`1.798 s`).
  - Cold Sequential Read (after `drop_caches=3`): **`155 MB/s`** (`1.650 s`).
  - Scheduler: `[bfq]`, `nr_requests=64` (note `init.qcom.power.rc` tuning `/sys/block/sda` has zero effect).
- **UI Rendering & Blur (`gfxinfo`, animations `0`):**
  - **Default (`disable_window_blurs=0`, `KawaseDualFilterV2` ON):**
    - `com.android.settings` (`116` frames): `9 (7.76%)` janky, `64 (55.17%)` legacy janky, `50th=24 ms`, `95th=40 ms`, **`99th=350 ms`**, `High input latency: 205`, `Slow issue draw commands: 9`.
    - `com.android.systemui` (`14` frames): **`8 (57.14%)` janky**, `71.43%` legacy janky, `50th=40 ms`, **`95th=105 ms`**.
  - **Blur Temporarily Disabled (`disable_window_blurs=1`):**
    - `com.android.systemui` (`13` frames): **`6 (46.15%)` janky**, `50th=34 ms`, `95th=61 ms` (`-41.9%` tail latency reduction, yet baseline CPU boost starvation from PowerHAL keeps 50th percentile >16.6ms).
- **Sleep / Wakeup / CPU Idle:**
  - `KEYCODE_SLEEP` -> `mWakefulness=Dozing` -> `KEYCODE_WAKEUP` -> `mWakefulness=Awake` works immediately.
  - During 12s screen-off idle (while USB `adbd` connected): `cpu0` C2 (`usage` `26,144 -> 27,392`, residency **`+8.64 s / 12 s` = 72% deep C-state residency**). Note `RPM Mode: vlow/vmin` stayed `0` while USB CDP cable kept host wake active; deep battery-only sleep drain requires a multi-hour unplugged test.

---

## 10. Confirmed Bugs and Reproduction Steps

All **18 confirmed bugs** (High, Medium, Low) with exact error messages, component names, log sources & timestamps, reproduction steps, severity ratings, causes, evidence, and fixes are documented in full in **[`BUGS.md`](BUGS.md)**.

Top critical/high-impact items in v4:
1. **`BUG-01` (High):** PowerHAL loads SDM660 `powerhint.json` instead of `powerhint_636.json` (`on late-fs` vs `on boot` race).
2. **`BUG-02` (High):** Missing `Thermal HAL` (`android.hardware.thermal`) causing `powerhal-libperfmgr` and `ThermalManagerService` listener failures.
3. **`BUG-03` (High):** No preinstalled Camera APK (`Aperture` overlay shipped without `Aperture` APK).
4. **`BUG-04` (High):** `build.prop` files (`system`, `product`, `system_ext`, `vendor`) packed with `0600` permissions + `ro.debuggable=1` / `ro.adb.secure=0`.
5. **`BUG-05` (High):** Kernel fuel-gauge selects `3000mah` batterydata curve on 4000mAh `tulip`, `bms/charge_full=0`.
6. **`BUG-06` (High):** Severe SystemUI/Settings UI jank (conflicting blur props + unboosted CPU/GPU).

---

## 11. Root Cause Analysis (Proven Causes vs Hypotheses)

### Proven Root Causes (100% Verified from Device/Logs)
1. **Why v4 now flashes & boots directly (fixed vs v3):** `super_dummy.img` / `unsparse_super_empty.img` replaced `whyred_cust` with `tulip_cust`, and `/system/build.prop` + `/product/etc/build.prop` updated `ro.build.version.security_patch` from `2026-08-01` to `2026-11-01` matching `boot.img` `OS_PATCH_LEVEL`.
2. **Why `PowerHAL` fails to apply SDM636 boosts & drops 5 nodes:** Proven timestamp ordering (`vendor.power-hal-aidl` starts at `late-fs` at `9.25s`, `init.device.rc` sets `vendor.powerhal.config` later at `on boot`) AND exact 14-node `dumpsys` match against `/vendor/etc/powerhint.json`.
3. **Why `Thermal HAL` fails in `PowerHAL` & `system_server`:** Proven complete absence of `android.hardware.thermal` binary and VINTF manifest entry.
4. **Why `init.qcom.power.rc` I/O & LPM writes have no effect:** Proven absence of `/sys/block/sda` and `/sys/module/lpm_levels/parameters/sleep_disabled` on this eMMC / 4.19 kernel.
5. **Why `system`/`product`/`system_ext` `build.prop` files fail non-root reads:** Proven `0600` POSIX mode in `stat` and `Permission denied` from `uid=2000`.
6. **Why Boot #1 logged >1,000 `idmap` errors while Boot #2 had `0`:** Proven stale `/data/resource-cache` FRRO cache during first boot over dirty-flashed v3, auto-healed once `idmap2d`/OverlayManager finished rebuilding `/data/resource-cache`.

### Hypotheses Requiring Further Source/Hardware Testing
1. **Battery data `3000mah` mismatch (`of_batterydata_get_best_profile`):** Likely caused by incorrect `qcom,batt-id-kohm` / missing `tulip` battery DTS profile in the shared `SouthWest-NG` `boot.img` tree (verify kernel DTS source).
2. **`thermal_zone20/26/27 -22` & `bpf_jit opcode f1`:** Caused by 4.19 DTS cooling state count mismatch and un-backported ARM64 `BPF_ATOMIC` JIT instructions in `SouthWest-NG` kernel source (verify kernel source & test backports).
3. **Unplugged Deep Sleep (`RPM vlow/vmin`) & Active SIM/Wi-Fi Data Stability:** CPU C2 deep idle works, but true `RPM vlow/vmin` sleep and RIL data/VoLTE stability require unplugged overnight & live SIM testing.

---

## 12. Recommended Fixes for Developers

All 13 concrete, copy-pasteable fixes (covering `PowerHAL`, `blur` props, `Camera` APK, `build.prop` `0644` permissions, `Thermal HAL`, `init.qcom.power.rc` `mmcblk0`, `Vibrator`, `IUsbGadget`, `vendor` `whyred` cleanup, audio XMLs, kernel batterydata/BPF/DTS, and SELinux policy) are provided in **[`RECOMMENDED_FIXES.md`](RECOMMENDED_FIXES.md)**.

---

## 13. Missing Diagnostics and Additional Tests Required

To complete final pre-release QA before marking `tulip` stable, the following tests could not be verified automatically in the current lab setup and are still needed:
1. **Active SIM Card Test:** Insert active SIM(s) -> verify VoLTE/VoWiFi registration, incoming/outgoing voice calls (earpiece, speakerphone, mic quality, proximity screen-off), SMS, and LTE mobile data handover.
2. **Active Wi-Fi Association & Bluetooth Media Test:** Connect to 2.4 GHz and 5 GHz WPA2/WPA3 routers (verify speed, DHCP, sleep retention) and stream A2DP/HFP audio over Bluetooth.
3. **Live Camera Capture/Video Test (after adding Aperture/GCam):** Verify back/front sensor switching (`internal/0..5`), autofocus, flash/torch sync, EIS/gyro, and 1080p HW video encode/decode (`OMX` / `Codec2`).
4. **Unplugged Deep Sleep & Battery Drain Test:** Disconnect USB (`adb` over Wi-Fi or post-sleep `dumpsys batterystats`), leave screen off 4–8 hours, verify `RPM Mode: vlow/vmin` counts increment cleanly and idle drain is `<1%/hr`.
5. **Cold Power-Off Boot & Clean Flash (`/data` Format) Verification:** Test full power-off cold boot timing and a clean-wiped SetupWizard flow + OrangeFox decryption behavior check.
6. **Outdoor GPS / GNSS TTFF Test:** Verify `gps` provider cold/warm Time-To-First-Fix outdoors.

---

## 14. Overall Stability Assessment

- **Overall Verdict:** **Bootable & Usable Early Beta (Major Progress over v3, Not Yet Daily-Driver Release Ready)**
- **What Improved:** v4 completely fixed the critical v3 installation blocker (`whyred_cust` -> `tulip_cust`) and Keymaster `-38` bootloop (`security_patch=2026-11-01`). Unmodified sideload succeeds (`179s`), both Boot #1 (`41.33s`) and Boot #2 (`44.51s`) boot deterministically with `SELinux Enforcing`, zero fatal crashes, zero tombstones, zero ANRs, and functional core HALs (Modem/RIL scanning, 2.4/5 GHz Wi-Fi scan, BT, 6 Camera HALs, 45 Sensor handles, Fingerprint HAL, Audio, Display, Storage `142/155 MB/s`, CPU max clocks `1.61/1.80 GHz`).
- **What Blocks Stable/Daily-Driver Release:**
  1. `PowerHAL` fails to load `powerhint_636.json` + background blur is forced ON -> heavy SystemUI/Settings UI stutter (`46–57%` janky frames).
  2. Missing `Thermal HAL` (`IThermal`) + broken `3000mah` batterydata profile + `0600` prop permissions + `ro.debuggable=1`/`ro.adb.secure=0`.
  3. No Camera app APK included out-of-the-box, and `/vendor` is at `100%` capacity (`0 MB` free) due to leftover `whyred` blobs.
