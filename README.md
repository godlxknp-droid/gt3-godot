# GT3 Godot

Fresh Godot 4 project for a mobile GT3-style racing game.
This is a new start. The old web game stays in `gt3-mobile`.

## Run

1. Install Godot 4 from https://godotengine.org/download .
2. Open `project.godot` in Godot.
3. Press F5.

## Controls (M1 drive test)

- Gas: W or Up arrow, or the GAS button.
- Brake and reverse: S or Down arrow, or the BRAKE button.
- Steer: A or D, or the Left / Right arrows, or the LEFT / RIGHT buttons.

## Test mode

Run from a terminal without a window:

    godot --headless --path . --fixed-fps 60 --quit-after 700 -- --autotest

Add `--steer` to also run a short steering test. The script prints speed, wheel
contact and position each half second, then prints PASS or FAIL.

## Plan

- M0 Setup: repo, empty project, first scene. Done.
- M1 Drive test: box car with 4 wheel ray-casts, engine, brakes, steering, chase camera, touch buttons. Done.
- M2 Track: Apex Valley Ring as a 3D road loop with kerbs, walls, grass and start line.
- M3 Car model: real GT3 body built as separate named parts in scenes, with wheels, lights and cockpit.
- M4 Handling: slick tyres, downforce, weight transfer, traction control, ABS.
- M5 Race: lap timer, best lap, position, countdown, HUD, pause and restart.
- M6 Feel: sky and lighting, shadows, reflections, engine sound, tyre smoke, skid marks.
- M7 AI cars and grid start.
- M8 Android and web export.

## Files

- `main.tscn`: main scene (world, ground, car, camera).
- `scripts/car.gd`: car physics (RigidBody3D, ray-cast wheels, engine, brakes, steering).
- `scripts/main.gd`: chase camera, HUD, touch buttons, road markers.
