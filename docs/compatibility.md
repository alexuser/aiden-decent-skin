# Compatibility

Aiden 0.1.0-alpha.2 is a self-contained skin under `skins/Aiden/`. It uses the
installed `skins/default/standard_includes.tcl` and native de1app APIs. It does
not source DSx2 code, hooks, settings, fonts, or saved setups. DSx2 is not an
installation prerequisite.

The wrapper checks Aiden modules, both bundled Inter fonts, and the native
include before it creates Aiden state or loads native code. Before mounting
Aiden, the wrapper also checks that the native flow-completion flag returns a
boolean. The remaining interfaces need testing on the installed build. The
isolated tablet check used nightly de1app 1.46.1.329 on SM-X218U with BLE and
USB disabled.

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
and execution traces on `userdata_append`, `de1_comm`, `de1_ble_handler` and,
when present, `::usb::_on_readable`. Aiden removes these traces on hide.
It does not replace native procedures.

A group-head Start followed by Stop can leave the machine in Idle without
a state change. Aiden queues one StateInfo check behind the Stop request.
On BLE, it checks the write acknowledgment and the subsequent read on the
same device. On USB, the serial adapter supplies no write acknowledgment
or request ID. Aiden observes the reader channel because the native USB
adapter omits the handle from the shared callback. A matching Idle frame
must arrive on that channel after the probe. This confirms the observed
state. It cannot identify which command caused a USB notification.

Cached Idle, a successful local write, or elapsed time alone cannot clear
Stop. A missing response leaves Stop unconfirmed. Aiden does not poll or
send another Stop automatically. If a USB probe has no reply, a new tap can
send Stop again. Aiden cannot attribute a delayed frame to the new request.
It keeps navigation locked while the outcome remains uncertain.

## Native interface checklist

Review these interfaces when the native app changes. A file check alone cannot
detect a change to a command, callback, field, packet, or screen.

| Owner and interface | Use | If unavailable or uncertain |
| --- | --- | --- |
| Loader, `homedir`, `data_directory`, default `standard_includes.tcl` | Find native includes and create the Aiden data folder. | Stop startup. Preserve user files. |
| UI and wrapper, DUI page, canvas, font, item, add and show/hide actions | Mount Aiden controls. Add a return control to an existing `off` page. Provide missing operation pages with Stop. | Missing required UI support can prevent startup. The chooser requires native DUI. |
| Core, `de1::event::listener` with `on_all_state_change_add`, `on_disconnect_add` and `after_flow_complete_add` | Observe state and completion. Read `de1(state)`, `substate`, `current_context`, device handles, `timers`, frame, pressure, flow and final weights. | Missing evidence cannot establish completion. Unavailable measurements stay unknown. |
| Loader and core, `::de1::event::apply::after_flow_complete_is_pending` | Check if a previous operation is still finalizing. | A missing command, error or invalid return opens recovery at startup. Look for the API name in `[data_directory]/Aiden/startup-error.txt`. If the interface fails after startup, Aiden treats finalization as pending. |
| Core, transport execution traces listed above | Read `cmdstack`, `previouscmd`, `wrote`, `suuid`, `cuuid_02` and `cuuid_0E`. Correlate the Idle write and fresh state/substate byte pair with the connection and request. | Keep Stop pending without proof. Never infer success from cached Idle. |
| Core, `start_espresso`, `start_flush`, `start_steam`, `start_water`, `start_next_step`, `start_idle`, `start_sleep` | Dispatch explicit requests. Read the machine policy from `::ghc_required`. Check connection, stress test, scale and mode settings. Idle serves Stop or explicit Wake. | Reject missing commands. Treat a dispatch error as uncertain. A connected user can retry an unconfirmed Stop after two seconds. No timer sends Stop. |
| Core, `device::scale::tare`, `ble_connect_to_scale` | Read scale handle, weight, update time and configuration. Request tare or connection. | Report missing commands or telemetry. Apply native scale requirements. |
| Recipe, `profile_vars`, `profile::read_legacy`, `profile::filename_from_title`, `select_profile`, `profile::sync_from_legacy` | Read and apply native profile fields, title, filename, dose and temperature. Write copies in the native profiles directory. | Reject unavailable operations. A failed read does not authorize an edit. |
| Recipe and modes, `update_onscreen_variables`, `save_settings`, `settings_filename`, `send_de1_settings_soon`, `de1_send_steam_hotwater_settings` | Update profile or mode settings and request native save and transmission. Field definitions live in `aiden/modes.tcl`. | Report failures. A local save does not prove delivery. |
| Core and wrapper, `backup_settings`, `settings_optional_callback`, `fill_extensions_listbox`, `fill_skin_listbox`, `plugins::DYE::open` | Prepare native settings transactions, clear the optional callback and open native destinations. | Refuse unavailable routes or report the native error. DYE is optional. |

The inventory below includes literal Tcl references and names formed from
known selectors. The runtime `::profile_vars` list supplies additional profile
keys. The transport traces require compatible `de1_comms`
and `de1_bluetooth` packages (requested version `1.1`). This inventory is a
source review aid. Test each interface on the installed build.

Run `python3 tools/native-interfaces.py --check` to check the list against
the source. If a change is intentional, run
`python3 tools/native-interfaces.py --write` and review the result.

<!-- BEGIN GENERATED NATIVE INTERFACES -->

#### Settings fields

- `::settings(advanced_shot)`
- `::settings(advanced_shot_tcl)`
- `::settings(current_frame_description)`
- `::settings(espresso_clock)`
- `::settings(espresso_temperature)`
- `::settings(final_desired_shot_weight)`
- `::settings(final_desired_shot_weight_advanced)`
- `::settings(flush_flow)`
- `::settings(flush_seconds)`
- `::settings(grinder_dose_weight)`
- `::settings(grinder_setting)`
- `::settings(history_saved)`
- `::settings(history_saved_shot_filename)`
- `::settings(hotwater_flow)`
- `::settings(minimum_water_temperature)`
- `::settings(original_profile_title)`
- `::settings(profile_editor)`
- `::settings(profile_filename)`
- `::settings(profile_has_changed)`
- `::settings(profile_title)`
- `::settings(profile_to_save)`
- `::settings(scale_bluetooth_address)`
- `::settings(settings_profile_type)`
- `::settings(should_save_history)`
- `::settings(start_espresso_only_if_scale_connected)`
- `::settings(steam_disabled)`
- `::settings(steam_flow)`
- `::settings(steam_temperature)`
- `::settings(steam_timeout)`
- `::settings(stress_test)`
- `::settings(water_stop_on_scale)`
- `::settings(water_temperature)`
- `::settings(water_time_max)`
- `::settings(water_volume)`

#### Machine and timer fields

- `::de1(app_autostop_triggered)`
- `::de1(cmdstack)`
- `::de1(connectivity)`
- `::de1(current_context)`
- `::de1(current_frame_number)`
- `::de1(cuuid_02)`
- `::de1(cuuid_0E)`
- `::de1(device_handle)`
- `::de1(final_espresso_weight)`
- `::de1(final_water_weight)`
- `::de1(flow)`
- `::de1(head_temperature)`
- `::de1(in_eco_steam_mode)`
- `::de1(pressure)`
- `::de1(previouscmd)`
- `::de1(scale_device_handle)`
- `::de1(scale_weight)`
- `::de1(state)`
- `::de1(steam_disable_toggle)`
- `::de1(steam_heater_temperature)`
- `::de1(substate)`
- `::de1(suuid)`
- `::de1(wrote)`
- `::timers(espresso_start)`
- `::timers(espresso_stop)`
- `::timers(flush_pour_start)`
- `::timers(flush_pour_stop)`
- `::timers(steam_pour_start)`
- `::timers(steam_pour_stop)`
- `::timers(water_pour_start)`
- `::timers(water_pour_stop)`

#### Other commands and variables

- `::android`
- `::backup_settings`
- `::ble_connect_to_scale`
- `::blt::vector`
- `::currently_connecting_scale_handle`
- `::data_directory`
- `::de1`
- `::de1::event::apply::after_flow_complete_is_pending`
- `::de1::event::listener::after_flow_complete_add`
- `::de1::event::listener::on_all_state_change_add`
- `::de1::event::listener::on_disconnect_add`
- `::de1_ble_handler`
- `::de1_comm`
- `::de1_num_state`
- `::de1_send_steam_hotwater_settings`
- `::de1_state(Idle)`
- `::de1_substate_type_description`
- `::de1_substate_types`
- `::device::scale::_last_weight_update_time`
- `::device::scale::is_reporting`
- `::device::scale::saw::on_hotwater_start`
- `::device::scale::tare`
- `::dui`
- `::espresso_elapsed`
- `::espresso_flow`
- `::espresso_flow_goal`
- `::espresso_flow_weight`
- `::espresso_pressure`
- `::espresso_pressure_goal`
- `::espresso_state_change`
- `::espresso_temperature_basket`
- `::espresso_temperature_goal`
- `::espresso_weight`
- `::fill_extensions_listbox`
- `::fill_skin_listbox`
- `::font`
- `::ghc_required`
- `::hide_android_keyboard`
- `::homedir`
- `::idle_next_step`
- `::image`
- `::nextpage(machine:off)`
- `::page_change_due_to_de1_state_change`
- `::plugins::DYE::open`
- `::profile::filename_from_title`
- `::profile::read_legacy`
- `::profile::sync_from_legacy`
- `::profile_vars`
- `::save_settings`
- `::select_profile`
- `::send_de1_settings_soon`
- `::set_hotwater_flow_rate`
- `::settings`
- `::settings_filename`
- `::settings_optional_callback`
- `::skins_page_change_due_to_de1_state_change`
- `::start_espresso`
- `::start_flush`
- `::start_idle`
- `::start_next_step`
- `::start_sleep`
- `::start_steam`
- `::start_water`
- `::timers`
- `::update_onscreen_variables`
- `::usb::_on_readable`
- `::usb::buffers`
- `::userdata_append`
- `::vector`
- `::winfo`

<!-- END GENERATED NATIVE INTERFACES -->

## Native pages

Native destinations include `off`, `saver`, `settings_1`, `settings_3`,
`settings_4`, `extensions`, `descale_prepare`, `history_viewer` and
`tabletstyles`. Aiden adds Stop to the group-head instruction pages
`ghc_espresso`, `ghc_steam`, `ghc_flush` and `ghc_hotwater`. An explicit
Stop there enables observation before dispatch. Aiden sends the request
before loading Home. A native warning takes priority over Home.
A screen failure must not suppress the request. Native code retains control
of warnings, history writes, calibration and machine state changes.
