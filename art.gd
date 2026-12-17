extends Node2D

const INK = Color("0b1c32")
const WHITE = Color("fff3d9")
const GOLD = Color("ffcd85")
const CORAL = Color("ff8364")
const MINT = Color("77e8d5")
const PALE = Color("a1c4ce")

var clock = 0.0
var sky = GradientTexture2D.new()
var face = SystemFont.new()
var bold = SystemFont.new()

func prepare():
	face.font_names = ["Microsoft YaHei UI","Microsoft YaHei","PingFang SC","Noto Sans CJK SC"]
	bold.font_names = face.font_names
	bold.font_weight = 700
	var g = Gradient.new()
	g.offsets = PackedFloat32Array([0,.27,.48,.54,.541,.72,1])
	g.colors = PackedColorArray([Color("081831"),Color("22466a"),Color("ab727c"),Color("faab7a"),Color("336582"),Color("16405a"),Color("07192d")])
	sky.gradient = g
	sky.fill_to = Vector2.DOWN
	sky.height = 720

func label(x,y,s,size=20,c=WHITE,heavy=false,center=false):
	var f = bold if heavy else face
	var w = f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x if center else 0.0
	draw_string(f,Vector2(x-w/2,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func box(x,y,w,h,c,r=0,border=Color.TRANSPARENT):
	if not r:
		draw_rect(Rect2(x,y,w,h),c)
		return
	var style = StyleBoxFlat.new()
	style.bg_color = c
	style.set_corner_radius_all(r)
	style.set_border_width_all(1)
	style.border_color = border
	draw_style_box(style,Rect2(x,y,w,h))

func poly(a,c):
	var points = PackedVector2Array()
	for i in range(0,a.size(),2): points.append(Vector2(a[i],a[i+1]))
	draw_colored_polygon(points,c)

func line(x,y,u,v,c,w=1.0):
	draw_line(Vector2(x,y),Vector2(u,v),c,w,true)

func glow(p,r,c):
	for i in range(1,10):
		draw_circle(p,r*i/9.0,Color(c,.032))

func spark(p,r,c):
	draw_set_transform(p)
	poly([0,-r,r*.22,-r*.22,r*.75,0,r*.22,r*.22,0,r,-r*.22,r*.22,-r*.75,0,-r*.22,-r*.22],c)
	draw_set_transform(Vector2.ZERO)

func boat(p,scale_factor):
	draw_set_transform(p,0,Vector2.ONE*scale_factor)
	poly([-28,-13,-7,-5,0,-23,10,-5,29,-14,15,10,-16,10],WHITE)
	poly([-28,-13,6,0,-16,10],Color("ffad75"))
	poly([0,-23,0,-3,10,-5],Color("f7cdab"))
	poly([-16,10,29,-14,15,10],CORAL)
	poly([0,-23,12,-20,0,-16],CORAL)
	draw_set_transform(Vector2.ZERO)

func landscape(chapter):
	draw_texture_rect(sky,Rect2(0,0,1280,720),false)
	var rng = RandomNumberGenerator.new()
	rng.seed = 340
	for i in 160:
		var p = Vector2(rng.randf()*1280,rng.randf()*312)
		var a = .55+.4*sin(clock*1.4+i)
		if i%14: draw_circle(p,rng.randf_range(.55,1.6),Color(WHITE,a))
		else: spark(p,5,Color(WHITE,a))
	var moon = Vector2(934,152+chapter*9)
	glow(moon,218,GOLD)
	draw_circle(moon,86,Color("ffe0a2"),true,-1,true)
	draw_circle(moon,81,Color("ffebb9"),true,-1,true)
	for i in 18:
		var x = fposmod(740+i*227+clock*(2+i%4),1500)-110
		var y = 188+(i*49)%157
		poly([x-104,y,x+36,y-3,x+50,y-7,x+108,y-6,x+170,y],Color("ffd3ad44"))
	for layer in 3:
		var points = [0,390]
		for x in range(0,1291,10):
			var y = 320+layer*24+sin(x*.013+layer*4)*24+sin(x*.031+layer)*9+rng.randf()*7
			points.append_array([x,min(y,388)])
		points.append_array([1290,390])
		poly(points,[Color("755974"),Color("484568"),Color("273856")][layer])
	for i in 10:
		var x = 751+i*22+sin(clock*.45+i)*13
		var y = 251+sin(i*.49)*23-i*5
		var h = 3+sin(clock*3+i)*2
		line(x-6,y-h,x,y,INK,1.6)
		line(x,y,x+6,y-h,INK,1.6)
	for i in 450:
		var y = rng.randf_range(391,720)
		var x = rng.randf()*1280+8*sin(i+clock)
		var w = rng.randf_range(4,40)*(y/480)
		var a = rng.randf_range(.04,.24)
		if abs(x-928)<rng.randf_range(18,128):
			line(x,y,x+w,y,Color(GOLD,a*2),2)
		else: line(x,y,x+w,y,Color(PALE,a),1.3)
	# Keeper's cottage and revolving light
	draw_set_transform(Vector2(1113,363))
	var h = sin(clock*.63)*50
	poly([0,-153,-620,-178+h,-620,-99+h],Color("ffeaa41d"))
	poly([-126,27,-95,10,-64,5,-42,-14,10,-26,66,-10,96,5,180,12,190,32],INK)
	poly([-26,0,-12,-138,12,-138,26,0],Color("f6b390"))
	poly([0,-138,12,-138,26,0,3,0],Color("694058"))
	for y in [-115,-68]:
		poly([-16,y,16,y+7,19,y+24,-19,y+17],Color("ae4651"))
	box(-23,-143,46,6,INK)
	box(-14,-165,28,22,GOLD)
	for x in [-15,-7,6,13]: box(x,-165,2,22,INK)
	poly([-22,-165,0,-183,22,-165],INK)
	line(0,-190,0,-180,INK,2)
	glow(Vector2(0,-154),66,GOLD)
	draw_circle(Vector2(0,-154),8,WHITE)
	box(-72,-33,57,32,INK)
	poly([-82,-33,-56,-54,-28,-54,-8,-33],Color("9d4250"))
	for i in 3: box(-64+i*16,-26,8,12,GOLD)
	for x in [41,62,80,110,124,143]:
		var y = -rng.randf_range(32,82)
		for i in 3: poly([x-11-i*2,y+34+i*13,x,y+i*13,x+11+i*2,y+34+i*13],INK)
		box(x-2,y+20,4,66,INK)
	draw_set_transform(Vector2.ZERO)
	for i in 13:
		var x = fposmod(i*431+clock*5,1300)
		var y = 414+(i*97)%283+3*sin(clock+i)
		glow(Vector2(x,y),28,CORAL)
		box(x-4,y-7,8,11,GOLD,2)
		line(x-8,y+5,x+8,y+5,CORAL,2)
		line(x-5,y+10,x+4,y+10,Color(GOLD,.55),2)
