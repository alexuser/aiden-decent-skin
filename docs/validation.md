# Validation status

**0.1.0-alpha.2 is a developer preview. It has no live machine validation.
App-update survival is untested.**

Set `AIDEN_NATIVE_REFERENCE` to the nightly directory containing
`history_viewer.tcl` to include the optional native history check.
Run `python3 tools/check.py` with Tcl 8.5 or 8.6 and tcltest. Portable
tests use synthetic profiles and settings and fake native APIs. They cover
command guards, recipe precision and cancellation, workflows, native routes,
local file checks, and startup recovery. UI fixtures check native page routes,
disabled controls, Stop targets, and missing telemetry. Optional source tests
need local reference directories. Do not commit or distribute those files.

The isolated tablet check used SM-X218U and nightly de1app 1.46.1.329. The test
launcher disabled BLE and USB. The tablet opened the profile browser and
showed the Aiden thumbnail in the native chooser. The refresh timer and
all three Android transport traces stopped on the native pages. Returning
home restored one timer and one trace on each transport command. These
traces do not prove machine or scale connection. The check did not use a
physical machine. It did not validate Start, Stop, or transport timing.

The alpha.1 archive is historical. On 2026-10-03, an earlier private tablet
check covered skin selection, profile preview, draft cancellation, workflow
preview, graph detail, and native return. Withholding the old dependency
manifest opened recovery. The test had no machine connection and used a private
startup wake guard. Those results do not validate the alpha.2 loader or live
operation.

Before a stable release, complete attended espresso, flush, steam, and hot
water tests. Check UI and physical Stop, scale loss and settling, disconnect
and reconnect, GHC handoff, safety notices, post-shot preparation, and saved
results and history. Each next operation still needs an explicit Start. Test
removal and rollback. Test real app updates and user data preservation. Do not
merge the upstream inclusion draft until those gates pass.

Release artifacts use an explicit file set. They include asset licenses and
exclude settings, profiles, history, device identifiers, private screenshots,
backups, and runtime logs.
