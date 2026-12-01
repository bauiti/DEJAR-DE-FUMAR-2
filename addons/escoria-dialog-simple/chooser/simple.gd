# A simple dialog chooser that shows selectable lines of text
# Supports timeout and avatar display
extends ESCDialogOptionsChooser



const Escritor = preload("res://addons/escoria-dialog-simple/types/escritor_texto.gd")
const Nombres = preload("res://addons/escoria-dialog-simple/nombres.gd")

# Dónde van los avatares, medido desde el borde izquierdo / derecho y desde abajo.
const AVATAR_IZQ_X := 116.0
const AVATAR_DER_X := 317.0
const AVATAR_DESDE_ABAJO := 831.0
const AVATAR_REBOTE := Vector2(0, 10)

@onready var _fondo: PanelContainer = $Fondo
@onready var _caja: PanelContainer = $Caja
@onready var _vbox: VBoxContainer = $Caja/Margen/Opciones
@onready var _texto: RichTextLabel = $Caja/Margen/Texto
@onready var _boton_saltar: Button = $Saltar

# Escribe el texto al ritmo del audio
var _escritor: Node

var _tween_avatar: Tween

var fuente: Font = load("res://assets_making - pepo/FUENTES/Tahoma-4styles-Font/Tahoma Regular font.ttf")
var _audio_hover: AudioStream = preload("res://audio/ui_chooser.mp3")
@onready var OnHoverAudio: AudioStreamPlayer = $on_hover_audio

const ZONAS = {
	"default": {"color": Color(0.1, 0.1, 0.1, 0.5), "avatar": ""},
	"plaza1": {"color": Color(0.141, 0.706, 0.278, 0.8), "avatar": "nenechoriPlaza"},
	"plaza2": {"color": Color(0.141, 0.706, 0.278, 0.8), "avatar": "pibesPlaza"},
	"escuela1": {"color": Color(0.959, 0.317, 0.0, 0.8), "avatar": "kiosqueraEscuela"},
	"escuela2": {"color": Color(0.959, 0.317, 0.0, 0.8), "avatar": "profeEscuela"},
	"bar": {"color":Color(0.18, 0.0, 0.643, 0.8), "avatar": "viejoBar"},
	"bar2": {"color":Color(0.18, 0.0, 0.643, 0.8), "avatar": "chicaBar"},
	"casa1": {"color":Color(0.729, 0.068, 0.0, 0.8), "avatar": "papaCasa"},
	"casa2": {"color":Color(0.729, 0.068, 0.0, 0.8), "avatar": "mamaCasa"},
}

var plaza1 = Color(0.0, 0.809, 0.0, 0.8) # (Color, RGB)
var escuela1 = Color(0.959, 0.317, 0.0, 0.8) # (Color, RGB)
var bar1 = Color(0.0, 0.0, 1.0, 0.8) # (Color, RGB)
var casa = Color(0.729, 0.068, 0.0, 0.8) # (Color, RGB)


var room_id = escoria.main.current_scene.global_id	
var zona = ZONAS.get(room_id, ZONAS["default"])

@export var color_normal = Color(1, 1, 1, 1)
@export var color_hover = Color(1, 1, 0, 1)

var _tween_panel: Tween

var color_zona = [plaza1, escuela1, bar1, casa]

var _no_more_options: bool = false

var _ya_animado := false


# Hide the chooser at the start just to be safe
signal say_finished
signal say_visible

# Se apretó el botón Saltar
signal saltar_pedido


func _ready() -> void:
	_escritor = Escritor.new()
	add_child(_escritor)
	_escritor.texto_completo.connect(func(): say_visible.emit())
	_escritor.linea_terminada.connect(func(): say_finished.emit())
	_boton_saltar.pressed.connect(func(): saltar_pedido.emit())
	_boton_saltar.hide()
	get_viewport().size_changed.connect(_ajustar_a_pantalla)
	_ajustar_a_pantalla()


# El cuadro ocupa siempre toda la pantalla, sea cual sea la proporción.
func _ajustar_a_pantalla() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size
	$AvatarContainer.position = _base_avatar_izq()
	$AvatarContainer2.position = _base_avatar_der()


func _base_avatar_izq() -> Vector2:
	return Vector2(AVATAR_IZQ_X, size.y - AVATAR_DESDE_ABAJO)


func _base_avatar_der() -> Vector2:
	return Vector2(size.x - AVATAR_DER_X, size.y - AVATAR_DESDE_ABAJO)


# Process the timeout display
func _process(_delta: float) -> void:
	if _caja.visible and self.dialog and self.dialog.timeout > 0:
		$TimerProgress.value = (
			self.dialog.timeout - $Timer.time_left
		) / self.dialog.timeout * 100


# Abre el cuadro sin opciones: la conversación arranca con alguien hablando.
# (say() con tipo "conversacion")
func abrir() -> void:
	_vbox.hide()
	_preparar_fondo()
	_mostrar_avatares()


# Show the chooser
func show_chooser():
	_texto.hide()
	_boton_saltar.hide()
	_vbox.show()
	_preparar_fondo()

	var vbox = _vbox
	for option_node in vbox.get_children():
		vbox.remove_child(option_node)
		option_node.queue_free()

	for option in self.dialog.options:
		if option.is_valid():
			var option_node = Button.new()
			OnHoverAudio.stream = _audio_hover
			option_node.text = (option as ESCDialogOption).option
			option_node.flat = false
			option_node.alignment = HORIZONTAL_ALIGNMENT_LEFT
			option_node.size_flags_horizontal = Control.SIZE_FILL
			option_node.add_theme_color_override("font_color", Color(1, 1, 1, 1))
			option_node.add_theme_color_override("font_color_hover", Color(1, 1, 0, 1))
			option_node.add_theme_font_override("font", fuente)
			option_node.add_theme_font_size_override("font_size", 25)
			option_node.mouse_entered.connect(hover_on)

			var box = StyleBoxFlat.new()
			box.bg_color = Color(0.223, 0.223, 0.223, 0.5)
			box.set_content_margin_all(8)

			var box_hover = box.duplicate()
			box_hover.bg_color = Color(0.25, 0.25, 0.25, 0.9)

			option_node.add_theme_stylebox_override("normal", box)
			option_node.add_theme_stylebox_override("hover", box_hover)
			option_node.add_theme_stylebox_override("pressed", box_hover)

			vbox.add_child(option_node)
			option_node.pressed.connect(_on_answer_selected.bind(option))

	if vbox.get_child_count() == 0:
		_no_more_options = true
		$Timer.start(0.05)
		return

	_mostrar_avatares()

	if self.dialog.timeout > 0 and self.dialog.get_timeout_option():
		$Timer.start(self.dialog.timeout)
	else:
		$TimerProgress.value = 0

	if _tween_avatar != null:
		_tween_avatar.kill()


# Fondo con el color de la sala
func _preparar_fondo() -> void:
	room_id = escoria.main.current_scene.global_id
	zona = ZONAS.get(room_id, ZONAS["default"])

	if not _ya_animado:
		_ya_animado = true
		_animar_panel()

	var elContainer = _fondo
	var sb := elContainer.get_theme_stylebox("panel") as StyleBoxTexture
	if sb == null:
		push_warning("elContainer no tiene un StyleBoxTexture en 'panel'")
	else:
		sb = sb.duplicate() as StyleBoxTexture
		var tex := sb.texture as GradientTexture1D
		if tex == null:
			push_warning("La textura del stylebox no es un GradientTexture1D")
		else:
			tex = tex.duplicate() as GradientTexture1D
			tex.gradient = tex.gradient.duplicate()
			tex.gradient.set_color(0, Color.BLACK)
			tex.gradient.set_color(1, zona["color"])
			sb.texture = tex
			elContainer.add_theme_stylebox_override("panel", sb)


func _mostrar_avatares() -> void:
	var ruta = escoria.avatares.get(zona["avatar"], "")

	if ruta != "":
		# Evita que los avatares se apilen en diálogos anidados
		_remove_avatar()
		var avatar_nodo = load(ruta).instantiate()
		var avatar_nodo2 = load(escoria.avatares.get("mikeD")).instantiate()
		$AvatarContainer2.add_child(avatar_nodo2)
		$AvatarContainer.add_child(avatar_nodo)
		_fondo.show()
		_caja.show()


# Hide the chooser
func hide_chooser():
	_fondo.hide()
	_caja.hide()
	_boton_saltar.hide()


# An option was choosen, emit the option
#
# #### Parameters
# - option: Option that was chosen
func _option_chosen(option: ESCDialogOption):
	$TimerProgress.value = 0
	option_chosen.emit(option)


# An option was chosen directly from the list
#
# #### Parameters
# - option: Option that was chosen
func _on_answer_selected(option: ESCDialogOption):
	_option_chosen(option)


# The timeout came and a option was selected
func _on_Timer_timeout() -> void:
	var option_chosen = null if _no_more_options else self.dialog.get_timeout_option()
	_no_more_options = false
	_option_chosen(option_chosen)


# Remove the avatar
func _remove_avatar():
	for contenedor in [$AvatarContainer, $AvatarContainer2]:
		for hijo in contenedor.get_children():
			contenedor.remove_child(hijo)
			hijo.queue_free()
			
# - duracion_voz: segundos que dura el audio de la línea; 0 si no tiene voz
func say(_global_id: String, text: String, duracion_voz: float = 0.0) -> void:
	_vbox.hide()
	var nombre := Nombres.prefijo(_global_id)
	_texto.text = nombre + tr(text)
	_texto.show()
	_boton_saltar.show()
	_color_texto(_global_id, 0)

	var ms_por_letra: float = ProjectSettings.get_setting(
		SimpleDialogSettings.TEXT_TIME_PER_LETTER_MS
	)
	var ms_rapido: float = ProjectSettings.get_setting(
		SimpleDialogSettings.TEXT_TIME_PER_LETTER_MS_FAST
	)
	var wpm: int = ProjectSettings.get_setting(SimpleDialogSettings.READING_SPEED_IN_WPM)
	var palabras := _texto.get_parsed_text().split(" ", false).size()
	var voz: AudioStreamPlayer = escoria.object_manager.get_object(
		escoria.object_manager.SPEECH
	).node.stream

	_escritor.escribir(
		_texto,
		voz,
		duracion_voz,
		ms_por_letra / 1000.0 * 0.5,
		ms_rapido / 1000.0,
		palabras / float(wpm) * 30.0,
		nombre.length()
	)


func esta_hablando() -> bool:
	return _escritor.esta_activo()


func speedup() -> void:
	_escritor.acelerar()


func finish() -> void:
	_escritor.completar()


# Corta la línea actual y pasa a la siguiente (botón Saltar)
func cortar() -> void:
	_escritor.cortar()


func saltar_contiene(pos: Vector2) -> bool:
	return _boton_saltar.is_visible_in_tree() and _boton_saltar.get_global_rect().has_point(pos)


func _animar_panel(duracion: float = 0.7) -> void:
	for nodo in [_fondo, _caja]:
		nodo.modulate.a = 0.0

	if _tween_panel:
		_tween_panel.kill()
	_tween_panel = create_tween().set_parallel(true)
	_tween_panel.set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN)
	for nodo in [_fondo, _caja]:
		_tween_panel.tween_property(nodo, "modulate:a", 1.0, duracion)


func _color_texto(_global_id: String, loops: int):
	if _tween_avatar:
		_tween_avatar.kill()
	_tween_avatar = create_tween()
	_tween_avatar.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_avatar.set_loops(loops)

	if _global_id == "mike":
		_rebotar($AvatarContainer2, _base_avatar_der())
		_texto.add_theme_color_override("default_color", Color(1, 1, 1))
	else:
		_rebotar($AvatarContainer, _base_avatar_izq())
		_texto.add_theme_color_override("default_color", _color_legible(zona["color"]))


# Los colores muy oscuros (el azul del bar) no se leen sobre la caja: se aclaran.
func _color_legible(color: Color) -> Color:
	if color.get_luminance() < 0.2:
		return Color(color.lightened(0.6), 1.0)
	return color


func _rebotar(avatar: Node2D, base: Vector2) -> void:
	_tween_avatar.tween_property(avatar, "position", base, 0.2)
	_tween_avatar.tween_property(avatar, "position", base + AVATAR_REBOTE, 0.2)


func hover_on():
	OnHoverAudio.play()
