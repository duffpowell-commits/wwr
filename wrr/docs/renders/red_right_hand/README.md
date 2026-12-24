# RED RIGHT HAND (wwr issue 40)

- `fight_phone_size.mp4`: the street fight's own camera and buttons at 844x390
- `side.mp4`: a clean profile
- `side_half_speed.mp4`: the same at half speed
- `frames.jpg`: nine moments of the side view

Make them again, from `wrr/`:

```
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --fixed-fps 60 res://tools/red_hand_clip.tscn -- --view=fight --out=<dir>
ffmpeg -framerate 60 -i <dir>/%04d.png -vf trim=end_frame=120 -pix_fmt yuv420p fight_phone_size.mp4
```

`--view=side` is the profile; `-framerate 30` is half speed.
