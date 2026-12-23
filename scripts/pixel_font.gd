class_name PixelFont
extends RefCounted
## The letters the cat speaks in, as a font for everything there is to read: hints, the wheel, the menu. Small
## letters are drawn here; the big ones and the numbers are the same as in words.gd.

const TALL := 10          # dots in a line, seven of them above the ground
const UP := 8
## As in words.gd, but nine rows: the last two are below the line.
const SMALL := {
	"a": [0, 0, 12, 2, 14, 18, 14], "b": [16, 16, 28, 18, 18, 18, 28], "c": [0, 0, 12, 18, 16, 18, 12], "d": [2, 2, 14, 18, 18, 18, 14],
	"e": [0, 0, 12, 18, 30, 16, 14], "f": [4, 8, 28, 8, 8, 8, 8], "g": [0, 0, 14, 18, 18, 18, 14, 2, 12], "h": [16, 16, 28, 18, 18, 18, 18],
	"i": [16, 0, 16, 16, 16, 16, 16], "j": [4, 0, 4, 4, 4, 4, 4, 4, 24], "k": [16, 16, 18, 20, 24, 20, 18], "l": [16, 16, 16, 16, 16, 16, 8],
	"m": [0, 0, 26, 21, 21, 21, 21], "n": [0, 0, 28, 18, 18, 18, 18], "o": [0, 0, 12, 18, 18, 18, 12], "p": [0, 0, 28, 18, 18, 18, 28, 16, 16],
	"q": [0, 0, 14, 18, 18, 18, 14, 2, 2], "r": [0, 0, 20, 24, 16, 16, 16], "s": [0, 0, 14, 16, 12, 2, 28], "t": [8, 8, 28, 8, 8, 8, 4],
	"u": [0, 0, 18, 18, 18, 18, 14], "v": [0, 0, 17, 17, 17, 10, 4], "w": [0, 0, 17, 17, 21, 21, 10], "x": [0, 0, 18, 18, 12, 18, 18],
	"y": [0, 0, 18, 18, 18, 18, 14, 2, 12], "z": [0, 0, 30, 2, 12, 16, 30],
	"(": [8, 16, 16, 16, 16, 16, 8], ")": [16, 8, 8, 8, 8, 8, 16], "/": [1, 1, 2, 4, 8, 16, 16], "\"": [20, 20, 0, 0, 0, 0, 0], "+": [0, 4, 4, 31, 4, 4, 0],
	"=": [0, 0, 28, 0, 28, 0, 0], "%": [25, 26, 2, 4, 8, 11, 19], "&": [8, 20, 20, 8, 21, 18, 13], "*": [0, 20, 8, 28, 8, 20, 0], "#": [10, 31, 10, 10, 10, 31, 10],
	"@": [14, 17, 23, 21, 23, 16, 14], ";": [0, 24, 24, 0, 24, 8, 16], "_": [0, 0, 0, 0, 0, 0, 0, 31], "<": [0, 4, 8, 16, 8, 4, 0], ">": [0, 16, 8, 4, 8, 16, 0],
	"[": [24, 16, 16, 16, 16, 16, 24], "]": [24, 8, 8, 8, 8, 8, 24], "$": [4, 15, 20, 14, 5, 30, 4], "|": [16, 16, 16, 16, 16, 16, 16],
}

## Letters with something on top or below: which letter they are, and the dots that come with it.
const MARKS := {
	"\u00b4": ["áćéíĺńóŕśúýźőű", 4], "`": ["àèìòù", 8], "^": ["âĉêĝĥîĵôŝûŵŷčďěľňřšťžǎ", 10], "\u00a8": ["äëïöüÿ", 20],
	"~": ["ãĩñõũāēīōū", 28], "o": ["åůăĕğĭŏŭċėġżı", 8], ",": ["çşţķļņŗąęįų", -8],
}
const PLAIN := "áaćcéeíiĺlńnóoŕrśsúuýyźzőoűuàaèeìiòoùuâaĉcêeĝgĥhîiĵjôoŝsûuŵwŷyčcďděeľlňnřršsťtžzǎaäaëeïiöoüuÿyãaĩiñnõoũuāaēeīiōoūuåaůuăaĕeğgĭiŏoŭuċcėeġgżzıiçcşsţtķkļlņnŗrąaęeįiųuđdłl"
const MORE := {
	"ß": [12, 18, 20, 18, 18, 18, 20], "æ": [0, 0, 26, 5, 15, 20, 15], "œ": [0, 0, 10, 21, 23, 20, 11], "ø": [0, 1, 14, 19, 21, 25, 14],
	"Æ": [15, 20, 20, 30, 20, 20, 23], "Ø": [15, 17, 19, 21, 25, 17, 30], "’": [16, 16, 0, 0, 0, 0, 0], "‘": [16, 16, 0, 0, 0, 0, 0],
	"“": [20, 20, 0, 0, 0, 0, 0], "”": [20, 20, 0, 0, 0, 0, 0], "„": [0, 0, 0, 0, 0, 20, 20], "–": [0, 0, 0, 30, 0, 0, 0], "—": [0, 0, 0, 31, 0, 0, 0],
	"…": [0, 0, 0, 0, 0, 0, 21], "·": [0, 0, 0, 16, 0, 0, 0], "•": [0, 0, 24, 24, 0, 0, 0], "°": [8, 20, 8, 0, 0, 0, 0], "×": [0, 0, 20, 8, 20, 0, 0],
	"€": [6, 9, 28, 8, 28, 9, 6], "£": [6, 9, 8, 28, 8, 8, 31], "¿": [4, 0, 4, 8, 16, 17, 14], "¡": [16, 0, 16, 16, 16, 16, 16], "«": [0, 0, 10, 20, 10, 0, 0], "»": [0, 0, 20, 10, 20, 0, 0],
	"⌂": [4, 14, 31, 31, 27, 27, 27], "\ue000": [31, 17, 17, 17, 21, 27, 17], "\ue001": [31, 31, 31, 31, 31, 27, 17], "\ue002": [14, 14, 31, 17, 31, 14, 14], # home, a ribbon, one that lies in a page, and a printer
	"½": [16, 16, 18, 4, 11, 1, 3], "\u00a0": [], "\u2011": [0, 0, 0, 28, 0, 0, 0],
}

static var _made: FontFile


## The rows of a letter like é: its e, and the dots above, one row higher than the big letters if it is one.
static func _marked(all: Dictionary) -> Dictionary:
	var out := {}
	for i in range(0, PLAIN.length(), 2):
		for big in [false, true]:
			var letter := PLAIN[i].to_upper() if big else PLAIN[i]
			var base := PLAIN[i + 1].to_upper() if big else PLAIN[i + 1]
			if not all.has(base) or out.has(letter) or all.has(letter):
				continue
			var rows: Array = all[base].duplicate()
			var above := 0
			for m: String in MARKS:
				if not PLAIN[i] in MARKS[m][0]:
					continue
				var dots: int = MARKS[m][1]
				if dots < 0:
					while rows.size() < 9:
						rows.append(0)
					rows[7] = int(rows[7]) | 8
					rows[8] = int(rows[8]) | 16
				elif big or int(rows[0]) != 0 and not base in ["i", "j"]:
					above = dots
				else:
					rows[0] = 0 if letter == "ı" else dots # instead of the dot on the i
					if base == "i" and m != "\u00a8":
						rows[0] = 0 if letter == "ı" else mini(dots * 2, 24) & 24
			out[letter] = [above] + rows
	return out


static func font() -> FontFile:
	if _made:
		return _made
	var all := {}
	for letter: String in Words.FONT:
		all[letter] = Words.FONT[letter]
	all.merge(SMALL)
	all[":"] = [0, 0, 16, 0, 0, 0, 16] # the clock's is bigger
	all[","] = [0, 0, 0, 0, 0, 8, 8, 16]
	all[" "] = []
	all.merge(MORE)
	var more := _marked(all)
	for letter: String in all:
		all[letter] = [0] + all[letter] # one row more, for what is on top of the big ones
	all.merge(more)
	var f := FontFile.new()
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.generate_mipmaps = false
	f.fixed_size = TALL
	f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	var size := Vector2i(TALL, 0)
	var sheet := Image.create_empty(all.size() * 7, 12, false, Image.FORMAT_LA8)
	sheet.fill(Color(1, 1, 1, 0))
	var i := 0
	var widths := {}
	for letter: String in all:
		var wide := 0
		var rows: Array = all[letter]
		for y in rows.size():
			for bit in 5:
				if int(rows[y]) & (16 >> bit):
					sheet.set_pixel(i * 7 + 1 + bit, y + 1, Color.WHITE)
					wide = maxi(wide, bit + 1)
		widths[letter] = wide if wide > 0 else 3
		i += 1
	f.set_texture_image(0, size, 0, sheet)
	f.set_cache_ascent(0, TALL, UP)
	f.set_cache_descent(0, TALL, TALL - UP)
	i = 0
	for letter: String in all:
		var glyph := letter.unicode_at(0)
		f.set_glyph_advance(0, TALL, glyph, Vector2(widths[letter] + 1, 0))
		f.set_glyph_offset(0, size, glyph, Vector2(0, -8))
		f.set_glyph_size(0, size, glyph, Vector2(5, 10))
		f.set_glyph_uv_rect(0, size, glyph, Rect2(i * 7 + 1, 1, 5, 10))
		f.set_glyph_texture_idx(0, size, glyph, 0)
		i += 1
	_made = f
	return f


## From now on everything is written like this.
static func put_everywhere() -> void:
	var theme := ThemeDB.get_default_theme()
	theme.default_font = font()
	theme.default_font_size = 20
	for kind: String in ["Label", "Button", "CheckBox", "LineEdit", "RichTextLabel"]:
		theme.set_font("normal_font" if kind == "RichTextLabel" else "font", kind, font())
	var bed := StyleBoxFlat.new()
	bed.bg_color = Color(0.07, 0.09, 0.17, 0.85)
	bed.border_color = Color(0.4, 0.5, 0.75, 0.5)
	bed.set_border_width_all(2)
	bed.set_content_margin_all(8)
	bed.anti_aliasing = false
	theme.set_stylebox("normal", "LineEdit", bed)
	var lit := bed.duplicate() as StyleBoxFlat
	lit.border_color = Color("7fe0d0")
	theme.set_stylebox("focus", "LineEdit", lit)
	for state: String in ["normal", "hover", "pressed"]:
		var b := bed.duplicate() as StyleBoxFlat
		if state != "normal":
			b.border_color = Color("7fe0d0")
		theme.set_stylebox(state, "Button", b)
	var line := StyleBoxFlat.new()
	line.bg_color = Color(0.3, 0.36, 0.55, 0.7)
	line.content_margin_top = 4
	line.content_margin_bottom = 4
	line.anti_aliasing = false
	theme.set_stylebox("slider", "HSlider", line)
	var full := line.duplicate() as StyleBoxFlat
	full.bg_color = Color("7fe0d0", 0.8)
	theme.set_stylebox("grabber_area", "HSlider", full)
	theme.set_stylebox("grabber_area_highlight", "HSlider", full)
	var knob := Image.create_empty(12, 20, false, Image.FORMAT_RGBA8)
	knob.fill(Color("e9f1ff"))
	for which: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		theme.set_icon(which, "HSlider", ImageTexture.create_from_image(knob))
	var tick := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	tick.fill_rect(Rect2i(0, 0, 16, 16), Color("7fe0d0", 0.5))
	tick.fill_rect(Rect2i(4, 4, 8, 8), Color("e9f1ff"))
	theme.set_icon("checked", "CheckBox", ImageTexture.create_from_image(tick))
