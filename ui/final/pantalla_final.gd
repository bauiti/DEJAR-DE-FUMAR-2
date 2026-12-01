extends CanvasLayer
# Pantalla de final de la demo: el banner "final_deja de fumar.png" sobre la sala
# detenida, con un botón para volver al menú principal. La abre game.gd
# (mostrar_final(), comando ESC fin_demo).

# El jugador apretó "Menú principal" (la pantalla ya está en negro).
signal volver_al_menu

const APARECER := 0.6
const FUNDIDO := 0.4
const OSCURECER := 0.6   # cuánto se oscurece la sala detrás del banner

@onready var _oscuro: ColorRect = $Oscuro
@onready var _marco: Control = $Proporcion
@onready var _boton: Button = $Proporcion/Marco/Boton
@onready var _negro: ColorRect = $Negro

var _tween: Tween


func _ready() -> void:
	# El juego queda en pausa; esta pantalla no.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_boton.pressed.connect(_on_boton)
	hide()


func mostrar() -> void:
	_oscuro.color.a = 0.0
	_marco.modulate.a = 0.0
	_marco.show()
	_negro.hide()
	_boton.disabled = false
	show()
	_nuevo_tween().set_parallel(true)
	_tween.tween_property(_oscuro, "color:a", OSCURECER, APARECER)
	_tween.tween_property(_marco, "modulate:a", 1.0, APARECER)


func _on_boton() -> void:
	_boton.disabled = true

	_negro.color.a = 0.0
	_negro.show()
	_nuevo_tween().tween_property(_negro, "color:a", 1.0, FUNDIDO)
	await _tween.finished

	_marco.hide()
	_oscuro.color.a = 0.0
	volver_al_menu.emit()

	_nuevo_tween().tween_property(_negro, "color:a", 0.0, FUNDIDO)
	await _tween.finished
	hide()


func _nuevo_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	return _tween
