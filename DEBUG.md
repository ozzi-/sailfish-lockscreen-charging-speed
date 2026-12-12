# Debugging: turtle/hare icon not visible

This branch (`bionic/debug-icons`) adds detailed logging to the charging-speed
patch so we can find out why some users (e.g. the C2 community phone) don't see
the icon. It logs to the phone's **systemd journal** with the prefix
`[charging-speed]`.

## What gets logged

- Component load: battery feature, visibility, size, `displayMode`, `iconPath`
- `chargerStatus` / `isCharging` changes
- Settings changes: `displayMode`, `iconPath`, `slowWatts`, `fastWatts`, `enabled`
- On every charging sample: watts, `slow`/`fast`, thresholds, mode, icon visibility
- **Speed icon**: `Image.status` (0=null, 1=ready, 2=loading, **3=error**),
  `source`, `visible`, position (x/y), and size — plus when visibility flips

> `Image.status == 3` on the speed icon means the PNG failed to load → usually
> the `iconPath` is wrong for that install. `status == 1` means it loaded fine,
> so the problem is elsewhere (visibility/mode).

## Install the debug patch

Easiest: give the app/volunteer `debug/charging-speed-debug.zip` (Web Catalog /
manual format, no `patch.json`).

Manual install on the phone:
```sh
# as root
mkdir -p /usr/share/patchmanager/patches/charging-speed-debug
cd /usr/share/patchmanager/patches/charging-speed-debug
unzip /path/to/charging-speed-debug.zip
```
then **Settings → Patchmanager → charging-speed-debug → Apply** (or Unapply the
normal one first).

(Or rebuild from source: `diff -u ref/BatteryStatusIndicator.qml.orig src/BatteryStatusIndicator.qml > patch/unified_diff.patch`.)

## Capture the log

### Easiest: on-screen in the Patchmanager settings (no SSH/journal needed)

This debug build also accumulates every log line into the shared config and
shows it live on the **Patchmanager settings page** for the patch, under a
"Debug log" section (auto-refreshes every second, with a Clear button). Open
**Settings → Patchmanager → Lockscreen charging speed** and scroll to the bottom.

- **Log has entries** → the patch IS running inside lipstick; read the sample
  lines to see `iconPath`, `Image.status`, watts, thresholds, and speed-icon
  visibility/position.
- **Log stays EMPTY** → the component never executed, i.e. the patch was **not
  applied** to lipstick (the settings page always loads regardless). That's an
  apply/overlay failure, not an icon or sensor problem.

### Alternative: systemd journal (needs root)

On the phone (SSH in as `defaultuser`, then `devel-su`):
```sh
# live:
journalctl -f | grep '\[charging-speed\]'
```
While charging / toggling the display mode in the settings, watch the output.

To dump it to a file (anywhere writable on the phone) and pull it off:
```sh
journalctl --no-pager | grep '\[charging-speed\]' > /home/nemo/charging-speed-debug.log
```
Then from a machine with SSH: `scp defaultuser@<phone>:/home/nemo/charging-speed-debug.log .`

> The journal survives reboots, so capture can happen after the fact too.

## What to send

- The `charging-speed-debug.log`
- Device model + Sailfish build (Settings → About → `ssu -s` / `version --long`)
- Which display mode was selected
- Whether the Exact-Watts number / Status label show, or nothing at all
- A screenshot if possible
