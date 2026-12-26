extends CanvasLayer

# QA Diagnostic Panel (F3) & transient action toast.

@export var player_pigeon: PlayerPigeon = null
@export var camera_rig: HeroCameraRig = null
@export var city_director: CityPopulationDirector = null
@export var game_manager: Node = null

@onready var _debug_card: PanelContainer = $DebugCard
@onready var _state_label: Label = $DebugCard/VBox/StateLabel
@onready var _metrics_label: Label = $DebugCard/VBox/MetricsLabel
@onready var _toast_label: Label = $ToastLabel

var _last_state: int = -1
var _qa_poll_timer: float = 0.0
var _toast_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var parent: Node = get_parent()
	if parent != null:
		if player_pigeon == null:
			player_pigeon = parent.get_node_or_null("PlayerPigeon") as PlayerPigeon
		if camera_rig == null:
			camera_rig = parent.get_node_or_null("HeroCameraRig") as HeroCameraRig
		if city_director == null:
			city_director = parent.get_node_or_null("CityPopulationDirector") as CityPopulationDirector
		if game_manager == null:
			game_manager = parent.get_node_or_null("GameManager")

	_debug_card.visible = false
	_toast_label.visible = false
	if player_pigeon != null:
		player_pigeon.state_changed.connect(_on_state_changed)
		player_pigeon.action_drop_triggered.connect(_on_action_drop)
		player_pigeon.swoop_tease_triggered.connect(_on_swoop_tease)
		_on_state_changed(player_pigeon.current_state)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_ev: InputEventKey = event
		if key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_F3:
			_debug_card.visible = not _debug_card.visible
			_qa_poll_timer = 0.0


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.visible = false

	if not _debug_card.visible:
		return

	_qa_poll_timer -= delta
	if _qa_poll_timer > 0.0:
		return
	_qa_poll_timer = 0.12

	var fps: int = Engine.get_frames_per_second()
	var gs_name: String = "PLAYING"
	if game_manager != null and game_manager.has_method("get_state_name"):
		gs_name = String(game_manager.call("get_state_name"))

	var active_c: int = 28
	var inf_c: int = 0
	var panic_p: int = 0
	if city_director != null:
		active_c = city_director.get_total_citizen_count()
		inf_c = city_director.infected_count
		panic_p = city_director.get_panic_percent()

	var pouch_str: String = "0/3"
	var alt: float = 0.0
	var spd: float = 0.0
	if player_pigeon != null:
		pouch_str = "%d/%d" % [player_pigeon.letters_held, player_pigeon.max_letters]
		alt = player_pigeon.current_altitude
		spd = player_pigeon.horizontal_speed

	var cam_mode: String = camera_rig.get_camera_mode_name() if camera_rig != null else "N/A"
	var bubbles_n: int = ComicBubble3D.get_active_count()
	var stuck_n: int = BusyCitizen.stuck_recoveries_total

	_metrics_label.text = (
		"FPS: %d  |  GameState: %s\n"
		+ "Citizens: %d  |  Infected: %d (%d%%)\n"
		+ "Pouch: %s  |  Bubbles: %d\n"
		+ "Stuck Recoveries: %d  |  Cam: %s\n"
		+ "Alt: %.1fm  |  Spd: %.1f m/s"
	) % [fps, gs_name, active_c, inf_c, panic_p, pouch_str, bubbles_n, stuck_n, cam_mode, alt, spd]


func _on_state_changed(new_state: int) -> void:
	if new_state == _last_state:
		return
	_last_state = new_state
	match new_state:
		PlayerPigeon.State.GROUND_WALK:
			_state_label.text = "QA TELEMETRY • GROUND WALK"
		PlayerPigeon.State.FLYING:
			_state_label.text = "QA TELEMETRY • FLYING"
		PlayerPigeon.State.PERCHED_HOVER:
			_state_label.text = "QA TELEMETRY • HOVER"


func _on_action_drop(_origin: Vector3, _reticle_pos: Vector3, _has_ground: bool) -> void:
	if player_pigeon != null and player_pigeon.letters_held > 0:
		_show_toast("RUMOUR DELIVERED!")


func _on_swoop_tease() -> void:
	_show_toast("SWOOP TEASE!")


func _show_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_label.visible = true
	_toast_timer = 1.0
