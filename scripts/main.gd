extends Node3D

# First test scene. Turns the camera slowly around the box that marks the car.

@onready var cam: Camera3D = $ChaseCamera
@onready var car: MeshInstance3D = $Car

var t: float = 0.0


func _ready() -> void:
	print("GT3 Godot project started")


func _process(delta: float) -> void:
	t += delta
	cam.position = Vector3(sin(t * 0.6) * 7.0, 3.0, cos(t * 0.6) * 7.0)
	cam.look_at(car.global_position + Vector3.UP * 0.2, Vector3.UP)
