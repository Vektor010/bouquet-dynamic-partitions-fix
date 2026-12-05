# Ready-to-Use Porting Patches & Config Templates (`VoltageOS v7` / `v8` Baseline)

This directory contains verified configuration files, init snippets, build properties, and cleanup scripts extracted from our **VoltageOS 6.0 `tulip` (`v7`, `SanKernel 1.2.1`)** device audit, ready to drop into your `device/xiaomi/tulip` tree or ROM repack workflow.

| File | Target Location in Device Tree / ROM | Purpose |
|---|---|---|
| [`tulip_tree_properties.prop`](tulip_tree_properties.prop) | `system.prop`, `vendor.prop`, `BoardConfig.mk` | Disables blur on Adreno 509, enables USAP pool, sets `SDM636` identity, fixes `PowerHAL` config race, enables `WITH_DEXPREOPT`, and cleans `BOARD_KERNEL_CMDLINE`. |
| [`powerhint_636.json`](powerhint_636.json) | `/vendor/etc/powerhint_636.json` | Clean `"Paths": [...]` array schema for AIDL `libperfmgr` with `160 MHz` GPU idle floor, `630 MHz` GPU OC ceiling (`overclock.gpu=1`), and no failing `core_ctl` writes on `SanKernel`. |
| [`init.qcom.power.tulip.snippet.rc`](init.qcom.power.tulip.snippet.rc) | `/vendor/etc/init/hw/init.qcom.power.rc` | Tuned `schedutil` (`up=0`, `down=20000`) for both clusters + optimized eMMC `mmcblk0` settings (`mq-deadline`, `nr_requests 64`, `read_ahead_kb 512`, `rq_affinity 2`, `iostats 0`). |
| [`thermal-engine-tulip.conf`](thermal-engine-tulip.conf) | `/vendor/etc/thermal-engine.conf` | Real `tulip` (`tsens_tz_sensor1..12` + `quiet_therm`) thermal config to replace the empty `84`-byte stub so sustained CPU load cannot climb unthrottled past `80°C`. |
| [`clean_whyred_bloat.sh`](clean_whyred_bloat.sh) | Unpacked `/vendor` and `/product` before repacking | Safely removes proven unused `whyred` camera `.so` files and `*__voltage_whyred*` product overlays without deleting required `/vendor/etc/init/bouquet/tulip.rc`. |

> [!TIP]
> New to porting ROMs on Redmi Note 6 Pro? Start with the step-by-step beginner guide:
> - **[Русская инструкция (Как сделать порт уровня v7)](../../docs/ru/PORTING_TO_V7_BEGINNER_GUIDE.md)**
> - **[English Beginner Guide (How to Port a ROM to v7 Quality)](../../docs/en/PORTING_TO_V7_BEGINNER_GUIDE.md)**
