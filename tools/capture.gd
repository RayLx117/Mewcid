extends SceneTree
## Saves pictures of the test scene, for checking the look without playing it.
## godot --path . --fixed-fps 30 --script tools/capture.gd -- <output folder> [shot ...]

const SHOTS := {
	"default": {},
	"panel": {"panel": true},
	"white": {"filter": false},
	"front": {"yaw": -0.5},
	"side": {"yaw": 1.0},
	"back": {"yaw": 2.75, "pitch": 0.25},
	"far": {"zoom": 24.0},
	"near": {"zoom": 5.0},
	"walk": {"walk": true, "frames": 70},
	"later": {"frames": 150},
	"hidden": {"yaw": 2.32, "pitch": 0.1, "zoom": 11.0},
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
		main.yaw = o.get("yaw", main.yaw)
		main.pitch = o.get("pitch", main.pitch)
		main.zoom = o.get("zoom", main.zoom)
		main.auto_walk = o.get("walk", false)
		main.set_filter(o.get("filter", true))
		main.get_node("Panel").visible = o.get("panel", false)
		for i in o.get("frames", 12):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0].path_join(shot + ".png"))
		main.queue_free()
		await process_frame
	quit()
