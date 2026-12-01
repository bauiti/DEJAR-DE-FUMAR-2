## `fin_demo()`
##
## Muestra la pantalla de final de la demo (ui/final/pantalla_final.tscn) y detiene
## el juego ahí. Desde esa pantalla se vuelve al menú principal.
##
## Tiene que ser el último comando del evento.
##
## @ASHES
## @COMMAND
extends ESCBaseCommand


func configure() -> ESCCommandArgumentDescriptor:
	return ESCCommandArgumentDescriptor.new(0)


func run(_command_params: Array) -> int:
	escoria.game_scene.mostrar_final()
	return ESCExecution.RC_OK


func interrupt():
	# Do nothing
	pass
