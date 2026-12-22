class_name Mailbox
extends Node
## A small mailbox for other programs on this computer: a script, a smart lamp, whatever you like. They drop
## in a few words or a number, and something here may be tied to it. Off until you turn it on.
##
## Only this computer can reach it, only with the secret address, and web pages can't use it. It takes
## little notes and gives nothing back. A note is only ever words or a number, never an order.
##
##   curl -d '{"name": "kettle", "value": 0.8, "words": "the water is ready"}' <address>

signal got(name: String, words: String)

const PORT := 7846
const MOST := 4096          # bytes in a note
const PATIENCE := 3.0
const PER_MINUTE := 60

var on := false:
	set(value):
		on = value
		_open_or_close()
var secret := ""
var numbers := {}            # name -> the last number, 0 to 1

var _server := TCPServer.new()
var _guests: Array = []      # [connection, what came so far, since when]
var _count := 0
var _minute := 0


func address() -> String:
	return "http://127.0.0.1:%d/%s" % [PORT, secret]


func is_open() -> bool:
	return _server.is_listening()


func _open_or_close() -> void:
	if on and not _server.is_listening():
		if secret == "":
			secret = Crypto.new().generate_random_bytes(12).hex_encode()
		_server.listen(PORT, "127.0.0.1")
	elif not on:
		_server.stop()
		for g: Array in _guests:
			g[0].disconnect_from_host()
		_guests.clear()


func _process(_delta: float) -> void:
	if not _server.is_listening():
		return
	var now := Time.get_ticks_msec() * 0.001
	while _server.is_connection_available():
		var guest := _server.take_connection()
		if _guests.size() < 4:
			_guests.append([guest, PackedByteArray(), now])
		else:
			guest.disconnect_from_host()
	for g: Array in _guests.duplicate():
		var peer: StreamPeerTCP = g[0]
		peer.poll()
		var there := peer.get_available_bytes()
		if there > 0:
			g[1].append_array(peer.get_data(mini(there, MOST + 2000))[1])
		var answer := _read(g[1])
		if answer == 0 and peer.get_status() == StreamPeerTCP.STATUS_CONNECTED and now - g[2] < PATIENCE and g[1].size() < MOST + 2000:
			continue
		if answer != 0:
			peer.put_data(("HTTP/1.1 %d %s\r\nContent-Length: 0\r\nConnection: close\r\n\r\n" % [answer, "OK" if answer == 204 else "No"]).to_ascii_buffer())
		peer.disconnect_from_host()
		_guests.erase(g)


## 0: not all there yet. Otherwise how it went.
func _read(bytes: PackedByteArray) -> int:
	var text := bytes.get_string_from_utf8() if bytes.size() > 0 else ""
	var end := text.find("\r\n\r\n")
	if end < 0:
		return 0
	var lines := text.left(end).split("\r\n")
	var length := -1
	for line in lines.slice(1):
		var key := line.get_slice(":", 0).strip_edges().to_lower()
		if key in ["origin", "referer"] or key.begins_with("sec-fetch"):
			return 403 # that's a web page, not a program of yours
		if key == "content-length":
			length = int(line.get_slice(":", 1))
	if not lines[0].begins_with("POST /%s HTTP/" % secret):
		return 404
	if length < 0 or length > MOST:
		return 413
	var head := text.left(end + 4).to_utf8_buffer().size()
	if bytes.size() < head + length:
		return 0
	var minute := int(Time.get_unix_time_from_system() / 60.0)
	if minute != _minute:
		_minute = minute
		_count = 0
	_count += 1
	if _count > PER_MINUTE:
		return 429
	return 204 if take(bytes.slice(head, head + length).get_string_from_utf8()) else 400


## A note, if it is one.
func take(note: String) -> bool:
	var d: Variant = Services.parse(note)
	if not d is Dictionary:
		return false
	var name := Gate.plain(str(d.get("name", ""))).left(24).to_lower()
	var words := Gate.plain(str(d.get("words", ""))).left(160)
	if not Gate.kind_words(name + ". " + words) or (words == "" and not d.has("value")):
		return false
	var n := Services.number(d.get("value"))
	if not is_nan(n) and name != "":
		numbers[name] = clampf(n, 0.0, 1.0)
		if numbers.size() > 40:
			numbers.erase(numbers.keys()[0])
	got.emit(name, words)
	return true
