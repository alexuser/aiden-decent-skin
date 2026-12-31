# Changelog

## 0.1.0-alpha.2 (candidate)

Made Aiden a self-contained skin. It loads native default includes and checks
its own modules and bundled fonts. It no longer loads DSx2 code or requires a
pinned de1app version or file hash. It stores Aiden state under
`[data_directory]/Aiden` and uses native profiles under
`[data_directory]/profiles`. Aiden workflows remain available. DSx2 saved
setups are not included.

An isolated SM-X218U check on nightly de1app 1.46.1.329 verified startup and
hide/resume with simulated BLE and USB disabled. No physical machine test was
completed. Live operation and app-update survival remain unvalidated.

## 0.1.0-alpha.1

Initial developer preview: independently selectable Aiden skin with pinned DSx2
library dependency and isolated skin preferences. Native profile browsing,
private recipe drafts, operating/mode screens, pressure/flow graphs, preparation
workflows and native utility routes. Missing data remains unavailable.

Includes live ratio updates without precision loss, safe draft cancellation,
legacy native-home return, and recoverable dependency/startup failures. No DSx2
files, application launcher, profiles or machine settings are shipped.

Validated with isolated host tests and offline physical-tablet navigation.
Live machine operation, transport timing and app-update survival remain untested.
