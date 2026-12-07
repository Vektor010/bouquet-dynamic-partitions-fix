# Tulip Firmware Benchmark Methodology, Unmeasurables & Checklists

## 1. Metrics NOT Measurable via ADB Alone (External Hardware Required)

Do **not** claim or approximate these from `dumpsys input`, `dumpsys gfxinfo`, or `SurfaceFlinger`:

| Metric | Why ADB Cannot Measure It | Status in Manifest | Required Hardware |
|---|---|---|---|
| **Touch-to-photon latency** | ADB sees `am start` or kernel/SurfaceFlinger timestamps, not physical touch contact or LCD pixel response / backlight scanout. | `NOT_MEASURED` | 240 fps (or higher) camera |
| **LCD pixel transition (GtG / MPRT)** | Software cannot see physical liquid-crystal switching speed or motion blur. | `NOT_MEASURED` | High-speed camera + photodiode + oscilloscope |
| **Backlight PWM flicker & modulation** | Controlled at hardware/PMIC driver frequency; sysfs reports target brightness level, not optical ripple. | `NOT_MEASURED` | Photodiode + oscilloscope |
| **Skin chassis hotspot feel** | `quiet`/`skin` thermistors are internal PCB estimates, not exact back-glass/frame external touch temperature. | Measured as internal sensor only | Calibrated IR camera / thermocouple |
| **Audio analog noise / THD+N** | Software mixer dumps cannot verify analog DAC distortion or speaker clipping. | `NOT_MEASURED` | Audio analyzer / calibrated mic |

---

## 2. 240 fps Touch-to-Photon Measurement Protocol

<a id="240fps-touch-to-photon"></a>

1. **Setup:**
   - Mount Redmi Note 6 Pro (`tulip`, 60 Hz panel = `16.67 ms` per display refresh) on a flat, well-lit surface.
   - Mount an external camera capable of true **240 fps** (every frame = `4.167 ms`, or **480/960 fps** if available; verify it is real native high-speed video, not interpolated) pointed perpendicularly at the screen + finger/stylus tip.
   - Lock exposure/shutter speed manually (`<= 1/1000 s`) to eliminate motion blur on the moving finger.
   - Ensure ROM runs strict stock settings (`1.0x` animation scales, identical navigation mode, identical manual brightness).
2. **Test Action (Scroll & Tap):**
   - **Tap response:** Open a high-contrast app button (e.g. Calculator digit or Settings row) and execute **N = 20** distinct taps separated by `>= 2 s`.
   - **Drag response:** Drag a long list (Settings or Contacts) continuously so the finger and scrolled content are both sharp in frame.
3. **Frame-by-Frame Extraction (in Avidemux / VirtualDub / DaVinci):**
   - Record $F_{\text{touch}}$: the **first frame** where the finger/conductive stylus physically makes contact with the cover glass (shadow closes / tip flattens).
   - Record $F_{\text{photon}}$: the **first frame** where the target UI pixel visibly begins changing state (ripple/highlight/pixel shift).
   - Compute latency per trial:
     $$\text{Latency (ms)} = (F_{\text{photon}} - F_{\text{touch}}) \times \frac{1000}{\text{fps}}$$
   - For `240 fps`: `1 frame = 4.167 ms`.
4. **Statistical Reporting:**
   - Report `N = 20` raw frame deltas alongside `median`, `p90`, `p95`, and `95% bootstrap CI`. Note `16.67 ms` phase quantization from the 60 Hz panel.

---

## 3. Pre-Run Checklist (Run Before Every Firmware Session)

- [ ] **Screen unlocked & awake:** Lock screen PIN/pattern removed or unlocked; `dumpsys window` shows no active keyguard.
- [ ] **Battery & Charging:** Battery `30%–98%`. Ideally use **wireless ADB (`adb tcpip`) + unplugged USB** during timed measurements so charging heat and power-HAL USB boost never skew results (otherwise pass `-AllowCharging` and treat charging as an explicit variable).
- [ ] **Stock animation & blur state:** `window_animation_scale=1.0`, `transition_animation_scale=1.0`, `animator_duration_scale=1.0`, `disable_window_blurs=0` (or explicit `-AllowNonStockExperiment`).
- [ ] **Manual brightness locked:** Auto-brightness OFF (`mode=0`), exact same numeric `screen_brightness` across Firmware A and B.
- [ ] **Radio & Notification silence:** Airplane Mode ON (`1`), DND ON (`zen_mode >= 1`), background sync / Play Store auto-updates idle.
- [ ] **Navigation mode identical:** Both ROMs set to exact same `navigation_mode` (`gestural` vs `3button`).
- [ ] **Dexopt settled:** No active `dex2oat` / `artd` processes; `dumpsys package` compile status logged (`speed-profile` / `speed` parity checked!).
- [ ] **Baseline temperature cooled:** Reference thermal zone (`quiet` / `skin`) `<= 38.5 C` before starting and before every measured block.
- [ ] **Same script seed & `N >= 20`:** Keep `WarmupRuns=3`, `Iterations=20`, identical `RandomSeed`.

---

## 4. Suspiciously-Good-Results Audit Checklist (Red Flags)

Verify every claim against raw artifacts whenever Firmware B looks dramatically faster or smoother than Firmware A:

- [ ] **Animation masking check:** Did someone set `0.5x` or `0x` animation scales? Check `env_snapshot.json` (`scale_*`) and `preconditions.txt`.
- [ ] **Hidden blur override check:** Did one ROM disable blur via `disable_window_blurs=1` or `ro.surface_flinger.supports_background_blur=0`? If intentional, compare it honestly as an experimental difference, not an "apples-to-apples" stock gain.
- [ ] **Fake cold start check:** Did `am_start.txt` show `LaunchState: WARM` or `HOT` inside a `COLD` block? Did one ROM use `-ColdStrategy Reboot` or `DropCaches` while the other only ran `am force-stop` (leaving page cache warm)?
- [ ] **Silent failure filtering check:** Check `validation_summary.fail_count` in `manifest.json`. Did `gfxinfo` return `Total frames rendered: 0` on one ROM and get hidden as `0%` jank? (Our validator converts `0 frames` to `FAIL`.)
- [ ] **Dexopt mismatch check:** Compare `dexopt` status in `env_snapshot.json` (`verify` vs `speed-profile` / `speed`). Uncompiled APKs always lose `am start` until background dexopt finishes!
- [ ] **Thermal & charging skew check:** Compare `temp_trace_1hz.csv` starting/peak temperatures across Firmware A and B. Was one run started `6 C` hotter or tested while USB fast-charging warmed the PMIC?
- [ ] **Single-sample outlier / low `N` check:** Never declare a winner from `N < 20`, overlapping 95% bootstrap CIs, or `Mann-Whitney p >= 0.05` with negligible Cliff's delta.
- [ ] **Two-run repeatability gate:** Run the **same firmware twice** (`Run A1` vs `Run A2`) and run `Analysis.ps1`. If `median_b_in_ci_a == false` or `ci_overlap == false` on the same ROM, fix environmental drift (temperature/dexopt/background apps) before comparing two different ROMs!
