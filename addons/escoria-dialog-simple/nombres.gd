# Nombre que aparece antes de cada línea de un NPC ("Padre: ...").
#
# Para cambiar un nombre, editá la lista. Un personaje que no está en la lista usa
# su tooltip_name (el nombre que se ve al pasar el mouse). Mike habla sin nombre.
extends RefCounted


const NOMBRES := {
	"papa_casa": "Padre",
	"viejo_bar": "Viejo",
	"chica_bar": "Chica",
	"bartender_bar": "Bartender",
	"profe_escuela": "Profe",
	"kiosquera_escuela": "Kioskera",
	"nene_chori": "Nene",
	"pibes_plaza": "Los pibes",
}


# "Padre: " / "" si habla Mike (o alguien sin nombre)
static func prefijo(global_id: String) -> String:
	var jugador = escoria.main.current_scene.player
	if jugador != null and jugador.global_id == global_id:
		return ""

	var nombre: String = NOMBRES.get(global_id, "")
	if nombre.is_empty() and escoria.object_manager.has(global_id):
		var nodo = escoria.object_manager.get_object(global_id).node
		if nodo is ESCItem:
			nombre = nodo.tooltip_name

	return "" if nombre.is_empty() else nombre + ": "
