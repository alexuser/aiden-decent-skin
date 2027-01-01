# Removal and rollback

These steps apply to a complete Aiden 0.1.0-alpha.2 package. Validate removal
on the installed runtime before a stable release.

When the machine is Idle and no operation is pending, open **Utilities → Skin
chooser** in Aiden. This opens the `off` page. On the fallback page supplied by
Aiden, select **Choose a skin**. If the installed app supplies the `off` page,
follow the skin selection steps for that app build. The tablet test did not
verify the full route from the installed `off` page to the selector.

In the selector, choose the previous skin and follow the native Save/exit/restart
sequence. Verify that the previous skin loads before removing Aiden code.

Remove only `skins/Aiden/` files listed by the installed release manifest.
Aiden user state is under `[data_directory]/Aiden`. Preserve it privately if
the recipient wants to retain workflows or recipe adjustments. Native profiles
remain under `[data_directory]/profiles`. Do not delete native profiles, shot
history, plugins, settings, default includes, or another skin. Do not restore a
developer settings snapshot.

The package does not patch the native launcher or DSx2. A private patched
alpha.1 deployment needs its own verified rollback record. Preserve settings
changed since its installation.

If Aiden cannot load, use **Choose another skin** on its recovery screen to
open the native selector. A backup can help recover damaged files. Reconcile
later settings and history before restoring one. Keep recovery records private.

Updater survival is unvalidated. Check that an app update retains the selected
skin, native API behavior, Aiden code, and user data before returning to use.
