extends RefCounted
class_name ModelLoader

static func try_attach(parent: Node3D, path: String, scale: float = 1.0, yaw_deg: float = 180.0) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var res = load(path)
	if res == null:
		return null
	var inst: Node3D = null
	if res is PackedScene:
		inst = res.instantiate() as Node3D
	else:
		return null
	if inst == null:
		return null
	inst.name = "ImportedModel"
	inst.scale = Vector3.ONE * scale
	inst.rotation_degrees.y = yaw_deg
	parent.add_child(inst)
	# Enable basic animation playback if present
	var anim := inst.find_child("AnimationPlayer", true, false)
	if anim is AnimationPlayer:
		var ap := anim as AnimationPlayer
		var names := ap.get_animation_list()
		if names.size() > 0:
			var chosen := ""
			for n in names:
				var nl := String(n).to_lower()
				if nl.find("idle") != -1:
					chosen = n
					break
			if chosen == "":
				chosen = names[0]
			ap.play(chosen)
	return inst
