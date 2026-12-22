class_name FarSky
extends RefCounted
## The sky over a real place, right now. Where the sun and the moon stand there is worked out from the clock and the
## map, nobody has to be asked for that. Only the clouds and the rain come from out there, if somebody knows.
## {"at": [north, east], "of": name}

const WIDE := 24
const HIGH := 20
const GROUND := 4                # rows
## sun this high (degrees) -> top of the sky, bottom of the sky
const LIGHT := [[-18.0, "0f1233", "1b2450"], [-9.0, "1d2154", "4a3f7c"], [-3.0, "34397c", "d9788a"], [2.0, "5a77bd", "ffb37e"], [12.0, "569fdc", "cfe3e2"], [40.0, "4a97e0", "a9dcf0"]]
const LAND := ["6f9a74", "5b8468", "7d8f63"]
const WINDOWS := "ffd98a"


static func is_sound(s: Variant) -> bool:
	return s is Dictionary and s.get("at") is Array and s.at.size() == 2 and s.at.all(func(v: Variant) -> bool: return v is float or v is int) and absf(s.at[0]) <= 90.0 and absf(s.at[1]) <= 180.0 and s.get("of") is String and s.of.length() <= 48


## Where the sun is: how high, and in which direction, clockwise from north. Both in degrees. Good to about a degree.
static func sun(north: float, east: float, unix: float) -> Vector2:
	return _body(north, east, unix, 0.0)


## The moon goes the sun's way, but late: by a whole round each month.
static func moon(north: float, east: float, unix: float) -> Vector2:
	return _body(north, east, unix, moon_age(unix))


static func moon_age(unix: float) -> float:
	return fposmod((unix / 86400.0 - 10962.76) / 29.530588, 1.0)


static func _body(north: float, east: float, unix: float, behind: float) -> Vector2:
	var days := unix / 86400.0 - 10957.5 # since noon on 1 January 2000
	var far := deg_to_rad(fposmod(357.529 + 0.98560028 * days, 360.0))
	var along := deg_to_rad(fposmod(280.459 + 0.98564736 * days + 1.915 * sin(far) + 0.02 * sin(2.0 * far), 360.0)) + behind * TAU
	var tilt := deg_to_rad(23.439)
	var up := asin(sin(tilt) * sin(along))
	var right := atan2(cos(tilt) * sin(along), cos(along))
	var turned := deg_to_rad(fposmod(280.46062 + 360.98564737 * days + east, 360.0)) - right
	var lat := deg_to_rad(north)
	var high := asin(clampf(sin(lat) * sin(up) + cos(lat) * cos(up) * cos(turned), -1.0, 1.0))
	var way := atan2(-sin(turned), tan(up) * cos(lat) - sin(lat) * cos(turned))
	return Vector2(rad_to_deg(high), fposmod(rad_to_deg(way), 360.0))


## The hour there, by the sun: 12 is when it stands highest.
static func hour(east: float, unix: float) -> float:
	return fposmod(unix / 3600.0 + east / 15.0, 24.0)


static func _light(high: float, which: int) -> Color:
	for i in LIGHT.size() - 1:
		if high < LIGHT[i + 1][0]:
			return Color(LIGHT[i][which]).lerp(Color(LIGHT[i + 1][which]), clampf((high - LIGHT[i][0]) / (LIGHT[i + 1][0] - LIGHT[i][0]), 0.0, 1.0))
	return Color(LIGHT[-1][which])


## Which square of the pane something in the sky is behind, or somewhere outside. The window looks to where the sun is at noon.
static func _square(p: Vector2, north: float) -> Vector2i:
	var off := wrapf(p.y - (180.0 if north >= 0.0 else 0.0), -180.0, 180.0)
	if north < 0.0:
		off = -off
		off = wrapf(off, -180.0, 180.0)
	if p.x < -2.0 or absf(off) > 100.0:
		return Vector2i(-9, -9)
	var side := off if north >= 0.0 else -off
	return Vector2i(roundi((side / 100.0 * 0.5 + 0.5) * (WIDE - 1)), roundi(lerpf(HIGH - GROUND - 1, 1.0, clampf(p.x / 75.0, 0.0, 1.0))))


## The pane, one pixel for each square. moment: seconds, for what drifts and twinkles.
static func picture(sky: Dictionary, unix: float, moment: float, clouds := 0.3, rain := 0.0) -> Image:
	var north: float = sky.at[0]
	var east: float = sky.at[1]
	var luck: int = hash(sky.of)
	var s := sun(north, east, unix)
	var dark := smoothstep(-3.0, -12.0, s.x)
	var grey := smoothstep(0.55, 1.0, clouds) * 0.55 + 0.25 * minf(rain * 2.0, 1.0)
	var p := Image.create_empty(WIDE, HIGH, false, Image.FORMAT_RGBAF)
	var top := _light(s.x, 1)
	var bottom := _light(s.x, 2)
	for y in HIGH:
		var c := top.lerp(bottom, roundf(pow(float(y) / (HIGH - GROUND), 1.4) * 6.0) / 6.0)
		var plain := c.get_luminance() * 0.8
		c = c.lerp(Color(plain, plain * 1.02, plain * 1.1), grey)
		for x in WIDE:
			p.set_pixel(x, y, c)
	# Stars, where there are no clouds.
	if dark > 0.05:
		for i in 26:
			var h := hash([luck, i])
			var glint := 0.65 + 0.35 * sin(moment * (0.6 + (h % 7) * 0.13) + h % 100)
			var x := h % WIDE
			var y := (h / 97) % (HIGH - GROUND)
			p.set_pixel(x, y, p.get_pixel(x, y).lerp(Color("f4f0ff"), dark * glint * (1.0 - clouds * 0.8)))
	var m := _square(moon(north, east, unix), north)
	var full := 0.5 - 0.5 * cos(moon_age(unix) * TAU)
	if full > 0.08:
		_disc(p, m, Color("f2ecd8"), 0.35 + 0.65 * dark, 1.0, full, moon_age(unix) < 0.5)
	if s.x > -3.0:
		_disc(p, _square(s, north), Color("fff3b8").lerp(Color("ff9d5c"), smoothstep(12.0, 0.0, s.x)), 1.0, 1.5, 1.0, true)
	# Clouds drift from one side to the other.
	var many := roundi(clouds * 9.0)
	var white := bottom.lerp(Color("ffffff"), 0.6 * (1.0 - dark)).lerp(Color("7d8496"), grey * 0.8)
	for i in many:
		var h := hash([luck, "cloud", i])
		var wide := 3 + h % 5
		var from := int(fposmod(float(h % 40) + moment * (0.10 + (h % 5) * 0.02), WIDE + 10.0)) - 8
		var y := 1 + (h / 53) % (HIGH - GROUND - 5)
		for x in range(from, from + wide):
			for k in 2:
				if x >= 0 and x < WIDE and not (k == 0 and (x == from or x == from + wide - 1)):
					p.set_pixel(x, y + k, p.get_pixel(x, y + k).lerp(white, 0.75 if k == 0 else 0.6))
	if rain > 0.02:
		for i in roundi(6.0 + 26.0 * minf(rain * 2.0, 1.0)):
			var h := hash([luck, "drop", i])
			var y := int(fposmod(h % 100 + moment * (9.0 + h % 4), HIGH - GROUND))
			p.set_pixel(h % WIDE, y, p.get_pixel(h % WIDE, y).lerp(Color("bcd6f2"), 0.5))
	# The ground, with somebody at home.
	var land := Color(LAND[luck % LAND.size()]).lerp(Color("141630"), 0.75 * dark + 0.15 * grey)
	for x in WIDE:
		var hill := 2 + int(1.5 + 1.4 * sin(x * 0.33 + luck % 10) + 0.8 * sin(x * 0.8 + luck % 7))
		for k in hill:
			p.set_pixel(x, HIGH - 1 - k, land.darkened(0.12 * (1.0 - float(k) / hill)))
	for i in 3:
		var h := hash([luck, "house", i])
		var x := 2 + h % (WIDE - 5)
		for a in 3:
			for b in 2:
				p.set_pixel(x + a, HIGH - 2 - b, land.lightened(0.14))
		# They light the lamps in the evening, and most of them sleep at night.
		var t := hour(east, unix)
		var up := (t < 22.5 + (h % 3) * 0.7 and t > 5.0) if i > 0 else true
		p.set_pixel(x + 1, HIGH - 2, land.lerp(Color(WINDOWS), dark * float(up)))
	return p


static func _disc(p: Image, at: Vector2i, color: Color, strong: float, reach: float, full: float, waxing: bool) -> void:
	for x in range(at.x - 2, at.x + 3):
		for y in range(at.y - 2, at.y + 3):
			if x < 0 or y < 0 or x >= WIDE or y >= HIGH or Vector2(x - at.x, y - at.y).length() > reach:
				continue
			var lit := true
			if full < 0.9: # only a part of it is lit
				var side := (x - at.x) if waxing else (at.x - x)
				lit = side > roundi(lerpf(1.0, -1.6, full))
			p.set_pixel(x, y, p.get_pixel(x, y).lerp(color, strong if lit else 0.12 * strong))


## As ink for a canvas: every square is four pixels wide.
static func ink(small: Image) -> Image:
	small.resize(CanvasBoard.PIXELS.x, CanvasBoard.PIXELS.y, Image.INTERPOLATE_NEAREST)
	return small


static func key(what: String, sky: Dictionary) -> String:
	return "%s@%s,%.2f,%.2f" % [what, str(sky.of).replace(",", "").replace("@", ""), sky.at[0], sky.at[1]]


## "early morning", and what the sky does.
static func told(sky: Dictionary, unix: float) -> String:
	var t := hour(sky.at[1], unix)
	var high := sun(sky.at[0], sky.at[1], unix).x
	var part := "the middle of the night" if t < 4.0 or t >= 23.0 else ("early morning" if t < 7.0 else ("morning" if t < 11.0 else ("noon" if t < 13.5 else ("afternoon" if t < 17.5 else ("evening" if t < 21.0 else "night")))))
	var light := "The sun is up" if high > 6.0 else ("The sun is just at the edge" if high > -4.0 else ("It's getting dark or light" if high > -12.0 else "It's dark"))
	return "it's %s at %s. %s there" % [part, sky.of, light]


static func recipe(sky: Dictionary, name: String) -> Dictionary:
	var p := picture(sky, Time.get_unix_time_from_system(), 0.0)
	p.convert(Image.FORMAT_RGB8)
	p.resize(WIDE * 3, HIGH * 3, Image.INTERPOLATE_NEAREST)
	return Pixels.recipe_from(p, name)
