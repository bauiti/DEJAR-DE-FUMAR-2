# Cuadro de diálogo para líneas sueltas (cuando no hay opciones en pantalla).
#
# Antes era una Window emergente: no se centraba con el resto de la interfaz, se
# quedaba con los clicks y no se ocultaba con el menú. Ahora es un Control común.
extends Control


# Signal emitted when text has been said
signal say_finished

# Signal emitted when text has just become fully visible
signal say_visible

# Se apretó el botón Saltar
signal saltar_pedido


const Escritor = preload("res://addons/escoria-dialog-simple/types/escritor_texto.gd")
const Nombres = preload("res://addons/escoria-dialog-simple/nombres.gd")

# The text speed per character for normal display
var _text_time_per_character: float

# The text speed per character if the dialog line is skipped
var _fast_text_time_per_character: float

# The reading speed to be used in determining the length of time text remains
# on the screen.
var _reading_speed_in_wpm: int

# Used to extract words from lines of text.
var _word_regex: RegEx = RegEx.new()

# Escribe el texto al ritmo del audio
var _escritor: Node

# The node holding the avatar
@onready var avatar_node = $Panel/MarginContainer/HBoxContainer/avatar

# The node showing the text
@onready var text_node = $Panel/MarginContainer/HBoxContainer/text

@onready var _boton_saltar: Button = $Saltar


# Build up the UI
func _ready():
	_text_time_per_character = _leer_ajuste(
		SimpleDialogSettings.TEXT_TIME_PER_LETTER_MS,
		SimpleDialogSettings.TEXT_TIME_PER_LETTER_MS_DEFAULT_VALUE
	)
	_fast_text_time_per_character = _leer_ajuste(
		SimpleDialogSettings.TEXT_TIME_PER_LETTER_MS_FAST,
		SimpleDialogSettings.TEXT_TIME_PER_LETTER_MS_FAST_DEFAULT_VALUE
	)
	_reading_speed_in_wpm = maxi(1, int(_leer_ajuste(
		SimpleDialogSettings.READING_SPEED_IN_WPM,
		SimpleDialogSettings.READING_SPEED_IN_WPM_DEFAULT_VALUE
	)))

	_word_regex.compile("\\S+")

	text_node.bbcode_enabled = true

	_escritor = Escritor.new()
	add_child(_escritor)
	_escritor.texto_completo.connect(_on_texto_completo)
	_escritor.linea_terminada.connect(_on_linea_terminada)
	_boton_saltar.pressed.connect(func(): saltar_pedido.emit())

	get_viewport().size_changed.connect(_ajustar_a_pantalla)
	_ajustar_a_pantalla()

	tree_exited.connect(_on_tree_exited)


func _leer_ajuste(ajuste: String, por_defecto: float) -> float:
	var valor: float = ProjectSettings.get_setting(ajuste)
	if valor < 0:
		escoria.logger.warn(
			self,
			"%s setting must be a non-negative number. Will use default value of %s." %
				[ajuste, por_defecto]
		)
		return por_defecto
	return valor


# Ocupa siempre toda la pantalla para que el panel quede centrado en ella.
func _ajustar_a_pantalla() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size


# Switch the current character
#
# #### Parameters
# - name: The name of the current character
func set_current_character(name: String):
	if ProjectSettings.get_setting("escoria/dialog_simple/avatars_path").is_empty():
		escoria.logger.warn(self, "Unable to load avatar '%s': Avatar path not specified" % name)
		return

	var avatar = "%s/%s.tres" % [
		ProjectSettings.get_setting("escoria/dialog_simple/avatars_path"),
		name
	]
	if ResourceLoader.exists(avatar):
		avatar_node.texture = ResourceLoader.load(avatar)

		if avatar_node.texture is AnimatedTexture:
			avatar_node.texture.current_frame = 0
			avatar_node.texture.pause = false
	else:
		escoria.logger.warn(self, "Unable to load avatar '%s': Resource not found in path '%s'" %
			[name, ProjectSettings.get_setting("escoria/dialog_simple/avatars_path")])


# Make a character say something
#
# #### Parameters
# - character: The global id of the character speaking
# - line: Line to say
# - duracion_voz: segundos que dura el audio de la línea; 0 si no tiene voz
func say(character: String, line: String, duracion_voz: float = 0.0):
	show()
	set_current_character(character)

	var nombre := Nombres.prefijo(character)
	text_node.text = nombre + tr(line)

	var voz: AudioStreamPlayer = escoria.object_manager.get_object(
		escoria.object_manager.SPEECH
	).node.stream

	_escritor.escribir(
		text_node,
		voz,
		duracion_voz,
		_text_time_per_character / 1000.0,
		_fast_text_time_per_character / 1000.0,
		_calculate_time_to_disappear(),
		nombre.length()
	)


# Called by the dialog player when the user wants the text to be shown faster.
func speedup():
	_escritor.acelerar()


# Called by the dialog player when user wants to finish dialogue immediately.
func finish():
	_escritor.completar()


func saltar_contiene(pos: Vector2) -> bool:
	return _boton_saltar.is_visible_in_tree() and _boton_saltar.get_global_rect().has_point(pos)


# To be called if voice audio has finished.
func voice_audio_finished():
	_frenar_avatar()


func _frenar_avatar() -> void:
	if avatar_node and avatar_node.texture is AnimatedTexture:
		avatar_node.texture.current_frame = 0
		avatar_node.texture.pause = true


func _on_texto_completo() -> void:
	_frenar_avatar()
	say_visible.emit()


func _on_linea_terminada() -> void:
	# Only trigger to clear the text if we aren't limiting the clearing trigger to a click.
	if not ESCProjectSettingsManager.get_setting(SimpleDialogSettings.CLEAR_TEXT_BY_CLICK_ONLY):
		say_finished.emit()


# Tiempo en pantalla de una línea sin voz después de escribirse: el mismo que usa
# el cuadro de opciones, con un mínimo para las líneas muy cortas.
func _calculate_time_to_disappear() -> float:
	# Ojo: "a / b as float" divide enteros primero y daba siempre 0.
	return maxf(_get_number_of_words() / float(_reading_speed_in_wpm) * 30.0, 1.0)


func _get_number_of_words() -> int:
	return _word_regex.search_all(text_node.get_text()).size()


func _on_tree_exited():
	queue_free()
