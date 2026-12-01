# Flecha que aparece sobre una salida (puerta, borde de la sala) cuando se le pasa
# el mouse por encima. Funciona sola con todas las salidas (ESCExit) de todas las
# salas: no hay que agregar nada en cada una.
#
# La dirección se calcula sola: salidas pegadas a un costado de la sala -> flecha
# hacia ese costado; el resto (las puertas de la calle) -> flecha hacia arriba.
# Para forzarla, escribir "izquierda", "derecha", "arriba" o "abajo" en el campo
# "Exit Direction" de la salida.
extends Node2D


const DIRECCIONES := {
	"derecha": Vector2.RIGHT, "right": Vector2.RIGHT,
	"izquierda": Vector2.LEFT, "left": Vector2.LEFT,
	"arriba": Vector2.UP, "up": Vector2.UP,
	"abajo": Vector2.DOWN, "down": Vector2.DOWN,
}

# Dibujo propio para la flecha, apuntando a la DERECHA. Vacío = la flecha blanca.
@export var textura: Texture2D

# Largo de la flecha en pantalla
@export var largo: float = 104.0

@export var color: Color = Color.WHITE
@export var color_borde: Color = Color.BLACK
@export var ancho_borde: float = 5.0

# Vaivén: cuánto se mueve y cuántas veces por segundo
@export var vaiven: float = 12.0
@export var velocidad: float = 1.1

# Hasta qué distancia del borde de la sala una salida cuenta como "de costado"
@export var margen_costado: float = 350.0

# Aire mínimo entre la flecha y el borde de la pantalla
@export var margen_pantalla: float = 76.0

var _salida: ESCItem
var _direccion := Vector2.RIGHT
var _centro := Vector2.ZERO
var _tiempo := 0.0


func _ready() -> void:
	# Sigue corriendo con el juego en pausa, para poder esconderse.
	process_mode = Node.PROCESS_MODE_ALWAYS
	top_level = true
	z_as_relative = false
	z_index = 4000
	modulate.a = 0.0


func _process(delta: float) -> void:
	var salida := _salida_bajo_el_mouse()
	if salida != null and salida != _salida:
		_apuntar(salida)
	_salida = salida

	if salida == null:
		modulate.a = 0.0 if _sala_tapada() else move_toward(modulate.a, 0.0, delta * 8.0)
		return

	modulate.a = move_toward(modulate.a, 1.0, delta * 8.0)
	_tiempo += delta
	var desvio := sin(_tiempo * TAU * velocidad) * vaiven
	global_position = _dentro_de_pantalla(_centro) + _direccion * desvio


# La salida que está bajo el mouse, si en este momento se puede usar.
func _salida_bajo_el_mouse() -> ESCItem:
	if escoria.current_state != escoria.GameState.DEFAULT \
			or escoria.inputs_manager.input_mode != ESCInputsManager.INPUT_ALL \
			or get_viewport().gui_get_hovered_control() != null:
		return null

	var pila = escoria.inputs_manager.hover_stack
	if pila.is_empty():
		return null

	var item = pila.get_top_item()
	if is_instance_valid(item) and item is ESCItem and item.is_exit and item.is_inside_tree():
		return item
	return null


func _sala_tapada() -> bool:
	return escoria.current_state == escoria.GameState.PAUSED \
		or escoria.current_state == escoria.GameState.LOADING


func _apuntar(salida: ESCItem) -> void:
	_centro = _centro_de(salida)
	_direccion = _direccion_de(salida)
	rotation = _direccion.angle()
	_tiempo = 0.0
	modulate.a = 0.0
	queue_redraw()


# Centro de la zona donde hay que hacer click.
func _centro_de(salida: ESCItem) -> Vector2:
	for hijo in salida.get_children():
		if hijo is CollisionShape2D and hijo.shape != null:
			return hijo.global_transform * hijo.shape.get_rect().get_center()
		if hijo is CollisionPolygon2D and not hijo.polygon.is_empty():
			var zona := Rect2(hijo.polygon[0], Vector2.ZERO)
			for punto in hijo.polygon:
				zona = zona.expand(punto)
			return hijo.global_transform * zona.get_center()
	return salida.global_position


func _direccion_de(salida: ESCItem) -> Vector2:
	if salida is ESCExit:
		var pedida: String = salida.exit_direction.strip_edges().to_lower()
		if DIRECCIONES.has(pedida):
			return DIRECCIONES[pedida]

	var sala := _rect_de_la_sala()
	if sala.has_area():
		if _centro.x - sala.position.x < margen_costado:
			return Vector2.LEFT
		if sala.end.x - _centro.x < margen_costado:
			return Vector2.RIGHT
	return Vector2.UP


func _rect_de_la_sala() -> Rect2:
	for hijo in escoria.main.current_scene.get_children():
		if hijo is ESCBackground:
			return hijo.get_global_rect()
	return Rect2()


func _dentro_de_pantalla(pos: Vector2) -> Vector2:
	var pantalla := get_canvas_transform().affine_inverse() * get_viewport_rect()
	pantalla = pantalla.grow(-margen_pantalla)
	return pos.clamp(pantalla.position, pantalla.end)


func _draw() -> void:
	if textura != null:
		var alto := largo * textura.get_height() / textura.get_width()
		draw_texture_rect(textura, Rect2(-largo / 2.0, -alto / 2.0, largo, alto), false)
		return

	# Flecha recta apuntando a la derecha
	var l := largo / 2.0
	var flecha := PackedVector2Array([
		Vector2(-l, -l * 0.3), Vector2(l * 0.1, -l * 0.3), Vector2(l * 0.1, -l * 0.8),
		Vector2(l, 0.0),
		Vector2(l * 0.1, l * 0.8), Vector2(l * 0.1, l * 0.3), Vector2(-l, l * 0.3),
	])
	for contorno in Geometry2D.offset_polygon(flecha, ancho_borde, Geometry2D.JOIN_MITER):
		draw_colored_polygon(contorno, color_borde)
	draw_colored_polygon(flecha, color)
