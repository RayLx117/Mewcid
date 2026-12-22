extends SceneTree
## Saves pictures of the world, for checking the look without playing it.
## godot --path . --fixed-fps 30 --script tools/capture.gd -- <output folder> [shot ...]

# at: where you stand, yaw: which way you face, look: up or down. Angles in degrees.
const SHOTS := {
	"default": {},
	"white": {"filter": false},
	"menu": {"menu": true},
	"beside": {"at": Vector3(1.9, 0, 3.0), "yaw": -8.0, "look": -6.0},
	"near_cat": {"at": Vector3(0.6, 0, 1.75), "yaw": 15.0},
	"scale": {"at": Vector3(0, 0, -1.6), "yaw": 0.0, "look": -4.0},
	"near_thing": {"at": Vector3(-3.3, 0, -4.2), "yaw": 0.0, "look": -8.0},
	"behind_podium": {"at": Vector3(-3.4, 0, -7.3), "yaw": 200.0, "look": -8.0},
	"far": {"at": Vector3(-6, 0, 6), "yaw": -65.0},
	"down": {"at": Vector3(0.4, 0, 5), "look": -62.0},
	"nap_corner": {"at": Vector3(-2.6, 0, -1.6), "yaw": 62.0, "look": -8.0},
	"paint_corner": {"at": Vector3(-2.2, 0, 3.4), "yaw": 62.0, "look": -6.0},
	"work_corner": {"at": Vector3(2.2, 0, 3.6), "yaw": -72.0, "look": -8.0},
	"later": {"frames": 150},
}


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var names: Array = args.slice(1) if args.size() > 1 else SHOTS.keys()
	for shot: String in names:
		var o: Dictionary = SHOTS[shot]
		var main: Node3D = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		await process_frame
		main.player.position = o.get("at", main.player.position)
		main.player.rotation_degrees.y = o.get("yaw", main.player.rotation_degrees.y)
		main.player.pitch = deg_to_rad(o.get("look", 0.0))
		main.get_node("Cat/Stroll").active = false
		main.set_filter(o.get("filter", true))
		main.show_menu(o.get("menu", false))
		for i in o.get("frames", 12):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0].path_join(shot + ".png"))
		main.queue_free()
		await process_frame
	quit()
