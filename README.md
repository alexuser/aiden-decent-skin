# Aiden

**0.1.0-alpha.2 is a developer preview. Normal extraction and app updates remain unverified.**

![Aiden Profiles on a Samsung tablet](1920x1200/icon.jpg)

Aiden uses English and degrees Celsius. Home does not show the tank level.
Native screens use the app language. See [installation](docs/install.md)
to build a developer package from source.

Aiden presents a focused interface for espresso, flush, steam, and hot water.
It uses de1app machine APIs, safety state, history, and native editors. Aiden is
an independently selectable skin. Its runtime is contained in `skins/Aiden/`.
It loads the installed `skins/default/standard_includes.tcl`. It does not load
DSx2 code or assets.

The loader checks its own required modules and fonts before native startup. It
has no de1app version or file hash lock. Native API behavior can still change
between builds. The isolated tablet check used nightly de1app 1.46.1.329; see
[compatibility](docs/compatibility.md). This repository does not distribute
de1app, firmware, native plugins, or FontAwesome.

Aiden provides operation views, explicit Start/Stop/Wake actions, guarded
recipe drafts and working adjustments, named profile copies, mode settings,
beverage workflows, and routes back to the native interface. Draft browsing
and Cancel do not apply changes. Saved profile definitions stay separate from
working adjustments. Unsupported custom profiles use the native editor.
Missing measurements remain unknown. DSx2 saved setups are not an Aiden
feature. Aiden workflows remain available.

Aiden stores its own state under `[data_directory]/Aiden`. It reads native
profiles under `[data_directory]/profiles`. It does not write state into its
installed code directory. See [installation](docs/install.md) and
[removal](docs/removal.md).

The native application initializes BLE before loading a skin and can request
Idle on connection. Aiden does not guarantee that launch leaves a sleeping
machine asleep. The private alpha.1 deployment used a separate launch guard;
that change is not part of this package.

Host tests use fake native APIs and synthetic settings and profiles. A tablet
check verified startup and hide/resume with simulated BLE and USB disabled.
Neither check establishes physical Start/Stop behavior, transport timing,
scale settling, GHC behavior, completed beverages, or updater safety. See
[validation](docs/validation.md) before any live use.

New Aiden code, synthetic tests, build scripts, and project-owned icons are
licensed under GNU GPL version 3 only; see [COPYING](COPYING). Inter 3.019 fonts
retain SIL OFL 1.1. Phosphor icons retain MIT. Full notices are in
[NOTICE](NOTICE) and [LICENSES](LICENSES). The icon build uses public SVG inputs
and does not copy fonts or settings from a device. See
[asset building](docs/assets.md) and the
[attribution inventory](docs/attribution-inventory.json).

Run isolated tests with `python3 tools/check.py`. Build the runtime ZIP with
`python3 tools/build-release.py`. Before selecting the skin, run
`tclsh preflight.tcl /path/to/de1plus` against the recipient installation.
The preflight checks Aiden runtime files and the native include. It does not
execute them or change settings.
