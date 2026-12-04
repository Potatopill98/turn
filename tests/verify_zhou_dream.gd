extends Node

var town
var failures := 0
var transcript := ""

func _ready() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func settle() -> void:
	for frame in 180:
		await get_tree().process_frame
		if not town._transition_busy and frame > 3:
			return

func read_lines() -> void:
	for step in 64:
		if not town.is_in_dialogue():
			return
		var line: Dictionary = town._dlg_queue[town._dlg_idx]
		if not transcript.ends_with(str(line.t)):
			transcript += str(line.t)
		if town.dream_stage == 3 and OS.has_environment("TURN_ZHOU_SHOT"):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("TURN_ZHOU_SHOT"))
		town._advance_dialogue()

func run() -> void:
	for option in 2:
		transcript = ""
		town = preload("res://town/hometown_life.tscn").instantiate()
		add_child(town)
		town.skip_opening_for_test()
		await settle()
		await read_lines()
		town.state.day = 3
		town.state.zhou_choice_done = true
		town._do_sleep_to_next_day()
		await settle()
		check(town.area == 9, "睡眠进入老周的梦")
		await read_lines()
		check(town.interact_current_or_id("dream_zhou_screw"), "可查看秋千")
		await read_lines()
		check(town.choose_option_for_test(option), "事故前的回应可选")
		await read_lines()
		check(town.dream_stage == 1, "链扣脱落")
		check(town.interact_current_or_id("dream_zhou_shoe"), "可走近红鞋")
		await read_lines()
		check(town.choose_option_for_test(option), "可递毛巾或陪伴")
		await read_lines()
		check(town.dream_stage == 3, "回到修好的秋千")
		await settle()
		check(town.area == 3 and town.state.zhou_dream_done and town.state.day == 4, "醒来并完成梦境")
		for phrase in ["爷爷，你看我荡得高不高", "我孙女荡得高", "链扣滑脱", "再也没能回家", "灯太暗了", "是我杀了孙女", "明天还有别家孩子来"]:
			check(transcript.contains(phrase), phrase)
		town.queue_free()
		await get_tree().process_frame
	await get_tree().create_timer(0.4).timeout
	print("ZHOU DREAM failures=", failures)
	get_tree().quit(1 if failures else 0)
