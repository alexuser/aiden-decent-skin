# Validation status

**0.1.0-alpha.2 is a developer preview. Normal extraction remains unverified.
App-update survival is untested.**

Isolated tablet runs disabled BLE and USB. See the attended test below for live operation limits. Profile writes, state-file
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

## Offline checks for de1app #386

A host test used the native queue, USB reader, serial adapter and
`ghc_required` from de1app `6b42fe8`. A pipe supplied a simulated Idle
frame. The request stayed pending after the local write and cleared after
the frame. A separate run used simulated Apple BLE callbacks. Neither
run established how a particular firmware version responds to a repeated
StateInfo subscription.

An isolated host run of `start_app_update` used a local manifest and one
replacement image. It preserved the skin files and sample settings,
profile, History and Aiden state. The updater changed its in-memory screen
dimensions from 1920×1200 to 1280×800. Check the layout and chooser after
restart on the Samsung. This run did not test an installed app update.

## Pending checks for de1app #386

Record the app and skin commits, machine model, connection type, and native
group-head setting for each run. Use an attended machine. Keep physical Stop
available. End the test if the machine does not respond as expected.

| Check | Evidence to record |
| --- | --- |
| Group-head instructions | On a machine that requires the group head, tap Start and then Stop without pressing the group head. Check for a single Stop request before the screen changes. Verify that the app confirms Idle and unlocks navigation without a second tap. Repeat on each available BLE and USB platform. |
| Heating | Check Stop during heating. Record the machine response and the return to Idle. |
| Flow | Check Stop during a supervised pour. Verify that flow ends and the app shows the machine state. Keep the connection intact. |
| Normal extraction | Use a prepared shot. Check the target stop, final weight, result screen and saved History entry. |
| App update | Use a separate installation with sample data. Record both versions. Apply the native update. Check the selected skin, profile, bookmarks, History and return to the native chooser. |

A simulated transport run cannot verify firmware responses or physical Stop.
Do not induce a disconnect during flow.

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

## Follow-up on e27a28a

On December 31, 2026, the Samsung SM-X218U ran the isolated nightly
1.46.1.329 at 1920×1200 with the default skin and Aiden. All 1,423 files
on the tablet matched the package manifest and commit
`e27a28a0de724fe9d3833def8f7a3c57dcb1dbfe`.
The source nightly ZIP SHA-256 was
`8c2e4a3b5cb9e95b31a05b65774eb71c91e75530bb0f82f901f4c6c9c80ca70e`.
Android Bluetooth was off. The test launcher disabled BLE and USB.

The test visited all nine Aiden pages and all three mode editors.
The four native group-head instructions showed a red Stop control.
The fallback espresso page showed a full-screen red Stop control.
Tapping Stop on the fallback and group-head espresso pages returned to
Home and reported that no operation was active. Neither test sent a
physical command. The guarded refusal produced an expected diagnostic.

From the fallback off page, the tester tapped **Choose a skin**, **OK**,
**Cancel** on the native app settings page, then **Return to Aiden**.
This verified the chooser and return path without switching skins.
All 12 recorded native page samples had no timer and no traces.
One Home transition initially showed a timer without traces. At the
next sample, 350 ms later, the same timer had one trace per command.
All 29 other Aiden samples showed one timer and one trace per command.

The isolated launcher and files were removed. The original app reconnected
to the machine and scale. No physical Stop, brewing, profile writes,
app update, rollback or 1280×800 device test was performed.
Later UI changes require another device check.

## December 31 follow-up for issue #1

The supervised connection check used `fa93201` on the Samsung. The DE1
reported ready. Aiden and DSx2 showed the same cup weight. Aiden tracked
the weight change when the cup was removed. No flow was requested.

The desktop nightly 1.46.1.329 rendered nine pages at 1280×800 on
`201e09f`. The Stop waiting and retry views used simulated data.
A disposable skin switch from `8cd6d6a` to `201e09f` and back preserved
the hashes of 43 bundled profiles, a test history file and the favorites
file. This check did not test the app updater.

On the same nightly, all 1,423 skin files on the isolated Samsung matched
the package for `866b6b5`. The test settings specified 1920×1200 after
an initial launch without screen dimensions failed in DUI. The second
launch reached all nine Aiden pages across two profiles. A scripted
recipe correctly refused a direct edit. A standard recipe showed an
empty dose field with a ratio hint. The All and Favorites filters showed
the selected tab. Native espresso and group-head pages had no Aiden
refresh timer or execution traces. DSx2 reconnected to the DE1 and scale
after cleanup. The graph rounding fix and refreshed chooser thumbnails
postdate this tablet run.

## Attended checks on 92819f6

The Samsung ran a temporary copy of nightly 1.46.1.329 with Bluetooth on.
All 1,423 installed skin files matched the package built from `92819f6`.
The machine reported Idle and Ready. Aiden tracked a cup on the scale.
Opening Profiles and tapping Cancel preserved the selected profile.

The operator tested espresso without a portafilter, flush, hot water and
steam. The operator stopped the operations early. The app observed each
mode and the return to Idle. The operator confirmed both tablet Stop
and group-head Stop during the flush checks. One logged flush Stop
request preceded the Idle event by 146 ms. This single observation does
not establish a transport timing guarantee.

The first interrupted espresso produced a History v2 record. The temporary
installation lacked the legacy history directory. After the tester created
that directory, a second interrupted espresso produced both file formats.
The native History page listed both entries. These test records were in
the disposable app only.

This run did not test extraction with coffee, automatic stopping at target
weight, recovery from an unacknowledged Stop, or an app update. Do not
interrupt Bluetooth during flow to force a retry. Later changes to the
disconnect warning, navigation, chart labels and sheet layout need their
own device check.
