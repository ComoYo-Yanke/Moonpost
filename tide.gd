extends RefCounted

const MAPS = [
	["...#.#E","S...##.","..#*...","..#...*",".#.....","....#..",".....*."],
	["*...S.#","...#..#","#......","#......","..*#*..",".#.....","..E...."],
	["#..S...","....*#.","..#....","#*.....","..#...#","...#...","..E#.*."],
	["......E","*#..#..",".*..#..",".....#S",".*.#...","...#.#.",".L....."],
	["#......",".*..S.#","#..##..",".#..*#.","..*....","...#...","#E..L##"],
	[".L..##.","......#",".......","S...*.#","...#.L#","#*.#...","..*..E."],
	[".*.#..#","*...O.#","..#...#","...#..S","*......","..##..O",".....E#"],
	["*..O.E#","....#.#","#......",".....O.",".....#*","....###","*.S..##"],
	[".L...#.","#...E#O","*#.....","..*...#","....S..","...*...","#.....O"],
	["*.O..L.","...#.#*","...#E..","#S...O.","#.#..#.","...#*..","#L...#."]
]
const DIR = [1,-1,7,-7]
const PAR = [4,6,8,6,9,10,7,10,11,14]
var cells: String
var gates: Array
var bits: Dictionary
var initial: Vector3i
var dock: int

func setup(i):
	cells = "".join(MAPS[i])
	gates = []
	bits = {}
	dock = cells.find("E")
	initial = Vector3i(cells.find("S"),0,0)
	var n = 1
	for p in 49:
		match cells[p]:
			"O": gates.append(p)
			"*","L":
				bits[p] = n if cells[p]=="*" else 0
				if cells[p]=="*": n *= 2
	n = 1
	for p in bits:
		if not bits[p]:
			bits[p] = n
			n *= 2

# 状态依次记录位置、信页和已熄灭的浮灯。动画和寻路共用同一条航线。
func slide(s: Vector3i, d: int, path = null) -> Vector3i:
	var start = s
	for step in 20:
		var r = s.x+d
		if r<0 or r>=49 or abs(r%7-s.x%7)>1 or cells[r]=="#":
			return s
		s.x = r
		match cells[r]:
			"*": s.y |= bits[r]
			"L":
				if not (s.z & bits[r]):
					s.z |= bits[r]
					if path!=null: path.append(s)
					return s
			"O":
				if path!=null: path.append(s)
				s.x = gates[1-gates.find(r)]
		if path!=null: path.append(s)
	return start

func won(s):
	return s.x==dock and s.y==7

func solve(start):
	var queue = [[start,[]]]
	var seen = {start:true}
	var i = 0
	while i<queue.size():
		var item = queue[i]
		i += 1
		if won(item[0]): return item[1]
		for d in DIR:
			var s = slide(item[0],d)
			if not seen.has(s):
				seen[s] = true
				queue.append([s,item[1]+[d]])
	return []
