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
physical machine. It did not validate profile apply, copy, reset, Start, Stop, or transport timing.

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

## Samsung test record for issue #1

On 2026-12-31 the isolated test used the default skin and Aiden at 1920×1200,
without DSx2. The nightly archive SHA-256 was
`d8fa0e7e96216b591aa13f9a8681771c58118e62c34a828d8b0951f4c4f177e0`.
The launcher disabled both transports. These are observations from the
tablet interpreter. The timer identifiers apply to this run only.

| Page in visit order | Refresh timer | Aiden traces on userdata_append, de1_comm, de1_ble_handler |
| --- | --- | --- |
| aiden_home | after#588 | 1, 1, 1 |
| aiden_utilities | after#697 | Not recorded here |
| off | none | 0, 0, 0 |
| tabletstyles | none | 0, 0, 0 |
| settings_4 | none | Not recorded here |
| off | none | 0, 0, 0 |
| aiden_home | after#1016 | 1, 1, 1 |

The tablet check preceded the follow-up changes to Stop, recovery and
existing native page handling. The Tcl tests cover those changes with
simulated inputs. They do not establish physical Stop timing.

## Issue 1 follow-up on the Samsung

The local candidate for [de1app PR 386](https://github.com/decentespresso/de1app/pull/386)
was `bcdb878c487b9fd49c89e4059726c29aa3508295`. On 2026-12-31 the test used
SM-X218U at 1920×1200 with nightly 1.46.1.329. The nightly source ZIP SHA-256
was `111592f87e5b7d10be8cc96ccfdcb1047c21705c846eb48ff0dcf9cec7002262`.
The test checked the deployed Tcl hashes against the local package.
Only default and Aiden skins were present. Android Bluetooth was off.
The isolated launcher disabled BLE and USB and invoked screen actions.
The test used the bundled Gentle and sweet profile for Recipe.

| Page | Refresh timer ID | Execution traces in the order listed above |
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

No startup or runtime error file appeared during this pass. The desktop
suite passed 285 tests on both Tcl 8.5 and 8.6. The DUI fixture covered
nine pages and 81 controls. Simulated tests cover group-head Stop, explicit
retry and state-file recovery. This screen check does not verify those
behaviors on a live machine, profile writes, heater operation or app updates.
