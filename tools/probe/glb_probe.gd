extends SceneTree
func _initialize():
	var ps: PackedScene = load("res://assets/chars/ned/ned_animated.glb")
	var n = ps.instantiate()
	_dump(n, 0)
	var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
	if ap: print("anims: ", ap.get_animation_list())
	var sk: Skeleton3D = n.find_child("*", true, false) as Skeleton3D
	for c in n.find_children("*", "Skeleton3D", true, false):
		sk = c
	if sk:
		for i in sk.get_bone_count(): print(i, " ", sk.get_bone_name(i), " rest=", sk.get_bone_rest(i).basis.get_euler())
	quit()
func _dump(n, d):
	if d < 4: print("  ".repeat(d), n.name, " <", n.get_class(), ">")
	for c in n.get_children(): _dump(c, d+1)
