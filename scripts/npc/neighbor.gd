extends Node3D
## Only nearby walkers need a navigation-server avoidance participant.
var agent := NavigationAgent3D.new()
var safe := Vector3.ZERO


func _ready() -> void:
	agent.radius = .36
	agent.height = 1.7
	agent.neighbor_distance = 3.5
	agent.max_neighbors = 8
	agent.max_speed = 2.4
	agent.time_horizon_agents = 1.1
	agent.avoidance_enabled = true
	add_child(agent)
	agent.velocity_computed.connect(_steered)


func _steered(v: Vector3) -> void:
	safe = v
