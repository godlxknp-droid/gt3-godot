# GT3 Godot

Fresh Godot 4 project for a mobile GT3-style racing game.
This is a new start. The old web game stays in `gt3-mobile`.

## First run (needs your computer on and Godot 4 installed)

1. Install the latest Godot 4 from https://godotengine.org/download .
2. Clone this repo or download it as a ZIP.
3. Open `project.godot` in Godot.
4. Press F5. A red box car should sit on green ground, and the camera should circle it.

## Plan

- M0 Setup: repo, empty project, first scene. (this step)
- M1 Drive test: a box car with wheel ray-casts, engine, brakes, steering. Chase camera. Keyboard and touch input.
- M2 Track: Apex Valley Ring as a 3D road loop with kerbs, walls, grass and start line.
- M3 Car model: real GT3 body built as separate named parts in scenes, with wheels, lights and cockpit.
- M4 Handling: slick tyres, downforce, weight transfer, traction control, ABS.
- M5 Race: lap timer, best lap, position, countdown, HUD, pause and restart.
- M6 Feel: sky and lighting, shadows, reflections, engine sound, tyre smoke, skid marks.
- M7 AI cars and grid start.
- M8 Android and web export.

## Notes

- Main scene: `main.tscn`.
- Input is defined in Project Settings later.
