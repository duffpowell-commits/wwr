# November wallet review fixture

Build a disposable QA copy from the repository root. Use an unused absolute directory. The QA staging script fixes only the disposable copy's first random seed to 2 and gives it a separate Godot user directory. The ordinary November preview retains its random start. For a browser export, serve this QA copy on a dedicated test origin with a fresh browser profile.

```sh
bash qa/wrr_wallet/prepare.sh /tmp/november-choice-qa
godot --headless --path /tmp/november-choice-qa --import
XDG_DATA_HOME="$(mktemp -d)" godot --path /tmp/november-choice-qa --resolution 390x844
```

1. On November 1, read the $200 November budget. Tap **Sign Up (costs $15)** for the existing cooking class.
2. Reopen the morning. Check that Sign Up stays chosen and the budget stays $185 after another tap.
3. Tap **Start the day**. The shift wallet starts at $8. Use the ordinary station controls and clock out. The existing $72 shift pay brings the wallet to $80. Save and reopen to check both balances.

For the scripted 390×844 touch run, pass the regression script separately. It stays outside the playable QA and ordinary exports. The optional last argument is an existing screenshot directory.

```sh
cp qa/wrr_wallet/shift.gd.test /tmp/november-choice-shift.gd
XDG_DATA_HOME="$(mktemp -d)" godot --path /tmp/november-choice-qa --resolution 390x844 --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 --script /tmp/november-choice-shift.gd
```
