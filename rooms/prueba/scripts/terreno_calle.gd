@tool
# Profundidad en la calle: Mike se achica cuando sube hacia las puertas y crece
# cuando baja a la vereda.
#
# Reemplaza al degradé blanco y negro que usan las otras salas. La calle mide 4000 px
# de ancho y Escoria lee esa imagen en cada paso, así que acá se calcula por altura.
#
#   y_lejos -> Mike mide scale_min (en las puertas)
#   y_cerca -> Mike mide scale_max (en la vereda)
extends ESCTerrain


@export_group("Profundidad")
@export var y_lejos: float = 490.0
@export var y_cerca: float = 860.0

# Escoria frena a Mike a medida que se achica, y cruzar la calle tardaba casi el
# doble. 0 = frena como en las otras salas, 1 = casi no frena.
@export_range(0.0, 1.0) var compensar_velocidad: float = 1.0


func get_terrain(pos: Vector2) -> float:
	var cercania := clampf(inverse_lerp(y_lejos, y_cerca, pos.y), 0.0, 1.0)
	if not Engine.is_editor_hint():
		player_speed_multiplier = pow(get_scale_range(cercania).x, -compensar_velocidad)
	return cercania
