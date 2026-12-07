[🏠 Home](../../README.md) › [📚 English Docs](README.md) › **Whyred -> Tulip Porting & Fix Patch**

# Whyred-to-Tulip Porting & Post-ROM Fix Guide (`Redmi Note 6 Pro / tulip`)

[🇷🇺 Русская версия](../ru/WHYRED_TO_TULIP_PORTING_AND_PATCH.md) | **🇺🇸 English** | [📊 VoltageOS v4 Diagnostic Report](../reference/voltageos-v4/DEVELOPER_REPORT.md)

Technical reference, root-cause diagnostics, and recovery patch template for porting and running **Redmi Note 5 Pro (`whyred`)** Android 14–17 dynamic-partition ROMs on **Xiaomi Redmi Note 6 Pro (`tulip`, SDM636)**.

> [!NOTE]
> All measurements, log errors, partition sizes, and `update-binary` checks were empirically verified on a physical **`tulip`** (`Global`, 4 GB / 64 GB, `4.19.325` kernel) running **VoltageOS 6.0 (Android 17 / SDK 37)** and **OrangeFox R11.1**.

---

## 1. Can One Universal Recovery ZIP Run *Every* `whyred` ROM on `tulip`?

**Short answer: No — not without a `tulip` kernel (`boot.img`), `tulip` `vendor`, and `tulip_cust` super metadata.**

A post-flash recovery ZIP patch **can** automatically repair properties, `PowerHAL` boot timing, UI blur lag, eMMC `init.*.rc` paths, `security_patch` mismatch, and broken `0600` `build.prop` permissions — **but it cannot substitute hardware blobs or compiled kernel/HAL binaries**.

### Hardware & Partition Comparison (`whyred` vs `tulip`)

| Subsystem | Redmi Note 5 Pro (`whyred`) | Redmi Note 6 Pro (`tulip`) | What Breaks If Unported |
|---|---|---|---|
| **Retrofitted `super` (`cust`)** | `whyred_cust` (`872,415,232` B) | `tulip_cust` (`871,366,656` B) | `super_dummy.img` / `unsparse_super_empty.img` fails with `Error 1` in recovery. |
| **Display & Notch** | `1080x2160` (`18:9`), no notch | `1080x2280` (`19:9`), `88px` notch (`nt36672a` etc.) | Broken status bar padding or touch/panel failure without `tulip` DTB & overlays. |
| **GPU (`kgsl-3d0`)** | Often ships SDM660 `powerhint.json` (`647/465 MHz`) | Adreno 509 (`430 / 370 / 266 / 160 MHz`) | `EXPENSIVE_RENDERING` writes unsupported clocks; min GPU clock stuck at `266 MHz`. |
| **Storage Bus** | eMMC (`mmcblk0`) | eMMC (`mmcblk0`, `c0c4000.sdhci`) | Shared `init.qcom.power.rc` often targets `/sys/block/sda` (UFS) — silently ignored. |
| **Camera / Audio PA** | `whyred` sensors & PA | `tulip` sensors (`s5k2l7`/`s5k3T1`/etc.) + `tas2557` | Camera failure or `~31 MB` wasted on unused `libchromatix_whyred_*` in `/vendor/lib`. |
| **Recovery Required** | `whyred` dynamic recovery | **Dynamic OrangeFox / TWRP for `tulip`** | Non-dynamic recovery cannot map/flash logical `system`, `product`, `system_ext`, `vendor`, `odm`. |

---

## 2. Top Verified Boot & Lag Bugs (and Proven Fixes)

### Bug 1: `whyred_cust` vs `tulip_cust` in `super_dummy.img`
- **Cause:** ROM ZIP contains `super_dummy.img` / `unsparse_super_empty.img` generated for `whyred_cust`.
- **Fix:** Run [`scripts/patch_tulip_dynamic_rom.ps1`](../../scripts/patch_tulip_dynamic_rom.ps1) (or rebuild super empty metadata with `tulip_cust` = `871366656` B).

### Bug 2: Bootloop in `keymaster@3.0` (`Configure failed -38`)
- **Cause:** `ro.build.version.security_patch` in `/system/build.prop` and `/product/etc/build.prop` does not match `OS_PATCH_LEVEL` inside `boot.img` header (offset `44..47`, e.g., `2026-11`).
- **Fix:** Sync `ro.build.version.security_patch=YYYY-MM-01` across both prop files to match `boot.img`.

### Bug 3: Severe UI Jank — `PowerHAL` Timing Race (`late-fs` vs `on boot`)
- **Observed Symptoms (`dumpsys gfxinfo`, animations `0`):**
  - `SystemUI` shade: **`57.1%` janky frames** (`50th: 40 ms`, `95th: 105 ms` on a 60Hz `16.6 ms` budget).
  - `Settings` scroll: **`55.1%` legacy jank**, `99th percentile: 350 ms`.
- **Proven Root Cause:**
  1. `android.hardware.power-service.lineage.rc` starts `vendor.power-hal-aidl` during **`on late-fs`** (~9.2s into boot).
  2. `/vendor/etc/init/hw/init.device.rc` sets `vendor.powerhal.config "powerhint_636.json"` only in **`on boot`** (~15s into boot).
  3. Because the property is unset at `late-fs`, `libperfmgr` falls back to SDM660 `/vendor/etc/powerhint.json`, skipping `UClampTopAppBoost`, `SchedBoost`, `BigCoreCtlMinCpus`, `CPUBWMinFreq`, and `GPUMinClockMhz`, and pinning GPU min frequency at `266 MHz`.
  4. Forced `KawaseDualFilterV2` background blur (`ro.custom.blur.enable=true`, `persist.sysui.disableBlur=false`) further overloads Adreno 509 (disabling window blurs cuts `SystemUI` 95th percentile latency by **`41.9%`**, from `105 ms` to `61 ms`).

**Fix in Device Tree:**
```makefile
# device/xiaomi/tulip/vendor.prop (PRODUCT_VENDOR_PROPERTIES)
vendor.powerhal.config=powerhint_636.json
```
```prop
# device/xiaomi/tulip/system.prop (PRODUCT_SYSTEM_PROPERTIES)
ro.surface_flinger.supports_background_blur=0
ro.surface_flinger.blur_disabled_by_default=true
ro.custom.blur.enable=false
persist.sysui.disableBlur=true
```

### Bug 4: `init.qcom.power.rc` Targets Non-Existent `/sys/block/sda`
- **Fix:** Replace `/sys/block/sda/queue/*` with `/sys/block/mmcblk0/queue/*` and `cfq` with `bfq`.

### Bug 5: `build.prop` Repacked with `0600` (`-rw-------`) Permissions
- **Fix:** Apply `chmod 0644` and preserve SELinux contexts (`u:object_r:system_file:s0` / `u:object_r:vendor_file:s0`).

---

## 3. Post-Flash Recovery Patch (`tulip-post-rom-fix-patch.zip`)

Download `tulip-post-rom-fix-patch.zip` from **[Releases](https://github.com/Vektor010/bouquet-dynamic-partitions-fix/releases/latest)** or build it locally from [`patch_src/`](../../patch_src/META-INF/com/google/android/update-binary):

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build_tulip_post_rom_patch.ps1
```

**What [`patch_src/META-INF/com/google/android/update-binary`](../../patch_src/META-INF/com/google/android/update-binary) patches automatically:**
- Reads `OS_PATCH_LEVEL` directly from `/dev/block/bootdevice/by-name/boot` (offset `44..47`) and syncs `ro.build.version.security_patch` in `/system/build.prop` & `/product/etc/build.prop`.
- Sets `vendor.powerhal.config=powerhint_636.json` in `/vendor/build.prop` and adds an early `on init` trigger in `init.device.rc`.
- Switches `/sys/block/sda` -> `/sys/block/mmcblk0` (`bfq`) in `/vendor/etc/init/hw/init.qcom.power.rc`.
- Sets low-end Adreno 509 blur-off flags in `/system/build.prop`.
- Fixes `0600` -> `0644` permissions on all `build.prop` files.

> [!IMPORTANT]
> **Testing Notice:** Boot-header offset parsing (`2026-11`) and Unix `LF` script integrity were verified; the packaged `tulip-post-rom-fix-patch.zip` itself is marked experimental until recovery-flashed. Back up `boot`, `persist`, and EFS before flashing.

---

## 4. Issues That Must Be Fixed in ROM / Kernel Source (Not by a ZIP)

See the full audited reports in **[VoltageOS v4 Diagnostics](../reference/voltageos-v4/DEVELOPER_REPORT.md)**:
- Missing **`android.hardware.thermal` HAL** (`IThermal`) and **`IUsbGadget` HAL**.
- Missing **Camera APK** (`Aperture` RRO present without `Aperture` APK).
- Kernel DTS **batterydata mismatch** (`3000mah` curve on `4000mAh` `tulip`, `bms/charge_full=0`).
- Linux `4.19` **eBPF JIT** unsupported atomic opcode (`0xf1`) & `-22` thermal-zone cooling bindings.
- Leftover `~31 MB` of `libchromatix_whyred_*` filling `/vendor` to `100%`.
