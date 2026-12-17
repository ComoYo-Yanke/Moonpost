extends "res://art.gd"

const Tide = preload("res://tide.gd")
const TITLES = ["退件","半枚邮戳","值夜表","借火","一碗面","第十三盏","背面","停航通知","留灯的人","收件人"]
const LETTERS = [
	"小满，生日快乐。\n你问灯塔有多高，我数过了，八十三级。\n等我回来，我们就从第一级开始爬。\n\n落款是妈妈。邮戳是十二年前的今天。",
	"信封上有两个半圆，拼起来是一轮月。\n小时候我一直以为，那是妈妈画的。\n\n邮局的旧章程里写着，半枚戳送往岸上，\n另半枚，送给没能回港的人。",
	"我在值夜表上找到了妈妈的名字。\n台风那晚，她替邮局的阿婆上了塔。\n\n楼下传来一声咳嗽。看守邮局的老婆婆\n把一串钥匙放在了我手心。",
	"「她借走了全村的煤油灯。风太大，\n主灯的玻璃让铁皮给砸穿了。」\n\n阿婆指着海面。那些红点曾经是厨房、\n杂货店、还有我床头的一点光。",
	"有一张纸油乎乎的，是面馆的赊账单。\n鸡蛋面，两碗。不要葱。\n\n背面写着，老板，明早要是我还没下来，\n麻烦你把一碗送去给小满。多加个蛋。",
	"「十二盏灯，送回了十二条船。\n第十三盏是留给你妈妈的。」\n\n阿婆说，那天早上，石阶只剩下八十级。\n我终于知道她为什么一直不许我上塔。",
	"漩涡把信翻了个面。我认出了自己的字。\n歪歪扭扭，满纸都是同一句话。\n\n妈妈，你再不回来，我就不等你了。\n\n那年我七岁。我真的把它寄出去了。",
	"最后一班船明早撤走，旧港就要淹了。\n我问阿婆，她有没有拆开过我的信。\n\n「没有。可她每年都会寄一封。\n你搬走以后，这些信就一直等在这里。」",
	"小满，今天你十八岁了吧。\n海上收不到回信，我就当你在忙。\n\n我最想知道的是，那碗面好不好吃？\n\n我笑出了声。老板那天忘了放盐。",
	"小满，今天起，妈妈也要搬家啦。\n听说天亮以后，这里会长出一片珊瑚。\n把最后一枚邮票用在你喜欢的地方吧。\n\n信封里掉出一枚月亮。刚好够寄一封信。"
]
const SOUNDS = [preload("res://tap.wav"),preload("res://bell.wav"),preload("res://low.wav"),preload("res://warp.wav")]
var save_path = "user://moon.cfg"
var tide = Tide.new()
var state: Vector3i
var chapter = 0
var mode = "title"
var history = []
var route = []
var elapsed = 0.0
var hint = ""
var best = [0,0,0,0,0,0,0,0,0,0]
var endings = 0
var muted = false
var buttons = []
var focus_id = 0
var music = AudioStreamPlayer.new()
var sound = AudioStreamPlayer.new()
var drag = Vector2.INF
var burst = Vector2.ZERO
var flash = 0.0
var testing = false

func _ready():
	prepare()
	testing = "--verify" in OS.get_cmdline_user_args()
	var cfg = ConfigFile.new()
	if testing: save_path = "user://verify_%s.cfg" % OS.get_process_id()
	if not testing and cfg.load(save_path)==OK:
		best = cfg.get_value("game","best",best)
		endings = cfg.get_value("game","ends",0)
		muted = cfg.get_value("game","mute",false)
	add_child(music)
	add_child(sound)
	sound.max_polyphony = 6
	music.stream = preload("res://sea.wav")
	music.volume_db = -8
	music.finished.connect(music.play)
	music.play()
	AudioServer.set_bus_mute(0,muted)
	if testing: verify.call_deferred()

func save():
	var cfg = ConfigFile.new()
	cfg.set_value("game","best",best)
	cfg.set_value("game","ends",endings)
	cfg.set_value("game","mute",muted)
	if cfg.save(save_path)!=OK: push_warning("无法写入进度")

func ding(index,pitch=1.0):
	sound.stream = SOUNDS[index]
	sound.pitch_scale = pitch
	sound.play()

func unlocked():
	var i = best.find(0)
	return 9 if i<0 else i

func screen(next):
	mode = next
	focus_id = 0
	buttons.clear()
	drag = Vector2.INF
	queue_redraw()

func begin(i):
	chapter = i
	tide.setup(i)
	state = tide.initial
	history.clear()
	route.clear()
	hint = ""
	flash = 0
	screen("play")

func sail(d):
	if not route.is_empty(): return
	hint = ""
	var dest = tide.slide(state,d,route)
	if dest==state:
		route.clear()
		ding(2)
		return
	history.append(state)
	elapsed = 0
	ding(0)

func advance(dt):
	elapsed += dt
	while route.size() and elapsed>=.082:
		elapsed -= .082
		var old = state
		state = route.pop_front()
		if old.y!=state.y or old.z!=state.z:
			burst = pos(state.x)
			flash = .48
			ding(1,1.0+count_pages()*.12)
		elif teleport(old,state): ding(3)
		if route.is_empty():
			if tide.won(state):
				if not best[chapter] or best[chapter]>history.size():
					best[chapter] = history.size()
				save()
				ding(1,.75)
				screen("letter")
			elif state.x==tide.dock:
				hint = "还差 %d 张信页，再往海上找找。" % (3-count_pages())
			elif old.z!=state.z:
				hint = "浮灯已熄灭，再经过这里会滑过去。"

func count_pages():
	return (state.y&1)+((state.y>>1)&1)+(state.y>>2)

func teleport(a,b):
	return tide.cells[a.x]=="O" and tide.cells[b.x]=="O" and a.x!=b.x

func _process(dt):
	clock += dt
	if mode=="play":
		flash = max(0,flash-dt)
		advance(dt)
	queue_redraw()

func action(id):
	ding(0)
	match id:
		"start":
			if best[9]: screen("choice")
			elif not best[0]: screen("intro")
			else: begin(unlocked())
		"intro": begin(0)
		"select","title","play","pause","choice": screen(id)
		"quit": get_tree().quit()
		"mute":
			muted = not muted
			AudioServer.set_bus_mute(0,muted)
			save()
		"undo":
			if history.size():
				route.clear()
				state = history.pop_back()
				flash = 0
				hint = ""
		"restart": begin(chapter)
		"hint":
			if not route.is_empty(): return
			var steps = tide.solve(state)
			if steps.is_empty(): hint = "这条航线已走不通，请撤回或重来。"
			else: hint = "向%s航行，最快还需 %d 步。" % [["右","左","下","上"][Tide.DIR.find(steps[0])],steps.size()]
		"next":
			if chapter==9: screen("choice")
			else: begin(chapter+1)
		"sea","land":
			endings |= 1 if id=="sea" else 2
			save()
			screen(id)
		_: begin(int(id))

func _input(e):
	if e is InputEventMouseMotion:
		for i in buttons.size():
			if buttons[i][0].has_point(e.position): focus_id = i
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			for b in buttons:
				if b[0].has_point(e.position):
					action(b[1])
					return
			if mode=="play": drag = e.position
		elif mode=="play" and drag!=Vector2.INF:
			var delta = e.position-drag
			if delta.length()<18: delta = e.position-pos(state.x)
			if delta.length()>18: sail((1 if delta.x>0 else -1) if abs(delta.x)>abs(delta.y) else (7 if delta.y>0 else -7))
			drag = Vector2.INF
	if not (e is InputEventKey and e.pressed and not e.echo): return
	var k = e.keycode
	if k==KEY_M: action("mute")
	elif k==KEY_ESCAPE:
		if mode=="play": action("pause")
		elif mode=="pause": action("play")
		elif mode!="title": action("title")
	elif mode=="play":
		match k:
			KEY_UP,KEY_W: sail(-7)
			KEY_DOWN,KEY_S: sail(7)
			KEY_LEFT,KEY_A: sail(-1)
			KEY_RIGHT,KEY_D: sail(1)
			KEY_Z: action("undo")
			KEY_R: action("restart")
			KEY_H: action("hint")
	elif buttons.size():
		match k:
			KEY_SPACE,KEY_ENTER,KEY_KP_ENTER: action(buttons[focus_id][1])
			KEY_UP,KEY_W,KEY_LEFT,KEY_A: focus_id = posmod(focus_id-1,buttons.size())
			KEY_DOWN,KEY_S,KEY_RIGHT,KEY_D,KEY_TAB: focus_id = (focus_id+1)%buttons.size()

func pos(i):
	return Vector2(104+i%7*80,120+floori(i/7.0)*80)

func button(x,y,w,s,id):
	var active = focus_id==buttons.size() and mode!="play"
	buttons.append([Rect2(x,y,w,46),id])
	var hot = active or (mode=="play" and buttons.back()[0].has_point(get_local_mouse_position()))
	box(x,y,w,46,GOLD if hot else Color("112b44ec"),8,Color(GOLD,.52) if hot else Color(PALE,.42))
	label(x+w/2,y+30,s,18,INK if hot else WHITE,true,true)

func board():
	box(44,60,600,600,Color("081b30ef"),20,Color(GOLD,.47))
	for i in 49:
		var p = pos(i)
		var x = p.x
		var y = p.y
		box(x-39,y-39,78,78,Color("19415b") if i%2 else Color("163b55"),6)
		var wave = sin(clock*2+i)*2
		for k in 2:
			var xx = x-29+fposmod(i*13+k*37,50)+wave
			line(xx,y-24+48*k,xx+10,y-24+48*k,Color(MINT,.15))
		match tide.cells[i]:
			"#":
				draw_arc(p,32,.34,2.81,20,Color(PALE,.45),2,true)
				draw_set_transform(p)
				poly([-34,12,-19,-18,4,-30,22,-18,34,13,20,23,-16,23],Color("091e37"))
				poly([-34,12,-19,-18,4,-30,-8,1],Color("507187"))
				poly([-8,1,4,-30,22,-18,30,8,10,-4],Color("2b536c"))
				poly([-19,-18,4,-30,22,-18,5,-20,-4,-16],PALE)
				draw_set_transform(Vector2.ZERO)
			"*":
				if not (state.y & tide.bits[i]):
					glow(p,39,GOLD)
					draw_set_transform(p+Vector2(0,wave),-.13)
					box(-19,-13,38,26,GOLD,3)
					poly([-18,-12,18,-12,0,3],WHITE)
					draw_circle(Vector2(0,2),4,CORAL)
					draw_set_transform(Vector2.ZERO)
					spark(p+Vector2(18,-14),6+wave,WHITE)
			"E":
				draw_arc(p,31,0,TAU,48,MINT,2,true)
				draw_arc(p,27,0,TAU,48,MINT,1,true)
				label(x,y+9,"邮",26,MINT,true,true)
				if state.y==7: glow(p,42,MINT)
			"L":
				if not (state.z & tide.bits[i]):
					glow(p,37,CORAL)
					box(x-13,y-16+wave,26,32,CORAL,9)
					box(x-8,y-20+wave,16,4,GOLD)
					box(x-8,y+16+wave,16,4,GOLD)
					spark(p+Vector2(0,wave),11,WHITE)
				else: draw_arc(p,14,0,TAU,20,Color(CORAL,.4),2)
			"O":
				for j in 3:
					var a = clock*2+j*TAU/3
					draw_arc(p,25,a,a+1.7,18,Color("baabff"),4,true)
					draw_arc(p,15,a+.8,a+2.6,18,Color("dacaff"),3,true)
	var here = pos(state.x)
	var scale_boat = 1.0
	if route.size():
		var t = elapsed/.082
		if teleport(state,route[0]):
			scale_boat = abs(1-2*t)
			if t>.5: here = pos(route[0].x)
		else: here = here.lerp(pos(route[0].x),t)
	else:
		for d in Tide.DIR:
			if tide.slide(state,d)!=state:
				var v = Vector2(sign(d),0) if abs(d)==1 else Vector2(0,sign(d))
				draw_set_transform(here+v*(34+2*sin(clock*4)),v.angle())
				poly([-3,-6,4,0,-3,6],MINT)
				draw_set_transform(Vector2.ZERO)
	draw_arc(here,24,.57,2.57,20,MINT,2,true)
	boat(here+Vector2(0,2*sin(clock*3)),scale_boat)
	if flash>0:
		for i in 9: spark(burst+Vector2.from_angle(i*TAU/9)*(1-flash)*54,flash*14,GOLD)
	label(52,43,"月 沉 邮 局     /     第 %02d 海域  ·  %s" % [chapter+1,TITLES[chapter]],22,WHITE,true)
	label(545,43,"%02d   /   10" % (chapter+1),19,GOLD)
	label(53,697,"WASD 或方向键航行      鼠标点击方向或拖动      M 声音",17,PALE)
	box(700,416,536,244,Color("081b30ef"),16,Color(PALE,.34))
	label(732,465,"信页   %d / 3" % count_pages(),24,GOLD,true)
	label(934,464,"步数   %02d     /     最优   %02d" % [history.size(),Tide.PAR[chapter]],19,WHITE)
	var help = "纸船滑到礁石或边界才停。"
	if chapter>=3: help = "红色浮灯只拦船一次，之后熄灭。"
	if chapter>=6: help = "紫色漩涡成对传送，航向不变。"
	if chapter>=8: help = "红灯只停一次，紫色漩涡保持航向。"
	label(732,509,help,20)
	label(732,546,hint if hint else "收齐三张信页，停在青色「邮」字上。",20,MINT)
	button(730,582,112,"Z  撤回","undo")
	button(851,582,112,"R  重来","restart")
	button(972,582,112,"H  提示","hint")
	button(1093,582,112,"Esc 暂停","pause")

func page(heading,title,body):
	box(67,62,637,600,Color("091c30f5"),18,Color(GOLD,.45))
	label(117,128,heading,18,GOLD,true)
	label(113,206,title,44,WHITE,true)
	line(117,235,653,235,Color(GOLD,.4))
	var y = 288
	for row in body.split("\n"):
		label(117,y,row,21,WHITE)
		y += 38

func _draw():
	buttons.clear()
	landscape(chapter if mode in ["play","pause","letter","sea","land","choice"] else 0)
	if mode in ["sea","land"]:
		box(0,0,1280,720,Color("ffb3733a"))
		glow(Vector2(930,330),390,GOLD)
	if mode!="play" and mode!="pause":
		boat(Vector2(931+sin(clock*.3)*23,525+sin(clock*1.8)*5),2.6)
		for j in 4:
			var w = 85+10*sin(clock*2+j)
			line(924-w+j*8,561+j*9,924+w-j*10,561+j*9,Color(GOLD,.5-j*.1),2)
	match mode:
		"title":
			box(0,0,676,720,Color("08192dc9"))
			label(101,137,"M O O N P O S T     /     潮 汐 档 案     0 1 — 1 0",17,GOLD)
			label(91,265,"月沉邮局",108,WHITE,true)
			label(102,333,"天亮前，把最后一封信送到海上。",23,WHITE)
			button(101,411,218,"最后的邮票" if best[9] else ("继续航行" if best[0] else "启 程"),"start")
			button(338,411,218,"航 海 图","select")
			button(101,471,218,"声音   "+("关" if muted else "开"),"mute")
			button(338,471,218,"退出游戏","quit")
			label(102,636,"方向键选择     Enter 确认     /     支持鼠标",17,PALE)
		"intro":
			page("序  /  旧港拆迁前夜","海上来信","我叫小满。明天，旧港就要沉入海底。\n我来邮局收拾妈妈的遗物，却发现十封\n写给我的信。寄件日期一直到今天。\n\n一阵风把信页全卷进了海里。\n阿婆撕下值夜表，给我折了一艘纸船。\n「顺着潮水走，记得在邮戳上停船。」")
			button(117,574,240,"放下纸船","intro")
		"play": board()
		"pause":
			box(0,0,1280,720,Color("061326aa"))
			page("航行暂停","潮水静止","滑到礁石或边界前，拾取途经的信页。\n红灯只拦一次，漩涡传送后继续滑行。\n集齐三张，停在邮戳上。\n\n返回标题会保留已完成的航程。")
			button(117,573,164,"继续","play")
			button(293,573,164,"声音 "+("关" if muted else "开"),"mute")
			button(469,573,164,"返回标题","title")
		"select":
			page("已读 %d / 10     ·     结局 %d / 2" % [10-best.count(0),(endings&1)+(endings>>1)],"航海图","")
			for i in 10:
				var x = 116+i%2*268
				var y = 265+floori(i/2.0)*55
				if i<=unlocked():
					var score = "" if best[i]==0 else ("  ★" if best[i]==Tide.PAR[i] else "  %d步"%best[i])
					button(x,y,256,"%02d   "%[i+1]+TITLES[i]+score,str(i))
				else: label(x+96,y+30,"未抵达",17,PALE)
			button(117,574,170,"返回","title")
			label(322,603,"★  最少步数完成",17,GOLD)
		"letter":
			page("第 %02d 封   /   %d 步   ·   %s" % [chapter+1,history.size(),"最短航线" if history.size()==Tide.PAR[chapter] else "已投递"],TITLES[chapter],LETTERS[chapter])
			button(117,574,230,"拆开信封" if chapter==9 else "驶向下一片海","next")
			button(364,574,200,"重走这段航线","restart")
		"choice":
			page("终  /  仅剩一枚邮票","写给谁呢？","窗外已经泛白了。\n阿婆在门口等我，手里拎着两只空碗。\n\n我可以把回信寄给海里的妈妈，\n也可以把这段故事寄给新港的孩子们。\n\n这一次，由我来写落款。")
			button(117,574,245,"寄往海底","sea")
			button(376,574,245,"寄往新港","land")
		"sea","land":
			var sea = mode=="sea"
			page("尾声  /  "+("一" if sea else "二")+"     ·     全剧终","加一小勺盐" if sea else "第八十一级","妈妈，面很好吃。\n就是淡了点。下次换我来做吧。\n\n纸船消失在晨雾里。很多年后，\n我的面馆开张了。门前挂着一盏红灯。\n每逢满月，我总会往锅里多下一个蛋。" if sea else "孩子们给我寄来一块块画着灯的木板。\n我们把它们钉成新港的第一级台阶。\n\n阿婆坚持给它编了八十一号。\n又过了两年，我们终于爬完八十三级。\n塔顶的灯亮起时，我看见了整片海。")
			button(117,574,215,"回到标题","title")
			button(348,574,215,"重新寄信","choice")

func verify():
	await get_tree().process_frame
	action("start")
	assert(mode=="intro")
	action("intro")
	for i in 10:
		assert(chapter==i)
		var solution = tide.solve(state)
		print("Route ",i+1," ",solution)
		assert(solution.size()==Tide.PAR[i])
		action("hint")
		sail(solution[0])
		advance(.1)
		action("undo")
		assert(state==tide.initial and history.is_empty())
		for d in solution:
			sail(d)
			advance(3.0)
		assert(mode=="letter" and best[i]==solution.size())
		action("next")
	assert(mode=="choice")
	action("sea")
	action("choice")
	action("land")
	assert(endings==3)
	var check = ConfigFile.new()
	var loaded = check.load(save_path)
	if loaded!=OK or check.get_value("game","best")!=Tide.PAR or check.get_value("game","ends")!=3:
		push_error("Progress verification failed")
		get_tree().quit(1)
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("VERIFIED 10/10 + 2 endings + saved scores")
	music.stop()
	sound.stop()
	await get_tree().create_timer(.2).timeout
	get_tree().quit()
