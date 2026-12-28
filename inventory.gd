extends RefCounted

const SLOTS := 10
const STACK := 64
var slots: Array = [] # each is null or {"item": String, "count": int}

func _init() -> void:
	slots.resize(SLOTS)

func add(item: String, n := 1) -> bool:
	for s in slots:
		if s != null and s.item == item and s.count + n <= STACK:
			s.count += n
			return true
	var free := slots.find(null)
	if free < 0:
		return false
	slots[free] = {"item": item, "count": n}
	return true

func count(item: String) -> int:
	var total := 0
	for s in slots:
		if s != null and s.item == item:
			total += s.count
	return total

func remove(item: String, n := 1) -> bool:
	if count(item) < n:
		return false
	for i in SLOTS:
		var s = slots[i]
		if n > 0 and s != null and s.item == item:
			var taken: int = mini(n, s.count)
			s.count -= taken
			n -= taken
			if s.count == 0:
				slots[i] = null
	return true
