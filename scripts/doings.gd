class_name Doings
extends CanvasLayer
## What the two of them are busy with right now, in one small line each, in a corner. You can turn it off in the menu.

const EVERY := 0.4
const STAYS := 1.6             # seconds a line stays at least, or nobody can read it

var _lines := {}               # who -> {"label", "at": when it changed}
var _time := 0.0
var _next := 0.0
var _box := VBoxContainer.new()

@onready var main: Node3D = get_parent()


func _ready() -> void:
	layer = 6 # not through the filter: this is for reading
	_box.position = Vector2(22, 16)
	_box.add_theme_constant_override("separation", 2)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	for who: String in ["cat", "raccoon"]:
		var l := SoftUi.label(_box, 20, 0.85)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.add_theme_color_override("font_color", Color({"cat": Color("ffc9e2"), "raccoon": Color("a9e6d2")}[who], 0.85))
		_lines[who] = {"label": l, "at": -STAYS}


func _process(delta: float) -> void:
	_time += delta
	visible = main.settings.doings > 0.5 and not main.panel.visible and not main.world.away and not (main.player.seated and not main.watching.on) and not main.get_node("Journal")._open
	_box.position.y = 78.0 if main.asking.is_calling() else 16.0 # not through what waits for you
	_next -= delta
	if _next > 0.0 or not visible:
		return
	_next = EVERY
	for m: CatMind in main.world.minds():
		var line: Dictionary = _lines[m.whose]
		var text := "%s:  %s" % [m.whose, told(m)]
		if text != line.label.text and _time - line.at >= STAYS:
			line.at = _time
			line.label.text = text


static func told(m: CatMind) -> String:
	var now := m.talking.doing_now()
	if now == "nothing much":
		return "looking around"
	return Gate.cut(now, 70)
