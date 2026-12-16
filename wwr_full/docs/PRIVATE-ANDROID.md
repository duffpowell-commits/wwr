# WRR Private Android install

This opt-in preset is for the private blind build only. It is not the Android default or the production application. Do not distribute before the campaign or exact-device review gates pass.

| Install | Android application ID |
| --- | --- |
| This candidate | `studio.threeidfox.wrr.private` |
| Old blind preview | `studio.threeidfox.wrr.blindpreview` |
| Original game | `com.duffpowell.duffquest` |

Launcher: **WRR Private**, using the existing WRR stove-mark icon. Version code **2**, first planned private install; increment for later upgrades of **this package**. Web, existing preview preset, signing config, and game sources remain unchanged. Use only the existing studio signing identity supplied by the authorized signer, never a generated or substituted key.

The save path remains `user://wash-rinse-regret-codex-v1.save` for this game. On Android Godot uses internal app data; the new application ID places it in the new application’s own directory. Backup restore is disabled for this preset. The project does not migrate old progress, share storage or delete an existing install. The same package's future updates should preserve their own save. A new Android package is not evidence of native launch or hardware acceptance.

Local rehearsal: use a temporary copy of this preset with signing disabled, never a committed change. Check the manifest application ID, version, icon entry and backup policy. Final signed acceptance (when authorized to package): compare signer to verified studio certificate, install beside the previous preview without uninstalling it, confirm both launcher entries, seed a distinct save in each, kill/relaunch and read both, then upgrade `studio.threeidfox.wrr.private` with another authorized same-signer APK and confirm its Continue. This does not validate campaign duration; measure that from an independent no-coach run separately.
