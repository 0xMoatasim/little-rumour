class_name IntroVideoPlayer
extends CanvasLayer

# Optional external Ogg Theora (.ogv) intro video hook.
# Immediately falls through via video_unavailable() if res://assets/video/intro.ogv is absent.

signal video_completed()

const VIDEO_PATH: String = "res://assets/video/intro.ogv"

@onready var _player: VideoStreamPlayer = $VideoStreamPlayer
@onready var _skip_btn: Button = $SkipButton

var _active: bool = false


func _ready() -> void:
	visible = false
	if _skip_btn != null:
		_skip_btn.pressed.connect(_finish_video)
	if _player != null:
		_player.finished.connect(_finish_video)


func has_optional_video() -> bool:
	return ResourceLoader.exists(VIDEO_PATH)


func play_if_present() -> bool:
	if not has_optional_video():
		return false
	var stream: VideoStream = load(VIDEO_PATH) as VideoStream
	if stream == null:
		return false
	_active = true
	visible = true
	if _skip_btn != null:
		_skip_btn.visible = true
	var gm_v: Node = get_parent().get_node_or_null("GameManager") if get_parent() != null else null
	if gm_v != null and gm_v.has_method("sync_mouse_mode"):
		gm_v.call("sync_mouse_mode")
	_player.stream = stream
	_player.play()
	return true


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event
		if kev.pressed and not kev.echo and (kev.keycode == KEY_TAB or kev.keycode == KEY_SPACE or kev.keycode == KEY_ESCAPE):
			get_viewport().set_input_as_handled()
			_finish_video()


func _finish_video() -> void:
	if not _active:
		return
	_active = false
	if _player != null:
		_player.stop()
	visible = false
	video_completed.emit()
