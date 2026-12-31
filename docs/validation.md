# Validation status

**0.1.0-alpha.2 is a developer preview. It has no live machine validation.
App-update survival is untested.**

The tablet tests ran with BLE and USB disabled. Live Start, Stop, Stop retry,
GHC handoff and transport timing remain unverified. Profile writes, state-file
recovery and full rollback also need tests on the installed app.

Set `AIDEN_NATIVE_REFERENCE` to the nightly directory containing
`history_viewer.tcl` to include the optional native history check.
Run `python3 tools/check.py` with Tcl 8.5 or 8.6 and tcltest. Portable
tests use synthetic profiles and settings and fake native APIs. They cover
command guards, recipe precision and cancellation, workflows, native routes,
local file checks, and startup recovery. UI fixtures check native page routes,
disabled controls, Stop targets, and missing telemetry. Optional source tests
need local reference directories. Do not commit or distribute those files.
Run `python3 tools/native-interfaces.py --check` to verify the published
interface list against the Tcl source.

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
merge the upstream inclusion PR until those gates pass.

Release artifacts use an explicit file set. They include asset licenses and
exclude settings, profiles, history, device identifiers, private screenshots,
backups, and runtime logs.

## Samsung nightly screen test

The test covered local candidate `bcdb878c487b9fd49c89e4059726c29aa3508295`
for [de1app PR 386](https://github.com/decentespresso/de1app/pull/386).
On 2026-12-31 the test used SM-X218U at 1920×1200 with nightly 1.46.1.329.
The nightly source ZIP SHA-256
was `111592f87e5b7d10be8cc96ccfdcb1047c21705c846eb48ff0dcf9cec7002262`.
The test checked the deployed Tcl hashes against the local package.
Only default and Aiden skins were present. Android Bluetooth was off.
The isolated launcher disabled BLE and USB and invoked screen actions.
The test used the bundled Gentle and sweet profile for Recipe.
The trace counts refer to `userdata_append`, `de1_comm` and `de1_ble_handler`
in that order. Timer IDs apply only to this run.

| Page | Refresh timer ID | Aiden trace counts |
| --- | --- | --- |
| Home | 770 | 1, 1, 1 |
| Utilities | 788 | 1, 1, 1 |
| Machine | 824 | 1, 1, 1 |
| Native Devices (settings_4) | none | 0, 0, 0 |
| Profiles | 873 | 1, 1, 1 |
| Scale | 910 | 1, 1, 1 |
| Workflow | 950 | 1, 1, 1 |
| Graph | 990 | 1, 1, 1 |
| Mode settings for flush, steam and water | 1026, 1066, 1102 | 1, 1, 1 each |
| Recipe | 1151 | 1, 1, 1 |
| Native version page | none | 0, 0, 0 |
| Native chooser (tabletstyles) | none | 0, 0, 0 |
| Native off page after version acknowledgment | none | 0, 0, 0 |
| Home after return | 1400 | 1, 1, 1 |

No startup or runtime error file appeared during this pass. For this commit,
the desktop suite passed 285 tests on both Tcl 8.5 and 8.6. The DUI fixture
covered nine pages and 81 controls. Simulated tests covered group-head Stop,
explicit retry and state-file recovery.
