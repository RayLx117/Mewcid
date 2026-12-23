class_name Speaker
extends AudioStreamPlayer3D
## What one of the computer's pages sounds like: a video, a song, a game. The browser hands its sound over (see
## "enable_audio_capture" in the project), so it comes out of the screen it belongs to, and there is one knob for all of it.

const FAR := 30.0                 # metres until nothing is left of it

static var volume := 0.5:         # the knob in the menu
	set(value):
		volume = clampf(value, 0.0, 1.0)

var _browser: Object
var _hands_over := false          # the browser gives its sound to us. If not, it plays it itself, and only the page can be turned down
var _said := -1.0                 # how loud the page was told to be
var _again := 0.0


func _init(browser: Object) -> void:
	_browser = browser
	unit_size = 7.0
	max_distance = FAR
	attenuation_filter_cutoff_hz = 20500.0
	bus = &"Master"


func _ready() -> void:
	_hands_over = _browser.has_method("create_audio_stream") and _browser.has_method("push_audio_to_playback") and _browser.has_method("is_audio_capture_enabled") and _browser.call("is_audio_capture_enabled") == true
	if _hands_over:
		var out: Variant = _browser.call("create_audio_stream")
		if out is AudioStream:
			stream = out
		else:
			_hands_over = false


## on: somebody uses this page. Everything: how loud the whole game is, 0 to 1.
func pass_time(delta: float, on: bool, everything: float) -> void:
	if not is_instance_valid(_browser):
		return
	var loud := volume * clampf(everything / 0.7, 0.0, 1.4) if on else 0.0 # 0.7 is where that knob stands by itself
	_browser.call("set_audio_muted", loud <= 0.001)
	if _hands_over:
		volume_db = linear_to_db(maxf(loud, 0.0001))
		if loud <= 0.001:
			if playing:
				stop()
			return
		if not playing:
			play()
		var ears := get_stream_playback() if playing else null
		if ears:
			_browser.call("push_audio_to_playback", ears)
		return
	# Pages like to set it back, and new videos come later, so it's said again and again.
	_again -= delta
	if on and (_again <= 0.0 or absf(loud - _said) > 0.01):
		_again = 1.5
		_said = loud
		_browser.call("eval", "document.querySelectorAll('video,audio').forEach(e => { e.volume = %.3f })" % minf(loud, 1.0))
