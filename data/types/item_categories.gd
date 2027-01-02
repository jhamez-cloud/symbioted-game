class_name ItemCategories
extends RefCounted

enum Category { PHYSICAL = 0, MAGIC = 1, DEFENSE = 2, MOVEMENT = 3, JUNGLE = 4 }


static func all() -> Array[int]:
	return [Category.PHYSICAL, Category.MAGIC, Category.DEFENSE, Category.MOVEMENT, Category.JUNGLE]


static func display_name(category: int) -> String:
	match category:
		Category.PHYSICAL:
			return "Physical"
		Category.MAGIC:
			return "Magic"
		Category.DEFENSE:
			return "Defense"
		Category.MOVEMENT:
			return "Movement"
		Category.JUNGLE:
			return "Jungle / Roam"
	return "Physical"


static func accent_color(category: int) -> Color:
	match category:
		Category.PHYSICAL:
			return Color(1.0, 0.58, 0.32)
		Category.MAGIC:
			return Color(0.66, 0.45, 1.0)
		Category.DEFENSE:
			return Color(0.35, 0.76, 0.58)
		Category.MOVEMENT:
			return Color(0.38, 0.78, 1.0)
		Category.JUNGLE:
			return Color(0.9, 0.72, 0.3)
	return Color.WHITE
