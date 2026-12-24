class_name Ahead
extends RefCounted
## The long lists (what people say, how words are written, which models there are) take most of a second to go through. That happens beside
## the game while it starts, so the first word you say doesn't make everything stand still. Whoever needs one of them before
## that waits here. The lists only use what is their own, so nothing else has to know about it.

static var _busy := false
static var _me := -1


static func begin() -> void:
	if _busy:
		return
	_busy = true
	Gate.kind_words("")
	WorkerThreadPool.add_task(func() -> void:
		_me = OS.get_thread_caller_id()
		for list: Callable in [Ear._open, Spelling._open, Takes._open, Kinds._open, ModelShelf._open]:
			list.call()
		_me = -1
		_busy = false, false, "the long lists")


static func wait() -> void:
	while _busy and OS.get_thread_caller_id() != _me:
		OS.delay_usec(200)
