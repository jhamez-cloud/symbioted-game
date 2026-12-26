# Terrain rules ported from Skyroot Isles (planet Aurelia)
class_name WorldGen
const SEA := 6
const ORIGIN := Vector2(42, 9) # lon, lat (Eastreach)
const RADIUS := 6371000.0
# name, kind, peak scale, lobes [lon, lat, radius in degrees]
const CONTINENTS := [
	["Westreach", "Temperate", 1.0, [[-112,38,27],[-98,16,17],[-135,58,14],[-72,-8,15],[-62,-28,12]]],
	["Eastreach", "Tropical", 0.9, [[42,9,28],[66,26,20],[22,-6,15],[92,32,17]]],
	["Northland", "Arctic", 1.05, [[78,70,18],[30,77,11],[128,69,13],[-40,74,13]]],
	["Sahra", "Desert", 0.65, [[-8,-20,19],[12,-33,13],[-20,-36,9]]],
	["High Spine", "Mountainous", 1.5, [[151,-18,18],[175,-4,10],[140,-34,9]]],
	["South Isles", "Savannah", 0.55, [[-151,-48,17],[-172,-30,11]]],
	["Midsea Isles", "Temperate", 1.0, [[104,-43,15],[75,-25,10]]]]

static func h2(ix: float, iz: float) -> float:
	var n := sin(ix * 127.1 + iz * 311.7) * 43758.5453
	return n - floor(n)

static func noise(x: float, z: float) -> float:
	var ix: float = floor(x)
	var iz: float = floor(z)
	var u := smooth(x - ix)
	var v := smooth(z - iz)
	return lerpf(lerpf(h2(ix, iz), h2(ix + 1, iz), u), lerpf(h2(ix, iz + 1), h2(ix + 1, iz + 1), u), v)

static func fbm(x: float, z: float, oct: int) -> float:
	var s := 0.0
	var amp := 0.5
	var f := 1.0
	for i in oct:
		s += noise(x * f, z * f) * amp
		amp *= 0.5
		f *= 2.0
	return s

static func smooth(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

static func lonlat(x: float, z: float) -> Vector2:
	return ORIGIN + Vector2(rad_to_deg(x / RADIUS / cos(deg_to_rad(ORIGIN.y))), rad_to_deg(-z / RADIUS))

# Returns [continent, score]; score > 0 is land
static func geo(x: float, z: float) -> Array:
	var p := lonlat(x, z)
	var best: Array = CONTINENTS[0]
	var score := -100.0
	var coast := (fbm(p.x / 6.0, p.y / 6.0, 5) - 0.5) * 2.1
	for c in CONTINENTS:
		for l in c[3]:
			var dx: float = wrapf(p.x - l[0], -180.0, 180.0) * cos(deg_to_rad(p.y))
			var s: float = 1.0 - Vector2(dx, p.y - l[1]).length() / l[2] + coast
			if s > score:
				score = s
				best = c
	return [best, score]

static func height(x: int, z: int) -> int:
	var g := geo(x, z)
	if g[1] <= 0.0:
		return SEA - 3 # seabed
	var c: Array = g[0]
	var e := 11.0 + (fbm(x * .000055 + 43, z * .000055 - 19, 5) - .48) * 30 + (fbm(x * .0018 - 17, z * .0018 + 61, 4) - .5) * 10
	e += (fbm(x / 62.0 + 3.1, z / 62.0 - 7.7, 4) / .9375 - .42) * 34
	var rng := smooth((fbm(x / 250.0 + 7.3, z / 250.0 - 3.9, 2) / .75 - .34) / .22)
	var crest := 1.0 - absf(fbm(x / 135.0 - 11, z / 135.0 + 5, 4) / .9375 * 2 - 1)
	e = maxf(e + rng * pow(crest, 3) * 92 * c[2], 7.0)
	var river := absf(fbm(x / 310.0 - 50, z / 310.0 + 80, 3) / .875 - .5)
	if river < .11:
		e = 6 + (e - 6) * smooth((river - .013) / .097)
	if river < .013:
		return SEA - 2
	return roundi(clampf(7 + (e - 7) * clampf(g[1] / .03, 0, 1), 7, 120))

static func surface_colour(x: int, z: int, h: int) -> Color:
	var kind: String = geo(x, z)[0][1]
	if h <= 7 or kind == "Desert":
		return Color("d9c27e")
	if kind == "Arctic" or h >= 54 + noise(x / 11.0, z / 11.0) * 8:
		return Color("eef4f7")
	if h >= 40:
		return Color("7d8288")
	return Color("b5a044") if kind == "Savannah" else Color("4c9a3a")
