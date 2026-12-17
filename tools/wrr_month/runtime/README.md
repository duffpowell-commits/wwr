# November morning preview

From the repository root, stage the optional entry point into a new directory.

```sh
bash tools/wrr_month/runtime/prepare.sh /tmp/november-preview
godot --headless --path /tmp/november-preview --import
godot --path /tmp/november-preview --resolution 390x844
```

The first morning uses the November module to select the event or apply the rent bill. When the event offers choices, select one and reopen the preview to check the saved result. **Start the day** opens the existing full-day scene. The displayed November balance belongs to the isolated month slot. Connecting end-of-shift pay and advancing to the next November day are separate checkpoints.

Run the touch regression with an empty data directory and a graphical display. It uses real screen-touch events and checks the scene transition.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --path /tmp/november-preview --resolution 390x844 --rendering-driver opengl3 --audio-driver Dummy --script tools/wrr_month/runtime/test_morning.gd
```
