class_name  Global

#enum u.enum {BUILDER, MUTANT, PATHFINDER, TANK}
enum b_enum {HALL, BARRACKS, UPGRADE_CENTER, TOWER}
static var unit_died_signal = Signal()
static var fog: Node2D = null

static var building_types = {
	b_enum.HALL: {
		"prefab": load("res://Prefabs/Buildings/Main_Hall.tscn"),
		"cost": 0,
		"name": "Hall",
		"number_built": 0,
		"number_max": 1
	},
	
	b_enum.BARRACKS: {
		"prefab": load("res://Prefabs/Buildings/Barracks.tscn"),
		"cost": 200,
		"name": "Koszary",
		"number_built": 0,
		"number_max": 3
	},
	b_enum.UPGRADE_CENTER: {
		"prefab": load("res://Prefabs/Buildings/Upgrade_Building.tscn"),
		"cost": 200,
		"name": "Koszary",
		"number_built": 0,
		"number_max": 3
	},
	b_enum.TOWER: {
		"prefab": load("res://Prefabs/Buildings/Tower/Tower.tscn"),
		"cost": 200,
		"name": "Wieża",
		"number_built": 0,
		"number_max": 3
	}
#	}
	
#static var unit_types = {
#	u.enum.BUILDER: {
#		"prefab": preload("res://Prefabs/Units/Builder/Builder.tscn"),
#		"cost": 200,
#		"name": "Builder",
#		"number_recruited": 0,
#		"number_max": 2
		
#	}
}
