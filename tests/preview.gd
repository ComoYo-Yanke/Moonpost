extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for name in ["title","play","letter","select"]:
		if name=="play": game.begin(9)
		if name=="letter": game.history.resize(14)
		game.screen(name)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/"+name+".png")
	game.queue_free()
	await create_timer(.2).timeout
	quit()
