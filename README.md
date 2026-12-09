# Lockscreen charging speed (Sailfish OS 5.2)

A [Patchmanager](https://github.com/sailfishos-patches/patchmanager) patch that shows the **live charging wattage** on the battery indicator that appears on the **lockscreen** (and the top status bar) whenever a charger is connected — instead of only the battery percentage.

- In Exact-Watts mode the number is shown plainly: `42% 12.4W` (computed from the battery's `current_now` × `voltage_now`).
- Classification: `42% Slow` at/below the **slow threshold**, `42% Fast` at/above the **fast threshold**, otherwise `42% Charging`. The two thresholds are **independent** (defaults fast 10 W, slow 6 W); slow cannot exceed fast — **set them equal to remove the middle/charging state** — and fast has a **4 W minimum**.
- Three **display modes** (toggle in settings): **Exact Watts** (plain number), **Status label** (`Slow` / `Normal` / `Fast`), or **Icons** (turtle below the fast threshold, hare at/above).
- Threshold sliders appear only where they're used: both in Status-label mode, just fast in Icons mode, none in Exact-Watts mode.
- Both thresholds and the display mode are configurable in the settings page; slow cannot exceed fast (equal = no middle state), fast has a 4 W minimum, and all settings persist across reboots.

Built against the Jolla Phone 2026 / Sailfish OS 5.2 power-supply layout (`battery/current_now`, `battery/voltage_now`). The path is configurable if your device differs.

## Screenshots

| Lockscreen · wattage | Patch details |
|---|---|
| <img src="screenshots/lockscreen-charging.png" width="260" alt="Lockscreen showing live wattage while charging"> | <img src="screenshots/lockscreen-fast-charging.png" width="260" alt="Patchmanager patch details page"> |
| Settings · live preview | Icons · turtle / hare |
| <img src="screenshots/settings-preview.png" width="260" alt="Patchmanager settings page with live preview"> | <img src="screenshots/icons-mode.png" width="260" alt="Icons mode with turtle/hare"> |

The battery indicator shows e.g. `42% 6.1W` while a charger is connected in Exact-Watts mode, or a turtle/hare in icon mode; it turns accent-coloured above the *fast* threshold. On the Patchmanager detail page you get a live preview plus toggles for the display mode, the fast/slow thresholds and the refresh interval.

## Resource use (low CPU)

The wattage is read **only while a cable is attached** (gated on the battery's own "connected" state) and only **once every few seconds** (default 4 s, configurable). Two tiny sysfs files are fetched asynchronously with a sliding average over the last ~5 samples, so the number is stable. When unplugged, or when the indicator isn't shown, the timer is stopped = **near-zero CPU**.

- no extra daemon, no D-Bus polling, no continuous monitoring
- reads stop (timer off) when the charger is disconnected or the view is hidden
- paused under Power-save mode too

## What's patched

| File | Change |
|---|---|
| `/usr/lib64/qt5/qml/Sailfish/Lipstick/BatteryStatusIndicator.qml` (aarch64; `/usr/lib/qt5/...` on 32-bit) | Adds a low-frequency `Timer` + sysfs reader and a `Nemo.Configuration` settings group; appends the wattage / Charging text to the battery % and recolours for fast charging. |

This is the exact component Jolla uses for the battery icon in the status bar and lockscreen, so the change shows in the same place the percentage already appears.

## Install (Patchmanager — recommended)

The `patch/` directory *is* the Patchmanager patch.

1. Make sure **Patchmanager** is installed (SailfishOS:Chum GUI → install Patchmanager; or OpenRepos via Storeman).
2. Copy this folder onto the phone, e.g.
   ```
   scp -r patch nemo@<phone>:~
   ssh nemo@<phone> "devel-su cp -r patch /usr/share/patchmanager/patches/charging-speed"
   ```
   So the result is `/usr/share/patchmanager/patches/charging-speed/{patch.json,unified_diff.patch,main.qml}`.
3. Open **Settings → Patchmanager**, you should see *Lockscreen charging speed*. Tap it → **Apply**.
4. Opening the patch shows a settings page (live preview, exact-Watt toggle, fast threshold, refresh interval) and **restarts Lipstick** (your apps close, the screen re-appears).

> Tip: the patch is `compatible` with **5.2.0.22** (the build it was verified on). If you're on a different SFOS build and the underlying `BatteryStatusIndicator.qml` hasn't changed, enable *"Allow incompatible patches"* in Patchmanager settings (or add your version to the `compatible` list in `patch.json`).

## Uninstall

Settings → Patchmanager → *Lockscreen charging speed* → **Unapply**. Optionally remove the folder again.

## Alternative: install as an RPM

For install/uninstall via the package manager (e.g. Storeman / zypper):

```
sfdk tools install ...                     # once, if not present
mb2 -t SailfishOS-5.2.0.18-aarch64.default build rpm/   # builds charged-speed-<v>.aarch64.rpm
```

The RPM just drops the patch folder into `/usr/share/patchmanager/patches/` and `Requires: patchmanager`. Apply/unapply in Patchmanager as above; `rpm -e` removes the files.

## Notes & caveats

- **Not hardware-verified by me.** I built + syntax-checked it against the official `BatteryStatusIndicator.qml` and reused the same QML/sysfs technique as the established working *Powerdrain on Statusbar* patch (`nephros-patch-powerdrain`), which is confirmed on the Jolla Phone 2026 with 5.2. Please test on your device and adjust the data-source path in the settings page if the reading stays blank.
- Watts here = power actually delivered to the cell (`V_battery × I_battery`). It is *not* the USB input power, which is higher (charging overhead).
- "Fast" is a simple wattage threshold; real USB-PD/QC classification is hardware-specific, so treat it as a hint, not a guarantee.
