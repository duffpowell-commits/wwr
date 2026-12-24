# RED RIGHT HAND (wwr issue 40)

- `fight_phone_size.mp4`: the street fight's own camera and buttons at 844x390
- `side.mp4`: a clean profile
- `side_half_speed.mp4`: the same at half speed
- `frames.jpg`: nine moments of the side view
- `tattoos.jpg`: the stance, the coil, the dash and the hit at twice the size, cropped to him: the neck and both sleeves

Make them again, from `wrr/`:

```
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --fixed-fps 60 res://tools/red_hand_clip.tscn -- --view=fight --out=<dir>
ffmpeg -framerate 60 -i <dir>/%04d.png -vf trim=end_frame=120 -pix_fmt yuv420p fight_phone_size.mp4
```

`--view=side` is the profile; `-framerate 30` is half speed.

The sheet:

```
ffmpeg -i side.mp4 -vf "select='eq(n,22)+eq(n,34)+eq(n,50)+eq(n,62)+eq(n,68)+eq(n,72)+eq(n,80)+eq(n,92)+eq(n,105)',scale=562:-1,tile=3x3" -frames:v 1 -q:v 3 frames.jpg
```

`tattoos.jpg` is frames 24, 50, 62 and 72 of `--view=side` at `--resolution 1688x780`, each cropped to x 480-1160, y 210-650.
