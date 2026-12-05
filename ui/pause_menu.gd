class_name PauseMenu
extends MenuBase
## In-game pause menu (port of clubpharmacy startmenu.js while canResume()): PAUSED · Resume · Restart · Controls ·
## Options · Exit to Main Menu (with a confirm view). Runs while the tree is paused (PROCESS_MODE_ALWAYS).
## Main: pause key -> pause_menu.open(); listen to resumed / restart / quit_to_title. Esc on the main view resumes.

signal resumed
signal restart
signal quit_to_title

var pause_tree := true  ## open()/close() also set get_tree().paused


func _init() -> void:
	super._init()
	name = "PauseMenu"
	visible = false


func open(v := "main") -> void:
	settings = UiSettings.load_settings()
	visible = true
	if pause_tree and is_inside_tree():
		get_tree().paused = true
	go(v)


## Close without emitting (used by main after restart/quit); resume() emits `resumed`.
func close() -> void:
	visible = false
	if pause_tree and is_inside_tree():
		get_tree().paused = false


func resume() -> void:
	if not visible:
		return
	close()
	resumed.emit()


func toggle() -> void:
	if visible:
		resume()
	else:
		open()


func _build(v: String) -> void:
	match v:
		"main":
			_heading("PAUSED", true)
			_btn("Resume", resume, "primary")
			_btn("Restart", func():
				close()
				restart.emit())
			_btn("Controls", go.bind("controls"))
			_btn("Options", go.bind("options"))
			_btn("Exit to Main Menu", go.bind("confirm-quit"))
		"controls":
			_build_controls()
		"options":
			_build_options()
			_tag("Difficulty changes apply from the next level start.")
		"confirm-quit":
			_heading("Exit to the main menu?")
			_tag("Progress in this run is lost.")
			_btn("Exit to Main Menu", func():
				close()
				quit_to_title.emit(), "primary")
			_btn("Cancel", go.bind("main"))


func _on_cancel() -> void:
	if view != "main":
		go("main")
	else:
		resume()


func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_P and view == "main":
		get_viewport().set_input_as_handled()
		resume()
		return
	super._unhandled_input(e)
