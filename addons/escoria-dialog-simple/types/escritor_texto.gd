extends Node
# Escribe una línea de diálogo en un RichTextLabel. Lo usan los dos cuadros de
# diálogo (chooser/simple.gd y types/avatar.gd).
#
#  - Con voz: el texto sigue la posición real del audio. Arranca y termina con
#    él, así que no importa si el audio se pausa o si cambia de duración.
#  - Sin voz: velocidad fija por letra y después un tiempo de lectura.

# El texto quedó completo en pantalla.
signal texto_completo

# La línea terminó (audio terminado / tiempo de lectura cumplido / salteada).
signal linea_terminada

# Respiro entre el final del audio y la línea siguiente.
const PAUSA_FINAL := 0.3

# Si el audio deja de sonar sin avisar que terminó, se lo da por terminado.
const GRACIA_CORTE := 0.25

var _label: RichTextLabel
var _voz: AudioStreamPlayer
var _duracion_voz: float = 0.0
var _seg_por_letra: float = 0.05
var _seg_por_letra_rapida: float = 0.025
var _espera: float = 0.0

# Letras del principio que se ven desde el arranque (el nombre de quien habla)
var _letras_fijas: int = 0

var _activo: bool = false
var _acelerado: bool = false
var _texto_listo: bool = false
var _voz_termino: bool = false
var _avance: float = 0.0
var _sin_sonar: float = 0.0


# - label: dónde se escribe (con el texto ya asignado)
# - voz: reproductor de la voz, o null
# - duracion_voz: duración del audio en segundos; 0 si la línea no tiene voz
# - seg_por_letra / seg_por_letra_rapida: ritmo sin voz / al acelerar
# - espera_lectura: segundos en pantalla después de escribirse (solo sin voz)
# - letras_fijas: cuántas letras del principio se ven desde el arranque
func escribir(label: RichTextLabel, voz: AudioStreamPlayer, duracion_voz: float,
		seg_por_letra: float, seg_por_letra_rapida: float, espera_lectura: float,
		letras_fijas: int = 0) -> void:
	_desconectar_voz()
	_label = label
	_voz = voz
	_duracion_voz = duracion_voz if voz != null else 0.0
	_seg_por_letra = seg_por_letra
	_seg_por_letra_rapida = seg_por_letra_rapida
	_espera = PAUSA_FINAL if _con_voz() else espera_lectura
	_acelerado = false
	_texto_listo = false
	_voz_termino = false
	_sin_sonar = 0.0
	_avance = 0.0
	_letras_fijas = letras_fijas
	_dibujar_avance()
	if _con_voz():
		_voz.finished.connect(_on_voz_termino)
	_activo = true


func esta_activo() -> bool:
	return _activo


# Termina de escribir rápido (la voz sigue sonando).
func acelerar() -> void:
	_acelerado = true


# Muestra el texto completo ya (la voz sigue sonando).
func completar() -> void:
	if _activo and not _texto_listo:
		_mostrar_todo()


# Corta la línea: texto completo y a lo siguiente. La voz la apaga quien llama.
func cortar() -> void:
	if not _activo:
		return
	_label.visible_ratio = 1.0
	_terminar()


func _process(delta: float) -> void:
	if not _activo:
		return

	if _con_voz():
		_vigilar_voz(delta)

	if not _texto_listo:
		_avance = minf(_calcular_avance(delta), 1.0)
		_dibujar_avance()
		if _avance >= 1.0:
			_mostrar_todo()

	if _activo and _texto_listo and (_voz_termino or not _con_voz()):
		_espera -= delta
		if _espera <= 0.0:
			_terminar()


func _calcular_avance(delta: float) -> float:
	var letras: int = maxi(_letras_a_escribir(), 1)
	if _acelerado:
		return _avance + delta / maxf(letras * _seg_por_letra_rapida, 0.001)
	if _con_voz():
		if _voz_termino:
			return 1.0
		var posicion := _voz.get_playback_position() + AudioServer.get_time_since_last_mix()
		return maxf(_avance, posicion / _duracion_voz)
	return _avance + delta / maxf(letras * _seg_por_letra, 0.001)


func _letras_a_escribir() -> int:
	return _label.get_total_character_count() - _letras_fijas


func _dibujar_avance() -> void:
	_label.visible_characters = _letras_fijas + int(_letras_a_escribir() * _avance)


func _vigilar_voz(delta: float) -> void:
	if _voz_termino or _voz.stream_paused:
		return
	if _voz.playing:
		_sin_sonar = 0.0
		return
	_sin_sonar += delta
	if _sin_sonar > GRACIA_CORTE:
		_voz_termino = true


func _on_voz_termino() -> void:
	_voz_termino = true


func _mostrar_todo() -> void:
	_texto_listo = true
	_avance = 1.0
	_label.visible_ratio = 1.0
	texto_completo.emit()


func _terminar() -> void:
	_activo = false
	_desconectar_voz()
	linea_terminada.emit()


func _con_voz() -> bool:
	return _duracion_voz > 0.0 and is_instance_valid(_voz)


func _desconectar_voz() -> void:
	if is_instance_valid(_voz) and _voz.finished.is_connected(_on_voz_termino):
		_voz.finished.disconnect(_on_voz_termino)
