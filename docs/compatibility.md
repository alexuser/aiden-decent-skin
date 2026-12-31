# Compatibility

Aiden 0.1.0-alpha.2 is a self-contained skin under `skins/Aiden/`. It uses the
installed `skins/default/standard_includes.tcl` and native de1app APIs. It does
not source DSx2 code, hooks, settings, fonts, or saved setups. DSx2 is not an
installation prerequisite.

The wrapper checks Aiden modules, both bundled Inter fonts, and the native
include before it creates Aiden state or loads native code. There is no de1app
version lock or hash lock. This file check does not prove API compatibility.
The isolated tablet check used nightly de1app 1.46.1.329 on SM-X218U with
simulated BLE and USB disabled. Other builds need separate validation.

Aiden state and startup logs use `[data_directory]/Aiden`. Native profiles use
`[data_directory]/profiles`. The skin code directory is not a state store.
Native machine control, safety notices, history, advanced recipe editors,
maintenance, and plugins remain under de1app. Aiden bundles Inter fonts and its
listed icons. Native font and symbol fallback providers remain external.

Generated icon rasters cover 1280x800, 1920x1200, and 2560x1600. Asset
coverage does not prove layout or hardware behavior on each tablet.

Native BLE initialization occurs before skin loading. Aiden startup cannot
undo native connection behavior. The app can enter Idle on first connection.
The preview makes no asleep-at-launch guarantee. Live operation and updater
survival remain unvalidated.

## Native callbacks

Aiden uses the skin callback `skins_page_change_due_to_de1_state_change`
and delegates to `page_change_due_to_de1_state_change` first. The native
state, disconnect, and flow completion listeners stay registered to track
pending operations. The DUI show and hide callbacks control the refresh timer
and Android execution traces on `userdata_append`, `de1_comm`, and
`de1_ble_handler`. Those traces observe Stop acknowledgments. They never
replace a transport procedure. A gap in observation cannot confirm Stop.

## Native interface checklist

Review these interfaces when the native app changes. A file check alone cannot
detect a change to a command, callback, field, packet, or screen.

| Owner and interface | Use | If unavailable or uncertain |
| --- | --- | --- |
| Loader, `homedir`, `data_directory`, default `standard_includes.tcl` | Find native includes and create the Aiden data folder. | Stop startup. Preserve user files. |
| UI and wrapper, DUI page, canvas, font, item, add and show/hide actions | Mount Aiden controls. Add a return control to an existing `off` page. Provide missing operation pages with Stop. | Missing required UI support can prevent startup. The chooser requires native DUI. |
| Core, `de1::event::listener` with `on_all_state_change_add`, `on_disconnect_add` and `after_flow_complete_add` | Observe state and completion. Read `de1(state)`, `substate`, `current_context`, device handles, `timers`, frame, pressure, flow and final weights. | Missing evidence cannot establish completion. Unavailable measurements stay unknown. |
| Core, Android execution traces listed above | Read `cmdstack`, `previouscmd`, `wrote`, `suuid`, `cuuid_02` and `cuuid_0E`. Correlate the Idle write and fresh state/substate byte pair with the connection and request. | Keep Stop pending without proof. Never infer success from cached Idle. |
| Core, `start_espresso`, `start_flush`, `start_steam`, `start_water`, `start_next_step`, `start_idle`, `start_sleep` | Dispatch explicit requests. Check connection, GHC, stress test, scale and mode settings. Idle serves Stop or explicit Wake. | Reject missing commands. Treat a dispatch error as uncertain. A connected user can retry an unconfirmed Stop after two seconds. No timer sends Stop. |
| Core, `device::scale::tare`, `ble_connect_to_scale` | Read scale handle, weight, update time and configuration. Request tare or connection. | Report missing commands or telemetry. Apply native scale requirements. |
| Recipe, `profile_vars`, `profile::read_legacy`, `profile::filename_from_title`, `select_profile`, `profile::sync_from_legacy` | Read and apply native profile fields, title, filename, dose and temperature. Write copies in the native profiles directory. | Reject unavailable operations. A failed read does not authorize an edit. |
| Recipe and modes, `update_onscreen_variables`, `save_settings`, `settings_filename`, `send_de1_settings_soon`, `de1_send_steam_hotwater_settings` | Update profile or mode settings and request native save and transmission. Field definitions live in `aiden/modes.tcl`. | Report failures. A local save does not prove delivery. |
| Core and wrapper, `backup_settings`, `settings_optional_callback`, `fill_extensions_listbox`, `fill_skin_listbox`, `plugins::DYE::open` | Prepare native settings transactions, clear the optional callback and open native destinations. | Refuse unavailable routes or report the native error. DYE is optional. |

Native destinations include `off`, `saver`, `settings_1`, `settings_3`,
`settings_4`, `extensions`, `descale_prepare`, `history_viewer` and
`tabletstyles`. Aiden adds Stop to the group-head instruction pages
`ghc_espresso`, `ghc_steam`, `ghc_flush` and `ghc_hotwater`. An explicit
Stop there attempts to restore the visible observers before dispatch.
A screen failure must not suppress the request. Native code retains control
of warnings, history writes, calibration and machine state changes.
