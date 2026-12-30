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

## Test modes

Run from a terminal without a window:

    godot --headless --path . --fixed-fps 60 --quit-after 700 -- --autotest

- `--autotest` drives straight, brakes, then prints PASS or FAIL.
- Add `--steer` to also run a short left steering test.
- `--orbit` in a normal window circles the camera around the parked car, to check the model.

## Car model parts (M3)

The car (`Car` RigidBody3D) gets a `Model` child built by `scripts/car_model.gd`:

- `Body`: BodyShell, Canopy, Roof, FrontSplitter, SideSkirtL/R, Diffuser, RearWing (WingPlane, EndplateL/R, PylonL/R), Grille, BonnetVentL/R, ExhaustL/R.
- `WheelFL`, `WheelFR`, `WheelRL`, `WheelRR`: each has Spin (Tyre, Rim, SpokesA/B, CentreLock) and a fixed Caliper.
- `Lights`: HeadlightL/R, TailLightL/R, RainLight.
- `Cockpit`: CageMainHoop, CageRearL/R, CageSideL/R, SeatBack, SeatBase, Dashboard, DashDisplay, SteeringWheel, SteeringColumn.
- `Details`: MirrorL/R, MirrorStalkL/R, NumberPanelL/R, TowHookFront/Rear, RoofNumber.

## Plan

- M0 Setup: repo, empty project, first scene. Done.
- M1 Drive test: box car with 4 wheel ray-casts, engine, brakes, steering, chase camera, touch buttons. Done.
- M2 Track: Apex Valley Ring as a 3D road loop with kerbs, walls, grass and start line.
- M3 Car model: real GT3 body built as separate named parts in scenes, with wheels, lights and cockpit. Done.
- M4 Handling: slick tyres, downforce, weight transfer, traction control, ABS.
- M5 Race: lap timer, best lap, position, countdown, HUD, pause and restart.
- M6 Feel: sky and lighting, shadows, reflections, engine sound, tyre smoke, skid marks.
- M7 AI cars and grid start.
- M8 Android and web export.

## Files

- `main.tscn`: main scene (world, ground, car, camera).
- `scripts/car.gd`: car physics (RigidBody3D, ray-cast wheels, engine, brakes, steering).
- `scripts/car_model.gd`: GT3 car model from named parts.
- `scripts/main.gd`: chase camera, HUD, touch buttons, textures, road markers, trees, orbit view.
