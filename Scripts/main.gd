extends Control


func _on_viewer_pressed() -> void:
	get_tree().change_scene_to_file("res://addons/SimpleAchievement/ui/AchievementViewer.tscn")


func _on_reset_pressed() -> void:
	AchievementManager.reset()


func _on_unlock_pressed() -> void:
	AchievementManager.unlock("achievement")


func _on_progress_pressed() -> void:
	AchievementManager.progressachievement("template_progress_Achievement", 1)
