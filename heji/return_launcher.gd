extends RefCounted
## 返回选游戏：手动换场景，不走 change_scene_to_file。
## 两代主场景都是手动挂到根上并设为 current_scene 的，
## 直接 change_scene 在实机上会把整个游戏退出；这里先把选游戏画面
## 挂上、设为当前场景，再把旧游戏节点清掉，只留音乐节点复用。

static func go(tree: SceneTree) -> void:
	tree.paused = false
	var packed: PackedScene = load("res://heji/launcher.tscn")
	if packed == null:
		return
	var launcher = packed.instantiate()
	tree.root.add_child(launcher)
	tree.current_scene = launcher
	for child in tree.root.get_children():
		if child != launcher and child.name != "Music":
			child.queue_free()
