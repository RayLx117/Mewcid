class_name Hand
extends RefCounted
## A way of drawing, learned from a picture somebody else made: which way the strokes go, how long they are, whether
## they swirl, how fine and how dark the lines are, and the colors. The picture itself isn't kept. What it draws like
## that is still its own drawing. {"name", "style", "colors", "love"}

const ART := "(?i)\\b(?:paint(?:ing|ings|er|ers|ed)|artworks?|artists?|woodcuts?|woodblock|etchings?|engravings?|frescoe?s?|mosaics?|watercolou?rs?|illustrations?|illustrators?|tapestr(?:y|ies)|prints? by|drawings?|sketch(?:es)?|murals?|impressionis\\w*|cubis\\w*|pointillis\\w*|expressionis\\w*|ukiyo-e|poster|portrait|still life|canvas)\\b"
const RANGES := {"wobble": [0.2, 1.6], "gap": [1.2, 3.4], "angle": [0.0, 3.2], "turn": [0.0, 1.4], "line": [0.5, 2.6], "careless": [0.0, 0.3], "dash": [0.0, 16.0], "swirl": [0.0, 1.0]}
const SMALL := 72


static func is_art(page: Page) -> bool:
	return Reader._match(ART, page.title + " " + page.about) != null


## What a picture says about the hand that made it, or {} if there's nothing to see.
static func of_picture(picture: Image, name: String) -> Dictionary:
	if picture == null or picture.get_width() < 60 or picture.get_height() < 60:
		return {}
	var p := picture.duplicate() as Image
	p.convert(Image.FORMAT_RGB8)
	p.resize(SMALL, SMALL, Image.INTERPOLATE_TRILINEAR)
	var light := PackedFloat32Array()
	light.resize(SMALL * SMALL)
	for y in SMALL:
		for x in SMALL:
			light[y * SMALL + x] = p.get_pixel(x, y).get_luminance()
	# Which way things run, for the whole picture and for each small part of it.
	var parts := 9
	var each := SMALL / parts
	var xx := PackedFloat32Array()
	var yy := PackedFloat32Array()
	var xy := PackedFloat32Array()
	xx.resize(parts * parts)
	yy.resize(parts * parts)
	xy.resize(parts * parts)
	var detail := 0.0
	var dark_lines := 0
	for y in range(2, SMALL - 2):
		for x in range(2, SMALL - 2):
			var i := y * SMALL + x
			var gx := light[i + 1] - light[i - 1]
			var gy := light[i + SMALL] - light[i - SMALL]
			var k := mini(y / each, parts - 1) * parts + mini(x / each, parts - 1)
			xx[k] += gx * gx
			yy[k] += gy * gy
			xy[k] += gx * gy
			detail += absf(gx) + absf(gy)
			# Darker than what lies on both sides of it.
			var here := light[i]
			if (light[i - 2] - here > 0.14 and light[i + 2] - here > 0.14) or (light[i - 2 * SMALL] - here > 0.14 and light[i + 2 * SMALL] - here > 0.14):
				dark_lines += 1
	detail /= SMALL * SMALL
	if detail < 0.004: # one flat color
		return {}
	var all := Vector3.ZERO
	var sure := 0.0
	var ways := []
	for k in parts * parts:
		all += Vector3(xx[k], yy[k], xy[k])
		var much := xx[k] + yy[k]
		if much > 0.02:
			var how_sure := sqrt(pow(xx[k] - yy[k], 2.0) + 4.0 * xy[k] * xy[k]) / much
			sure += how_sure * much
			ways.append([0.5 * atan2(2.0 * xy[k], xx[k] - yy[k]) + PI * 0.5, how_sure * much])
	sure /= maxf(all.x + all.y, 0.0001)
	var angle := fposmod(0.5 * atan2(2.0 * all.z, all.x - all.y) + PI * 0.5, PI)
	# How far the parts stray from that, 0 to 1. A lot, and sure of itself: it goes around in circles.
	var stray := 0.0
	var sum := 0.0
	for w: Array in ways:
		stray += absf(sin(w[0] - angle)) * w[1]
		sum += w[1]
	stray /= maxf(sum, 0.0001)
	var middle := 0.0
	for v in light:
		middle += v / light.size()
	var spread := 0.0
	for v in light:
		spread += (v - middle) * (v - middle) / light.size()
	var fine := clampf((detail / maxf(sqrt(spread), 0.02) - 0.25) / 1.3, 0.0, 1.0)
	var lined := clampf(float(dark_lines) / (SMALL * SMALL) / 0.07, 0.0, 1.0)
	var colors := Reader.colors_of_picture(picture)
	return {"name": name, "love": 0.6, "colors": colors, "style": {
		"angle": snappedf(angle, 0.01), "turn": snappedf(0.15 + stray * 0.9, 0.01), "gap": snappedf(lerpf(3.2, 1.35, fine), 0.01),
		"wobble": snappedf(clampf(0.3 + stray * 0.9 + 0.3 * (1.0 - sure), 0.2, 1.6), 0.01), "line": snappedf(lerpf(0.6, 2.3, lined), 0.01),
		"careless": snappedf(clampf(0.02 + 0.2 * (1.0 - sure), 0.0, 0.3), 0.001),
		"dash": snappedf(lerpf(15.0, 2.6, clampf(fine * 1.25 - 0.2 * sure, 0.0, 1.0)), 0.1) if fine > 0.22 else 0.0,
		"swirl": snappedf(clampf((stray - 0.38) * 2.6, 0.0, 1.0) * clampf(sure * 1.6, 0.0, 1.0), 0.01)}}


static func is_sound(h: Variant) -> bool:
	if not h is Dictionary or not h.get("name") is String or h.name.length() > 90 or not h.get("style") is Dictionary or not style_is_sound(h.style):
		return false
	return h.get("colors") is Array and h.colors.size() == 6 and h.colors.all(func(c: Variant) -> bool: return c is String and Color.html_is_valid(c))


static func style_is_sound(s: Dictionary) -> bool:
	for key: String in RANGES:
		if not s.get(key, 0.0 if key in ["dash", "swirl"] else null) is float or s.get(key, 0.0) < RANGES[key][0] - 0.01 or s.get(key, 0.0) > RANGES[key][1] + 0.01:
			return false
	return true


## What is most special about it, in the animal's words.
static func told(style: Dictionary) -> String:
	if style.get("swirl", 0.0) > 0.45:
		return "everything goes around"
	if style.get("dash", 0.0) > 0.0 and style.dash < 5.0:
		return "it's all small strokes next to each other"
	if style.line > 1.7:
		return "dark lines around everything"
	if style.gap > 2.7:
		return "it's quiet and wide"
	var a := fposmod(style.angle, PI)
	return "the strokes lie down" if a < 0.5 or a > PI - 0.5 else ("the strokes stand up" if absf(a - PI * 0.5) < 0.5 else "all the strokes lean")


## Its own way takes on a little of what it tried and liked.
static func grown(own: Dictionary, other: Dictionary, much: float) -> Dictionary:
	var out := own.duplicate()
	for key: String in RANGES:
		if key != "angle":
			out[key] = lerpf(own.get(key, 0.0), other.get(key, 0.0), much)
	return out
