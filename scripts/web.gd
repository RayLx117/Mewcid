class_name Web
extends Node
## A real web browser (Chromium), drawn onto a surface in this world. The animals and you use the
## very same one, at the same time if you like: whoever sits at a side of the computer has a page of their own there, see sit().
## Where people keep private things, and all else it remembers, is shared.
##
## It comes as an addon, see addons/README.md. Without it, or without internet, the computer only shows
## the time.

signal arrived(page: Page)           # what is on the screen now, after look()
signal lost(why: String)             # the page didn't come
signal you_see(page: Page, is_new: bool)      # a page of yours, never a private one

const VIEW := Vector2i(1120, 672)               # all of it
const TABS := 28                                 # the row of tabs
const BAR := 40 + TABS                           # and the address bar under it
const SIZE := Vector2i(1120, 672 - BAR)               # the page. Places on it are counted from its own corner
## Search engines: [where they are, how to ask right away]. The first two answer in words as well, above what they found. The last
## one doesn't want programs to search there, so only you do.
const SEARCH := {
	"Brave": ["https://search.brave.com/", "https://search.brave.com/search?q="],
	"DuckDuckGo": ["https://duckduckgo.com/", "https://duckduckgo.com/?kp=%s&q="],
	"Google": ["https://www.google.com/", "https://www.google.com/search?safe=%s&q="],
}
const THEIRS := ["Brave", "DuckDuckGo"]
const DICE := "https://en.wikipedia.org/wiki/Special:RandomInCategory/" # its own dice, when ours can't ask. See roller.gd
const MOST := 3                                  # pages at once: you, the cat and the raccoon
const SLEEPS_AFTER := 90.0                       # seconds of nobody using it
## Places where people keep their own things. No animal goes there, and none goes where you signed in.
const PRIVATE := "(?i)(^|\\.)(mail|accounts?|login|signin|auth|sso|bank|banking|pay|checkout|wallet|billing)\\.|paypal|venmo|coinbase|binance|(^|\\.)(discord|whatsapp|telegram|onlyfans|tinder|messenger)\\.|(login|signin|sign-in|signup|register|checkout|cart|subscribe|subscriptions?|pricing|billing|purchase|donate|giftcards?|gift-cards?|account)(/|\\?|$|\\.)"
## A name out there in the world. Not a number in any of the ways one can write it, and not this computer or what's around it.
const OUT_THERE := "^(?!.*(?:^|\\.)(?:local|localhost|localdomain|internal|intranet|private|corp|home|lan|arpa|test|invalid|onion)$)(?:[a-z0-9_](?:[a-z0-9_-]*[a-z0-9_])?\\.)+(?:[a-z]{2,}|xn--[a-z0-9-]+)$"

## Automatic checks put something else in the browser's place.
static var stand_in: Callable

static var theirs := "Brave"        # where the animals search
static var yours_is := "Google"     # and where you do
const LISTS := "https://easylist.to/easylist/"
const LIST_NAMES := ["easylist.txt", "easyprivacy.txt"]
## Somebody paid for that link. It leads there by a detour that counts who came.
const PAID_FOR := "(?i)googleadservices\\.|doubleclick\\.|googlesyndication\\.|/aclk\\?|/aclick\\?|/pagead/|/sspa/click|[?&]adurl=|/y\\.js\\?"
const LISTS_HERE := "user://ad_lists"
static var careful := false        # the search engines' own safe mode
static var _private: RegEx
static var _name: RegEx
static var _paid: RegEx

var on := true:                 # the switch in the menu
	get:
		return first.on if first else on
	set(value):
		on = value
var first: Web                  # the others belong to this one. It has none itself
var side := -1                  # of the computer, where this page is
var strain: Strain
var in_use := ""                # who has it: "", "you", or an animal's name
var yours := {}                 # hosts where you filled in something private; animals stay away
var shelf := Shelf.new()         # pages somebody kept, and where everyone has been. The same for all
var pointer := Vector2(SIZE) * Vector2(0.5, 0.8)
var ready_at := 0.0             # when the page that's there now had loaded, 0 while it's loading

var _others: Array[Web] = []
var _last := ""                 # who had it last
var tabs := Tabs.new()          # what everyone has open. The same for all
var strip: TabStrip
var _turning := false           # to another tab, so the next address isn't a step on
var _going_back := false
var _restore := 0.0             # so far down it was there
var _not_yet := false           # the film in front waits until somebody looks at the page
var _in_a_new_one := false      # what lies under the pointer goes into a tab of its own
var _browser: Control
var _view: SubViewport
var _script := ""
var _idle := 0.0
var _clock := 0.0
var _looking := false
var _buttons := 0
var _peek := 0.0
var _address: LineEdit
var _bar: Control
var _star: Button
var _lines: Button
var _paper: Button              # to print something of this page
var _picker: PagePicker
var _menu: PageMenu              # after a right click
var _asks_under := Vector2(-1, -1) # where that was
var _list: ShelfList
var speaker: Speaker              # what it sounds like
var sounds_from := Vector3(0, 2.0, 0) # where the computer is
var game_volume := 0.7           # how loud everything is
var desk: Desktop               # what is in front of the page: the desktop with its apps
var _title := ""                # of the page you're on, as far as it's known
var _noted := ""                # the last address of yours that was written down
var _refused := ""              # it's already on its way back from there
var _host := ""                 # where it is, to notice when a page sends it somewhere else
var seen: Page                  # what whoever sits here saw last
var beside: SideBySide          # what goes on between those who sit here


## Is there a browser in this copy of the game at all?
static func exists() -> bool:
	return stand_in.is_valid() or ClassDB.class_exists("CefTexture") and DisplayServer.get_name() != "headless"


## Why there is no browser, for whoever looks into the menu. A new Windows often hasn't got the files from Microsoft that it needs.
static func why_not() -> String:
	if OS.has_feature("windows"):
		for name: String in ["vcruntime140.dll", "vcruntime140_1.dll", "msvcp140.dll", "msvcp140_1.dll", "vcomp140.dll"]:
			if not FileAccess.file_exists(OS.get_environment("SystemRoot").path_join("System32").path_join(name)) and not FileAccess.file_exists(OS.get_executable_path().get_base_dir().path_join(name)):
				return "Windows is missing %s, please download the whole game once more" % name
		if FileAccess.file_exists(OS.get_executable_path().get_base_dir().path_join("gdcef.dll")):
			return "Windows didn't let the browser start"
	return "this copy has no browser in it"


func is_there() -> bool:
	return on and exists()


func is_open() -> bool:
	return _view != null and in_use != ""


## Everyone's pages, this one first.
func pages() -> Array[Web]:
	var out: Array[Web] = [self]
	out.append_array(_others)
	return out


func is_busy() -> bool:
	return pages().any(func(w: Web) -> bool: return not w.in_use in ["", "asks"])


## Who sits at a side of the computer, with a page open. null if nobody does.
func at_side(which: int) -> Web:
	for w in pages():
		if w.in_use != "" and w.side == which:
			return w
	return null


## A page each is the heaviest thing in this world. When it gets too much, the animals take turns. You never have to.
func has_room(who: String) -> bool:
	var busy := pages().filter(func(w: Web) -> bool: return w.in_use != "" and w.in_use != who).size()
	return is_there() and (who == "you" or busy < (1 if strain and strain.is_slow else MOST))


## Takes a seat at a side, with a page of its own. null if it's taken, or there are too many already.
func sit(who: String, which := -1) -> Web:
	var there := at_side(which) if which >= 0 else null
	if not has_room(who) or (there and there.in_use != who):
		return null
	var pick: Web = null
	var free: Array[Web] = []
	for w in pages():
		if w.in_use == who:
			pick = w
		elif w.in_use == "":
			free.append(w)
	if pick == null: # the one it had before, or one with nothing in it
		for w in free:
			if w._last == who or (w._browser == null and (pick == null or pick._last != who)):
				pick = w
	if pick == null and _others.size() < MOST - 1:
		pick = Web.new()
		pick.first = self
		pick.yours = yours
		pick.shelf = shelf
		pick.beside = beside
		pick.tabs = tabs
		pick.set_process(false) # this one does that
		_others.append(pick)
		add_child(pick)
	if pick == null:
		if free.is_empty():
			return null
		pick = free[0]
		pick._drop()
	pick.side = which
	return pick if pick.take(who) else null


func is_pressing() -> bool:
	return _buttons != 0


## The browser only hears keys while this window is the one you're looking at.
func can_type() -> bool:
	return stand_in.is_valid() or get_window().has_focus()


func picture() -> Texture2D:
	return _view.get_texture() if _view else null


## Takes the seat at the keyboard. False if someone else has it.
func take(who: String) -> bool:
	if not is_there() or (in_use != "" and in_use != who):
		return false
	in_use = who
	_last = who
	_open_a_tab()
	_wake()
	strip.write()
	desk.go_home()
	return true


## The browser in front, and the keys go to the page.
func show_page() -> void:
	if _not_yet:
		go_to_tab(tabs.place_of(in_use, tabs.now(in_use)), true)
	if _browser:
		_browser.grab_focus()


func show_desk() -> void:
	if desk:
		if _list:
			show_list()
		_stop_picking()
		close_menu()
		var had := _view.gui_get_focus_owner()
		if had:
			had.release_focus()
		desk.go_home()


func is_on_page() -> bool:
	return desk != null and not desk.visible


func give_back(who: String) -> void:
	if in_use == who:
		if _buttons:
			press(false)
		if who == "you" and _browser and str(_browser.get("url")).begins_with("http"):
			look() # how far down, and how far into the film
		if _list:
			show_list()
		_stop_picking()
		close_menu()
		in_use = ""
		seen = null
		_idle = 0.0


## The big lists every ad blocker uses, kept up by people who do nothing else. Each game gets its own copy from them, new every
## month. The browser reads them when it starts, so what comes in now counts from the next start on.
static func fetch_the_lists(services: Services) -> void:
	for name: String in LIST_NAMES:
		services.ask_file(LISTS + name, func(bytes: PackedByteArray) -> void:
			if not is_a_list(bytes):
				return
			DirAccess.make_dir_recursive_absolute(LISTS_HERE)
			var file := FileAccess.open(LISTS_HERE.path_join(name), FileAccess.WRITE)
			if file:
				file.store_buffer(bytes))


static func is_a_list(bytes: PackedByteArray) -> bool:
	return bytes.size() > 50000 and bytes.size() < 12000000 and bytes.slice(0, 40).get_string_from_ascii().begins_with("[Adblock")


## The browser reads the list of what it must not load as a plain file, and in the finished game there is none: everything
## is packed into one. So a copy is laid beside the world first.
static func _lay_out_the_rules() -> void:
	const RULES := "godot_cef/network/adblock_rules_path"
	var copy := "user://no_ads.txt"
	var file := FileAccess.open(copy, FileAccess.WRITE)
	if file == null:
		push_warning("The list of ads couldn't be laid out: " + error_string(FileAccess.get_open_error()))
		return
	file.store_string(FileAccess.get_file_as_string("res://web/no_ads.txt"))
	for name: String in LIST_NAMES:
		var more := FileAccess.get_file_as_bytes(LISTS_HERE.path_join(name)) if FileAccess.file_exists(LISTS_HERE.path_join(name)) else PackedByteArray()
		if is_a_list(more):
			file.store_string("\n")
			file.store_buffer(more)
	file.close()
	ProjectSettings.set_setting(RULES, ProjectSettings.globalize_path(copy))


func _wake() -> void:
	if _browser == null:
		_view = SubViewport.new()
		_view.size = VIEW
		_view.disable_3d = true
		_view.handle_input_locally = true
		_view.gui_embed_subwindows = true
		add_child(_view)
		_script = FileAccess.get_file_as_string("res://web/eyes.js")
		_lay_out_the_rules()
		_browser = stand_in.call() if stand_in.is_valid() else ClassDB.instantiate("CefTexture")
		if tabs.of(in_use).is_empty():
			tabs.add(in_use, home(in_use))
		var front := tabs.now(in_use)
		_not_yet = in_use == "you" and Channels.film_id(front.address) != "" # nobody wants to hear that before the browser is open
		_turning = true
		_restore = front.down
		_browser.set("url", "about:blank" if _not_yet else Tabs.address_of(front))
		_browser.set("background_color", Color("f4f1ea"))
		_browser.set("popup_policy", 2)          # a new window opens here instead, if someone clicked for it
		_browser.set("permission_policy", 0)     # no camera, no microphone, no place, nothing
		_browser.set("dialog_policy", 2)         # and no windows asking for files
		_browser.set("position", Vector2(0, BAR))
		_browser.set("size", Vector2(SIZE))
		_connect("load_started", func(_url: String) -> void:
			ready_at = 0.0
			close_menu()
			seen = null)
		_connect("url_changed", func(url: String) -> void:
			if not url.begins_with("http"):
				return
			_title = ""
			_tab_moves(url)
			_show_star()
			var there := Page.host_of(url)
			if there != _host:
				_host = there
				_refused = url if _not_there(url) else "" # don't wait until all of it is loaded
			if not _address.has_focus():
				_address.text = url)
		_connect("load_finished", _on_loaded)
		_connect("load_error", _on_error)
		_connect("ipc_message", _on_message)
		_connect("popup_requested", func(url: String, _how: int, clicked: bool) -> void:
			if clicked and in_use == "you" and address_is_fine(url):
				new_tab(url)
			elif clicked:
				open(url)) # and open() only knows the web, no files on this computer
		# Downloads only happen if someone answers "download_requested". Nobody does. But if you wanted one, its address goes to the
		# printer, which fetches it by itself, reads the shape in it, and keeps nothing.
		_listen_for_files()
		_view.add_child(_browser)
		_build_bar()
		desk = Desktop.new(self)
		_view.add_child(desk)
		speaker = Speaker.new(_browser)
		add_child(speaker)
	_browser.set("browser_hidden", false)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _connect(what: String, to: Callable) -> void:
	if _browser.has_signal(what):
		_browser.connect(what, to)


## Back, forward, again, and where you are. As small as it can be.
func _build_bar() -> void:
	_bar = ColorRect.new()
	_bar.color = Color("18223c")
	_bar.position = Vector2(0, TABS)
	_bar.size = Vector2(VIEW.x, BAR - TABS)
	_view.add_child(_bar)
	strip = TabStrip.new(self)
	_view.add_child(strip)
	var x := 8.0
	for b: Array in [["_", show_desk], ["<", func() -> void: back()], [">", func() -> void: _browser.call("go_forward")], ["o", func() -> void: _browser.call("reload")]]:
		var button := Button.new()
		button.text = b[0]
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.position = Vector2(x, 4)
		button.size = Vector2(34, 32)
		button.pressed.connect(b[1])
		_bar.add_child(button)
		x += 38.0
	_address = LineEdit.new()
	_address.position = Vector2(x + 4, 5)
	_address.size = Vector2(VIEW.x - x - 14 - 164, 30)
	_address.select_all_on_focus = true
	_address.context_menu_enabled = false
	_address.placeholder_text = "search, or type an address"
	_address.add_theme_font_size_override("font_size", 16)
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("0d1426")
	paper.content_margin_left = 12
	_address.add_theme_stylebox_override("normal", paper)
	_address.add_theme_stylebox_override("focus", paper)
	_address.text_submitted.connect(func(words: String) -> void:
		_browser.grab_focus()
		open(address_for(words, in_use)))
	_bar.add_child(_address)
	var right := VIEW.x - 164.0
	for b: Array in [["\ue002", pick_something], ["⌂", go_home], ["\ue000", keep_or_not], ["=", show_list]]:
		var button := Button.new()
		button.text = b[0]
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.position = Vector2(right, 4)
		button.size = Vector2(38, 32)
		button.pressed.connect(b[1])
		_bar.add_child(button)
		right += 40.0
		match b[0]:
			"\ue000": _star = button
			"=": _lines = button
			"\ue002": _paper = button
	_show_waiting()


# --- Tabs ---------------------------------------------------------------------------------

## You find it as you left it. The animals too, but they begin on a fresh one: the others are still there beside it.
func _open_a_tab() -> void:
	var all := tabs.of(in_use)
	if in_use == "you" and not all.is_empty():
		return
	for i in all.size():
		if Tabs.is_empty(all[i]):
			tabs.turn_to(in_use, i)
			if _browser and Page.host_of(address()) != Page.host_of(home(in_use)):
				go_to_tab(i, true)
			return
	var i := tabs.add(in_use, home(in_use))
	tabs.turn_to(in_use, i)
	if _browser:
		go_to_tab(i, true)


## Brings one to the front, and its page back to where it was.
func go_to_tab(i: int, again := false) -> void:
	var all := tabs.of(in_use)
	if _browser == null or i < 0 or i >= all.size() or is_same(all[i], tabs.now(in_use)) and not again:
		return
	var t: Dictionary = all[i]
	if in_use != "you" and not may_go(t.address): # it isn't allowed there any more
		t.merge(Tabs.tab(home(in_use)), true)
	tabs.turn_to(in_use, i)
	close_menu()
	t.here = 0
	t.at = Time.get_unix_time_from_system()
	_not_yet = false
	_turning = true
	_going_back = false
	_restore = t.down
	_title = t.title
	ready_at = 0.0
	seen = null
	_address.text = t.address
	_browser.set("url", Tabs.address_of(t))
	_browser.grab_focus()


func new_tab(url := "", in_front := true, title := "", about := "") -> void:
	if in_use == "" or _browser == null:
		return
	var i := tabs.add(in_use, url if url != "" else home(in_use), title, about)
	if in_front:
		go_to_tab(i, true)


## The last one can't be closed. It becomes an empty one.
func close_tab(i: int) -> void:
	var all := tabs.of(in_use)
	if all.size() == 1:
		all[0].merge(Tabs.tab(home(in_use)), true)
		go_to_tab(0, true)
	elif tabs.drop(in_use, i):
		go_to_tab(tabs.at[in_use], true)


## The page in front is another one now.
func _tab_moves(url: String) -> void:
	var t := tabs.now(in_use if in_use != "" else _last)
	if t.is_empty():
		return
	var same := Surfing.page_key(t.address) == Surfing.page_key(url)
	if not _turning and not same:
		if _going_back:
			t.before.pop_back()
		else:
			t.before.append(t.address)
			t.here += 1
			if t.before.size() > 30:
				t.before.pop_front()
		t.merge({"title": "", "down": 0.0, "past": 0.0, "left": 0.0, "later": false}, true)
	_turning = false
	_going_back = false
	t.address = url
	t.at = Time.get_unix_time_from_system()
	tabs.changed.emit(in_use)


## What the page in front looks like right now belongs to its tab.
func _note(page: Page) -> void:
	var t := tabs.now(in_use if in_use != "" else _last)
	if t.is_empty() or Surfing.page_key(t.address) != Surfing.page_key(page.address):
		return
	var was := str(t.title) + str(Tabs.is_halfway(t))
	if page.title != "":
		t.title = page.title.left(120)
	if ready_at > 0.0 and _restore <= 0.0:
		t.down = page.down * page.own.y / maxf(page.size.y, 1.0)
	if not page.film.is_empty() and not page.film.ad and page.film.past > 0.0:
		t.past = page.film.past if not page.film.over else 0.0
		t.left = page.film.left
	if was != str(t.title) + str(Tabs.is_halfway(t)):
		tabs.changed.emit(in_use)


func address_is_fine(url: String) -> bool:
	return url.begins_with("https://") or url.begins_with("http://")


func address() -> String:
	return str(_browser.get("url")) if _browser else ""


## You keep this page, or let it go again.
func keep_or_not() -> void:
	if shelf.find(address()).is_empty():
		shelf.keep(address(), _title, "you")
	else:
		shelf.drop(address())
	_show_star()


func _show_star() -> void:
	if _star:
		var is_kept := not shelf.find(address()).is_empty()
		_star.text = "\ue001" if is_kept else "\ue000"
		_star.add_theme_color_override("font_color", Color("ffd36b") if is_kept else Color("e9f1ff"))


## Back to where every search begins.
func go_home() -> void:
	_browser.grab_focus()
	open(home(in_use if in_use != "" else "you"))


## "Look at this." They'll come to it when they are done with what they're reading.
func show_them() -> int:
	return beside.you_show(address(), _title) if beside else 0


## Something you should see waits in the list.
func _show_waiting() -> void:
	if _lines:
		_lines.add_theme_color_override("font_color", Color("ff8fc4") if beside and not beside.waiting_for("you").is_empty() else Color("e9f1ff"))


func _listen_for_files() -> void:
	for s: Dictionary in _browser.get_signal_list():
		if s.name == "download_requested" and s.args.size() > 0:
			var to := func(what: Variant) -> void:
				var url: String = what if what is String else str(what.get("url")) if what is Object else ""
				if in_use == "you" and url.begins_with("https://"):
					var shop := desk.to_print()
					if shop:
						shop.fetch(url, _title)
			_browser.connect(s.name, to.unbind(s.args.size() - 1) if s.args.size() > 1 else to)


## You want something from this page on paper: every picture on it can be clicked now.
func pick_something() -> void:
	if in_use != "you":
		return
	if _picker:
		_stop_picking()
		return
	if _list:
		show_list()
	desk.open_app("browser")
	_picker = PagePicker.new()
	_picker.left.connect(_stop_picking)
	_picker.picked.connect(func(where: String, name: String) -> void:
		_stop_picking()
		desk.to_print().fetch(where, name))
	_picker.cut_out.connect(func(at: Rect2, name: String) -> void:
		if name.strip_edges().length() < 3:
			name = _title
		_stop_picking()
		if not stand_in.is_valid(): # the page without the shade over it
			for i in 2:
				await RenderingServer.frame_post_draw
			if in_use != "you":
				return
		var image := piece(at)
		desk.to_print().take_picture(image, name))
	_view.add_child(_picker)
	var mine := _picker
	arrived.connect(func(page: Page) -> void:
		if is_instance_valid(mine) and not mine.is_queued_for_deletion():
			mine.show_page(page), CONNECT_ONE_SHOT)
	look()


## What can be done with what lies there, as soon as the page has said what that is.
func right_click(at: Vector2) -> void:
	close_menu()
	_in_a_new_one = false
	if _browser == null or _picker or not is_on_page() or in_use != "you":
		return
	_asks_under = at
	_browser.call("eval", FileAccess.get_file_as_string("res://web/under.js").replace("X = 0, Y = 0", "X = %d / %d * innerWidth, Y = %d / %d * innerHeight" % [int(at.x), SIZE.x, int(at.y), SIZE.y]))


func close_menu() -> void:
	_asks_under = Vector2(-1, -1)
	if _menu:
		_menu.queue_free()
		_menu = null


## what: as web/under.js sends it, checked.
func _open_menu(what: Dictionary) -> void:
	var gold := Color("ffd36b")
	var rows := []
	var name: String = what.name
	if what.picture.has_area():
		for kind: String in ["picture", "thing", "statue", "building"]:
			rows.append([{"picture": "print it on paper", "thing": "print it as an object", "statue": "print it as a statue", "building": "print a building out of it"}[kind], func() -> void: _print_that(what.picture, name, what.from, kind), gold])
	if what.place.size() == 2:
		rows.append(["print the building that stands here", func() -> void: desk.to_print().take_place(what.place[0], what.place[1]), gold])
	elif what.stands and what.title.length() > 2:
		rows.append(["print the building: " + what.title.left(24), func() -> void: desk.to_print().build_that(what.title), gold])
	var file: String = what.to.get_slice("?", 0).get_extension().to_lower()
	if file in ["glb", "stl", "obj"]:
		rows.append(["print this 3D file", func() -> void: desk.to_print().fetch(what.to, what.link if what.link.length() > 2 else name), gold])
	if not rows.is_empty():
		rows.append([])
	if what.to != "":
		rows.append(["open it in a new tab", func() -> void: new_tab(what.to)])
	rows.append(["cut out a piece of the page", pick_something])
	if what.marked.length() > 1:
		rows.append(["search for \"%s\"" % what.marked.left(24), func() -> void: open(ask_address(what.marked, "you"))])
	rows.append([])
	rows.append(["back", func() -> void: back()])
	rows.append(["keep this page" if shelf.find(address()).is_empty() else "don't keep this page", keep_or_not])
	if beside:
		rows.append(["show it to the cat and the raccoon", show_them])
	_menu = PageMenu.new(_asks_under + Vector2(0, BAR), rows)
	_menu.chosen.connect(func(does: Callable) -> void:
		close_menu()
		if does.is_valid():
			does.call())
	_view.add_child(_menu)


## First what is on the screen, right away. If the page has it bigger, that comes after.
func _print_that(at: Rect2, name: String, from: String, kind: String) -> void:
	if not stand_in.is_valid(): # without the menu over it
		for i in 2:
			await RenderingServer.frame_post_draw
		if in_use != "you":
			return
	var image := piece(at)
	var shop := desk.to_print()
	if shop == null:
		return
	shop.made = kind
	shop.take_picture(image, name if name.strip_edges().length() > 2 else _title)
	if from != "":
		shop.take_bigger(from, image.get_width() if image else 0)


func _under_is(message: String) -> void:
	var d: Variant = JSON.parse_string(message.left(20000))
	if not d is Dictionary or _asks_under.x < 0.0 or in_use != "you" or not is_on_page():
		return
	var word := func(v: Variant, most: int) -> String: return Page._words(v, most)
	var own := Vector2(Page._number(d.get("wide")), Page._number(d.get("high")))
	Page._by = Vector2(SIZE) / own if own.x > 100.0 and own.y > 100.0 else Vector2.ONE
	var out := {"picture": Rect2(), "name": "", "from": "", "to": "", "link": "", "marked": word.call(d.get("marked"), 200), "title": word.call(d.get("title"), 90), "place": [], "stands": d.get("stands") == true}
	if d.get("picture") is Dictionary:
		out.picture = Page._box(d.picture.get("at")).intersection(Rect2(Vector2.ZERO, SIZE))
		out.name = word.call(d.picture.get("words"), 140)
		out.from = word.call(d.picture.get("from"), 1500)
	if d.get("link") is Dictionary:
		out.to = word.call(d.link.get("to"), 1400)
		out.link = word.call(d.link.get("words"), 90)
	if minf(out.picture.size.x, out.picture.size.y) < 24.0:
		out.picture = Rect2()
	if d.get("place") is Array and d.place.size() == 2 and d.place.all(func(v: Variant) -> bool: return v is float and is_finite(v)) and absf(d.place[0]) < 85.0 and absf(d.place[1]) <= 180.0:
		out.place = d.place
	if not _in_a_new_one:
		_open_menu(out)
	elif address_is_fine(out.to): # behind this one, to look at later
		new_tab(out.to, false, out.link)
	_in_a_new_one = false


func _stop_picking() -> void:
	if _picker:
		_view.remove_child(_picker)
		_picker.queue_free()
		_picker = null


func show_list() -> void:
	if _list:
		_list.queue_free()
		_list = null
		return
	_list = ShelfList.new(shelf, beside)
	_list.position = Vector2(VIEW.x - 520, BAR)
	_list.size = Vector2(520, VIEW.y - BAR)
	_list.shows.connect(show_them)
	_list.picked.connect(func(where: String) -> void:
		show_list()
		_browser.grab_focus()
		open(where))
	_view.add_child(_list)


## What someone typed: an address, or words to search for.
static func address_for(words: String, who := "you") -> String:
	words = words.strip_edges()
	if words.begins_with("https://") or words.begins_with("http://"):
		return words
	if words.contains(".") and not words.contains(" ") and not words.ends_with(".") and not words.contains(":"):
		return "https://" + words
	return ask_address(words, who)


static func home(who: String) -> String:
	return SEARCH[yours_is if who == "you" else theirs][0]


static func ask_address(words: String, who: String) -> String:
	var with := yours_is if who == "you" else theirs
	var how: String = SEARCH[with][1]
	if how.contains("%s"):
		how = how % {"DuckDuckGo": "1" if careful else "-2", "Google": "active" if careful else "off"}[with]
	return how + words.uri_encode()


## Where one gets an answer in whole sentences.
static func answers_address(words: String) -> String:
	return SEARCH.Brave[0] + "ask?q=" + words.uri_encode() if theirs == "Brave" else ask_address(words, "asks")


static func pictures_of(words: String, who: String) -> String:
	if who != "you" and Gate.is_bare(words):
		words += " museum"
	if (yours_is if who == "you" else theirs) == "Brave":
		return SEARCH.Brave[0] + "images?q=" + words.uri_encode()
	return ask_address(words, who) + "&iax=images&ia=images"


static func videos_of(words: String, who: String) -> String:
	if (yours_is if who == "you" else theirs) == "Brave":
		return SEARCH.Brave[0] + "videos?q=" + words.uri_encode()
	return ask_address(words, who) + "&iax=videos&ia=videos"


static func shows_videos(address: String) -> bool:
	return address.contains("/videos?q=") or address.contains("ia=videos")


static func shows_pictures(address: String) -> bool:
	return address.contains("/images?q=") or address.contains("ia=images")


## Is that one of the search engines? Not everything that belongs to one, only the searching.
static func is_search(host: String) -> bool:
	return SEARCH.keys().any(func(name: String) -> bool: return Page.host_of(SEARCH[name][0]) == host)


## One of them asked if it's a robot. Then the other one, for as long as this goes on. It never argues.
static func try_another() -> void:
	theirs = THEIRS[(THEIRS.find(theirs) + 1) % THEIRS.size()]


func _process(delta: float) -> void:
	for w in _others:
		w._process(delta)
	_clock += delta
	if desk and in_use != "":
		desk.pass_time(delta)
	if stand_in.is_valid() and _browser:
		_browser.call("pass_time", delta)
	if speaker:
		var top := first if first else self
		speaker.position = top.sounds_from + Basis(Vector3.UP, maxi(side, 0) * PI * 0.5) * Vector3(0, 0, 1.6)
		speaker.pass_time(delta, in_use != "", top.game_volume)
	if in_use == "you" and ready_at > 0.0: # only to notice where you fill in something private
		_peek -= delta
		if _peek <= 0.0:
			_peek = 1.5
			look()
	if _browser == null or in_use != "":
		return
	_idle += delta
	if _view.render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_browser.set("browser_hidden", true)
	if _idle > SLEEPS_AFTER: # give the memory back
		_drop()


func _drop() -> void:
	if speaker:
		speaker.queue_free()
		speaker = null
	_list = null
	_menu = null
	strip = null
	_not_yet = false
	_turning = false
	_restore = 0.0
	desk = null
	_star = null
	_lines = null
	seen = null
	_title = ""
	if _view:
		_view.queue_free()
	_view = null
	_browser = null
	ready_at = 0.0


# --- Going somewhere ----------------------------------------------------------------------

func open(url: String) -> void:
	if _browser and ((in_use == "you" and (url.begins_with("https://") or url.begins_with("http://"))) or may_go(url)):
		ready_at = 0.0
		_browser.set("url", url)


func back() -> bool:
	var t := tabs.now(in_use)
	if _browser == null or t.is_empty() or t.before.is_empty():
		return false
	ready_at = 0.0
	_going_back = true
	if t.here > 0 and _browser.call("can_go_back"):
		t.here -= 1
		_browser.call("go_back")
	else: # that was before it turned to another tab
		_browser.set("url", t.before.back())
	return true


## Where an animal may go: anywhere that's safe to reach, but not where people keep private things.
func may_go(url: String) -> bool:
	if not url.begins_with("https://") or url.length() > 1400:
		return false
	if _private == null:
		_private = RegEx.create_from_string(PRIVATE)
		_name = RegEx.create_from_string(OUT_THERE)
	var host := Page.host_of(url)
	if _name.search(host) == null or yours.has(site_of(host)) or not _is_plain(url):
		return false
	for name: String in SEARCH: # of a search engine only the searching, nothing about itself
		var its := Page.host_of(SEARCH[name][0])
		if site_of(host) == site_of(its) and (name == "Google" and (host == its or host == "google.com") or name != "Google"):
			var there := url.get_slice("://", 1).get_slice("#", 0).get_slice("?", 0).trim_suffix("/")
			if name == "Google" or host != its or not there in [its, its + "/images", its + "/videos", its + "/ask", SEARCH[name][1].get_slice("://", 1).get_slice("?", 0).trim_suffix("/")]:
				return false
	if is_search(host): # what you ask them to look for is typed as you said it
		return not Gate.never(url.uri_decode().replace("+", " "))
	if _private.search(host) or _private.search(url.get_slice("://", 1).get_slice("?", 0)) or is_paid_for(url):
		return false
	if url.contains("action=edit") or url.contains("Special:") and not (url.begins_with(DICE) and not url.contains("?")): # it reads, it doesn't write into other people's books
		return false
	var file := url.get_slice("?", 0).get_extension().to_lower()
	if file in ["exe", "msi", "zip", "rar", "7z", "dmg", "apk", "bat", "cmd", "scr", "jar", "iso", "torrent", "ps1", "pdf"]:
		return false
	return Gate.kind_words(url.uri_decode().replace("-", " ").replace("_", " ").replace("/", " ").replace(".", " ").replace("+", " "))


static func is_paid_for(url: String) -> bool:
	if _paid == null:
		_paid = RegEx.create_from_string(PAID_FOR)
	return _paid.search(url) != null


## Nothing in it that could mean something else further on: no spaces, no new lines, and no other door than the usual one.
static func _is_plain(url: String) -> bool:
	for i in url.length():
		if url.unicode_at(i) < 33 or url.unicode_at(i) == 127:
			return false
	var place := url.get_slice("://", 1).get_slice("/", 0).get_slice("?", 0).get_slice("#", 0)
	return not place.contains("@") and not place.contains("\\") and (not place.contains(":") or place.ends_with(":443"))


## "accounts.example.com" and "www.example.com" are both "example.com".
static func site_of(host: String) -> String:
	var parts := host.split(".", false)
	var many := 3 if parts.size() > 2 and parts[-2].length() <= 3 and parts[-1].length() == 2 else 2 # "co.uk"
	return ".".join(parts.slice(-many))


func loaded_for() -> float:
	return _clock - ready_at if ready_at > 0.0 else 0.0


## An animal was sent somewhere it shouldn't be. Then it turns around.
func _not_there(url: String) -> bool:
	if in_use == "you" or in_use == "" or not url.begins_with("http") or may_go(url):
		return false
	if not back():
		_browser.set("url", home(in_use))
	return true


func _on_loaded(url: String, code: int) -> void:
	if url == _refused or _not_there(url):
		return
	if not url.begins_with("http"):
		return
	if Page.host_of(url) == "search.brave.com": # it keeps that in a cookie, there is no address for it
		_browser.call("eval", "document.cookie = 'safesearch=%s; path=/; max-age=31536000; secure; samesite=lax'" % ("strict" if careful else "off"))
	if _restore > 0.0:
		_browser.call("eval", "scrollTo(0, %d)" % int(_restore))
		_restore = 0.0
	if code >= 400:
		lost.emit("NOTHING THERE")
	ready_at = maxf(_clock, 0.001)


func _on_error(_url: String, code: int, _text: String) -> void:
	if code != -3: # -3 only means something else was opened first
		lost.emit("NOBODY ANSWERS")


# --- Eyes ---------------------------------------------------------------------------------

## Look at the page. What is there comes with "arrived".
func look(only_the_film := false) -> void:
	if _browser:
		_looking = true
		_browser.call("eval", _script.replace("ONLY_THE_FILM = false", "ONLY_THE_FILM = true") if only_the_film else _script)


func _on_message(message: String) -> void:
	if message.begins_with("{\"under\":1"):
		_under_is(message)
		return
	if not _looking:
		return
	var page := Page.from_message(message)
	if page:
		_looking = false
		if page.host() != Page.host_of(address()): # a page can't say it's another one
			page.address = address()
		seen = page
		_note(page)
		if in_use == "you":
			_title = page.title
			if page.secret and not yours.has(site_of(page.host())): # from now on nobody is told about this place
				yours[site_of(page.host())] = true
				shelf.lately = shelf.lately.filter(func(v: Dictionary) -> bool: return site_of(Page.host_of(v.address)) != site_of(page.host()))
			if may_go(page.address):
				var is_new := page.address != _noted
				_noted = page.address
				if is_new:
					shelf.was_at(page.address, page.title, "you")
				(first if first else self).you_see.emit(page, is_new)
		arrived.emit(page)


## A piece of the page as it really looks right now, or null.
func piece(at: Rect2) -> Image:
	if _view == null:
		return null
	if stand_in.is_valid():
		return _browser.call("paint", at)
	var whole := _view.get_texture().get_image()
	var part := Rect2i(at).intersection(Rect2i(Vector2i.ZERO, SIZE))
	part.position.y += BAR
	if whole == null or part.size.x < 24 or part.size.y < 24:
		return null
	var out := whole.get_region(part)
	out.convert(Image.FORMAT_RGBA8)
	return out


# --- Hands --------------------------------------------------------------------------------

## Move the pointer. The same as your mouse, also for the page.
func point(at: Vector2) -> void:
	at = at.clamp(Vector2(0, -BAR), Vector2(SIZE) - Vector2.ONE)
	var e := InputEventMouseMotion.new()
	e.position = at + Vector2(0, BAR)
	e.global_position = e.position
	e.relative = at - pointer
	e.button_mask = _buttons as MouseButtonMask
	pointer = at
	_send(e)


func press(down: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var bit := 1 << (button - 1)
	_buttons = _buttons | bit if down else _buttons & ~bit
	var e := InputEventMouseButton.new()
	e.position = pointer + Vector2(0, BAR)
	e.global_position = e.position
	e.button_index = button
	e.button_mask = _buttons as MouseButtonMask
	e.pressed = down
	_send(e)


func scroll(up: bool, how_much := 1.0) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = pointer + Vector2(0, BAR)
		e.global_position = e.position
		e.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
		e.factor = how_much
		e.pressed = down
		_send(e)


func type(letter: String) -> void:
	var code := OS.find_keycode_from_string("Space" if letter == " " else letter.to_upper())
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.key_label = code
		e.unicode = letter.unicode_at(0)
		e.pressed = down
		_send(e)


func key(code: Key, ctrl := false) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.key_label = code
		e.ctrl_pressed = ctrl
		e.pressed = down
		_send(e)


## Your own mouse and keyboard, passed on as they are. at: where on the whole view, for the mouse.
func pass_on(event: InputEvent, at := Vector2.ZERO) -> void:
	if event is InputEventKey and event.keycode == KEY_D and event.ctrl_pressed:
		if event.pressed and not event.echo:
			keep_or_not()
		return
	if event is InputEventKey and event.ctrl_pressed and event.keycode in [KEY_T, KEY_W, KEY_TAB] and is_on_page():
		if event.pressed and not event.echo:
			var front := tabs.place_of(in_use, tabs.now(in_use))
			match event.keycode:
				KEY_T: new_tab()
				KEY_W: close_tab(front)
				KEY_TAB: go_to_tab(posmod(front + (-1 if event.shift_pressed else 1), tabs.of(in_use).size()))
		return
	if event is InputEventMouse:
		event = event.duplicate()
		event.position = at
		event.global_position = at
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and is_on_page() and not _picker:
			if event.pressed and at.y > BAR and not (_list and at.x > _list.position.x):
				right_click(at - Vector2(0, BAR))
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE and is_on_page() and not _picker and at.y > BAR:
			if event.pressed:
				right_click(at - Vector2(0, BAR))
				_in_a_new_one = true
			return
	elif event is InputEventKey and event.pressed and _menu:
		close_menu()
	_send(event)


func _send(event: InputEvent) -> void:
	if stand_in.is_valid() and event is InputEventKey and not _address.has_focus() and is_on_page():
		_browser.call("key_down", event)
	elif _view:
		_view.push_input(event, true)
