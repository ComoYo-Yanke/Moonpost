extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://restart_test.cfg"
	root.add_child(game)
	if "write" in OS.get_cmdline_user_args():
		game.begin(0)
		for d in game.tide.solve(game.state):
			game.sail(d)
			game.advance(2)
		print("Saved ",game.best)
	else:
		game.action("start")
		assert(game.chapter==1 and game.mode=="play")
		print("RESUMED LEVEL ",game.chapter+1)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.queue_free()
	await create_timer(.2).timeout
	quit()
