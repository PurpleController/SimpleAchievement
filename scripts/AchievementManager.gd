extends Node

const SAVE_PATH := "user://achievements.save"
const ACHIEVEMENTS_PATH := "res://addons/SimpleAchievement/achievements.json"

var achievements: Dictionary = {}
var unlocked: Dictionary = {}
var progress: Dictionary = {}

var _modified := false
var _save_timer := Timer.new()

var _queue: Array[String] = []
var _showing := false
var _popup: CanvasLayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_achievements()
	_load_data()
	_create_popup()
	_setup_save_timer()
	
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_data()

func _setup_save_timer() -> void:
	_save_timer.one_shot = false
	_save_timer.wait_time = 15
	_save_timer.timeout.connect(_save_data)
	add_child(_save_timer)
	_save_timer.start()

func register(
	id: String,
	name: String,
	description: String,
	icon := "",
	required: int = 1
) -> void:
	achievements[id] = {
		"id": id,
		"name": name,
		"description": description,
		"icon": icon,
		"required": required
	}


func unlock(id: String) -> void:
	if unlocked.has(id):
		return
	
	if not achievements.has(id):
		push_warning("Achievement '%s' not registered" % id)
		return
	
	unlocked[id] = true
	_modified = true
	
	_queue.append(id)

	if not _showing:
		_show_next()


func unlockachievement(id: String) -> void:
	unlock(id)

func progressachievement(
	id: String,
	add_amount: int
) -> void:
	if unlocked.has(id):
		return

	if not achievements.has(id):
		push_warning("Achievement '%s' not registered" % id)
		return

	var required: int = int(
		achievements[id].get(
			"required",
			1
		)
	)

	var current: int = int(
		progress.get(
			id,
			0
		)
	)

	current += add_amount
	progress[id] = current
	
	_modified = true
	
	if current >= required:
		unlock(id)

func getachievementprogress(
	id: String
) -> int:

	return int(
		progress.get(
			id,
			0
		)
	)

func is_unlocked(
	id: String
) -> bool:
	return unlocked.has(id)


func getall() -> Dictionary:
	var result: Dictionary = {}
	
	for id in achievements:
		result[id] = achievements[id].duplicate()
		
		result[id]["goal"] = int(
			achievements[id].get(
				"required",
				1
			)
		)
	
	return result


func getsavedata() -> Dictionary:
	var result: Dictionary = {}
	
	for id in achievements:
		result[id] = {
			"unlocked": unlocked.has(id),
			"progress": int(
				progress.get(
					id,
					0
				)
			)
		}

	return result


func reset():
	unlocked.clear()
	progress.clear()

	_save_data()

func _show_next() -> void:
	if _queue.is_empty():
		_showing = false
		return

	_showing = true

	var id: String = _queue.pop_front()

	if not is_instance_valid(_popup):
		_create_popup()

	_popup.show_achievement(
		achievements[id],
		Callable(
			self,
			"_popup_finished"
		)
	)


func _popup_finished() -> void:
	_show_next()

func _create_popup() -> void:
	if is_instance_valid(_popup):
		return

	var popup_scene = preload(
		"res://addons/SimpleAchievement/ui/AchievementPopup.tscn"
	)

	_popup = popup_scene.instantiate()

	get_tree().root.call_deferred(
		"add_child",
		_popup
	)

	_popup.process_mode = Node.PROCESS_MODE_ALWAYS
	_popup.visible = false


func _load_achievements() -> void:
	if not FileAccess.file_exists(
		ACHIEVEMENTS_PATH
	):
		return

	var file = FileAccess.open(
		ACHIEVEMENTS_PATH,
		FileAccess.READ
	)

	if file == null:
		return

	var text: String = file.get_as_text()

	file.close()

	var json := JSON.new()

	if json.parse(text) != OK:
		return

	var data = json.data

	if data is Array:

		for achievement in data:

			register(

				str(
					achievement.get(
						"id",
						""
					)
				),

				str(
					achievement.get(
						"name",
						"Achievement"
					)
				),

				str(
					achievement.get(
						"description",
						""
					)
				),

				str(
					achievement.get(
						"icon",
						""
					)
				),

				int(
					achievement.get(
						"goal",
						1
					)
				)

			)


func _save_data() -> void:
	if not _modified:
		return
	
	var file = FileAccess.open(
		SAVE_PATH,
		FileAccess.WRITE
	)
	
	if file == null:
		printerr("Failed to save achievements: %s" % error_string(FileAccess.get_open_error()))
		return

	file.store_var(
		{
			"unlocked": unlocked,
			"progress": progress
		}
	)
	
	file.close()
	_modified = false

func _load_data() -> void:
	if not FileAccess.file_exists(
		SAVE_PATH
	):
		return

	var file = FileAccess.open(
		SAVE_PATH,
		FileAccess.READ
	)

	if file == null:
		printerr("Failed to load achievements: %s" % error_string(FileAccess.get_open_error()))
		return

	var data = file.get_var()

	if data is Dictionary:
		unlocked = data.get(
			"unlocked",
			{}
		)

		progress = data.get(
			"progress",
			{}
		)

	file.close()
