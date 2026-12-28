class_name Interact
extends StaticBody3D
## Unsichtbarer, benutzbarer Bereich. Kollisionsebene 2 = nur für den Blickstrahl.

var prompt: Callable
var action: Callable
## prompt(spieler) -> String, action(spieler)

static func make(parent: Node3D, pos: Vector3, size: Vector3, p: Callable, a: Callable) -> Interact:
	var i := Interact.new()
	i.collision_layer = 2
	i.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	i.add_child(cs)
	i.position = pos
	i.prompt = p
	i.action = a
	parent.add_child(i)
	return i
