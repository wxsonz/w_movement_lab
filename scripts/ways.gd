class_name Ways
## What is in front of her: a bar to vault, a ledge to climb, a wall to run on. Only looks, never moves her.

const REACH := 2.3                      ## m over her feet: the highest ledge she climbs
const STEP := 0.45                      ## m: lower than this is no ledge
const BAR := 1.3                        ## m: the highest bar she vaults
const THICK := 0.8                      ## m: thicker than this is no bar


static func ray(her: CollisionObject3D, from: Vector3, way: Vector3) -> Dictionary:
	return her.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way, her.collision_mask, [her.get_rid()]))


## A thin bar with ground behind it: {way, front, top, ground}, or nothing.
static func bar(her: CollisionObject3D, ahead: Vector3, reach: float, past: float) -> Dictionary:
	var feet := her.global_position
	var front := ray(her, feet + Vector3.UP * 0.35, ahead * reach)
	if not front or absf(front.normal.y) > 0.3 or front.normal.dot(ahead) > -0.6:
		return {}
	var way := -Vector3(front.normal.x, 0.0, front.normal.z).normalized()
	var on: Vector3 = front.position + way * 0.08
	var top := ray(her, Vector3(on.x, feet.y + BAR + 0.1, on.z), Vector3.DOWN * BAR)
	if not top or top.position.y - feet.y < STEP - 0.05:
		return {}
	if ray(her, top.position + Vector3.UP * 0.1, Vector3.UP * 1.6):
		return {}
	var behind: Vector3 = front.position + way * THICK
	var high: float = top.position.y + 0.15
	if ray(her, Vector3(on.x, high, on.z), way * (past + 0.4)):
		return {}
	var edge := ray(her, Vector3(behind.x, high, behind.z), Vector3.DOWN * (high - feet.y + 0.6))
	var lands: Vector3 = front.position + way * past
	var ground := ray(her, Vector3(lands.x, high, lands.z), Vector3.DOWN * (high - feet.y + 0.6))
	if not edge or not ground or ground.normal.y < 0.7 or top.position.y - maxf(ground.position.y, edge.position.y) < 0.35:
		return {}
	return {"way": way, "front": front.position, "top": top.position, "ground": ground.position}


## A ledge she can pull herself up to: {way, edge, top}, or nothing.
static func ledge(her: CollisionObject3D, ahead: Vector3) -> Dictionary:
	var feet := her.global_position
	var front := ray(her, feet + Vector3.UP * 0.5, ahead * 0.75)
	if not front:
		front = ray(her, feet + Vector3.UP * 1.2, ahead * 0.75)
	if not front or front.normal.y > 0.5:
		return {}
	var over: Vector3 = front.position + ahead * 0.3
	var top := ray(her, Vector3(over.x, feet.y + REACH + 0.1, over.z), Vector3.DOWN * REACH)
	if not top or top.normal.y < 0.7 or top.position.y - feet.y < STEP:
		return {}
	if ray(her, top.position + Vector3.UP * 0.1, Vector3.UP * 1.3):
		return {}
	return {"way": ahead, "edge": Vector3(front.position.x, top.position.y, front.position.z), "top": top.position}


## A wall in front of her, taller than she can climb: what the ray met, or nothing.
static func tall_wall(her: CollisionObject3D, ahead: Vector3, last: Vector3) -> Dictionary:
	var hit := ray(her, her.global_position + Vector3.UP, ahead * 0.85)
	if not hit or not _runs_on(hit, last) or hit.normal.dot(ahead) > -0.6 or not ray(her, her.global_position + Vector3.UP * REACH, ahead * 0.95):
		return {}
	return hit


## Upright, not the one she was on last, and not the side of an island.
static func _runs_on(hit: Dictionary, last: Vector3) -> bool:
	return absf(hit.normal.y) < 0.3 and hit.normal.dot(last) < 0.8 and not (hit.collider as Object).has_meta("no_wallrun")


## A wall beside her as she goes this way: what the ray met, or nothing.
static func wall(her: CollisionObject3D, going: Vector3, last: Vector3) -> Dictionary:
	var side := going.cross(Vector3.UP)
	for s: float in [-1.0, 1.0]:
		var hit := ray(her, her.global_position + Vector3.UP * 0.9, (side * s + going * 0.25) * 0.75)
		if hit and _runs_on(hit, last):
			return hit
	return {}
