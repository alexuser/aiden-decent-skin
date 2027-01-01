# Installation

Aiden 0.1.0-alpha.2 requires a complete release package and a native de1app
installation. It does not require DSx2. The package contains the skin wrapper,
local file check, Aiden modules, fonts, and icons. A partial checkout is not an
installation. Normal extraction and app updates remain unverified.

To build a developer package, use a checkout of the
[Aiden repository](https://github.com/alexuser/aiden-decent-skin) at the
revision you intend to test. Run `python3 tools/check.py` from its root.
After the checks pass, run `python3 tools/build-release.py`.
The default output is `dist/Aiden-0.1.0-alpha.2.zip`.
The packaged skin does not include the build tools.

For development installation, keep the machine Idle with no pending operation.
Close de1app. Make a local backup with the application's supported procedure.
Keep that backup on the recipient's device or private storage. Do not upload it
to this repository.

Extract the release ZIP to create `skins/Aiden/`. Keep the wrapper files at its
root and the modules and assets in `skins/Aiden/aiden/`. Copy only the released
file list. Do not overwrite `skins/default/standard_includes.tcl`, native
launchers, settings, profiles, shot history, plugins, or another skin. If
`skins/Aiden/` exists, compare it with the prior release file list before an
update. Aiden does not import DSx2 saved setups.

Run `tclsh preflight.tcl /path/to/de1plus` before selecting Aiden. It checks
required Aiden modules and fonts and the native include. It does not execute
those files or change settings. The loader repeats this check at startup. If a
file is missing, Aiden opens a recovery screen. Use **Choose another skin** on
that screen to open the native selector. Aiden state and the startup log are
under `[data_directory]/Aiden`.

Select **Aiden** through the native skin selector. If it is hidden, turn off
**Only show most popular skins**. Follow the native Save/exit/restart sequence.
Selection uses the native application skin setting. No enabled marker is
required.

From Aiden, open **Utilities → Skin chooser** to open the `off` page.
Follow the skin selection steps for your installed build in
[removal and rollback](removal.md).

The native application connects before skin loading and may request Idle on
connection. This preview does not guarantee that the machine stays asleep at
launch. Before using machine actions, complete the attended checks in
[validation](validation.md). An application update needs separate compatibility
and data-preservation checks.

## Reduce motion

Close de1app. Create an empty file named `reduce-motion` in
`[data_directory]/Aiden`. Do not add a filename extension.
Restart de1app to disable the sheet slide animation.
To restore the animation, close de1app, rename the file to
`reduce-motion.off`, and restart de1app.

## Upgrade from alpha.1

Back up the old `skins/Aiden/aiden/` folder privately before an update.
Alpha.2 does not migrate `recipe-state.tcl`, `workflow-state.tcl` or
`reduce-motion`. Favorites, recent profiles and workflow preferences start
fresh unless the new data folder already has state. If state fails to load,
back up the affected file in `[data_directory]/Aiden` before repair.
Restore a known compatible copy with de1app closed.
