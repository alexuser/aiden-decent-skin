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
