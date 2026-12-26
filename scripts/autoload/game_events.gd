extends Node

# Global event bus for decoupled UI, camera, audio, and scoring notifications.

signal run_reset_started()
signal run_started()
signal pause_toggled(is_paused: bool)
signal guide_toggled(opened: bool, tab_id: String)
signal fullscreen_toggled(is_fullscreen: bool)
