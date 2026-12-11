extends EstadoJugador
## Muerte: terminal. Ignora toda intención; la máquina no deja salir de aquí.


func entrar(_anterior: StringName) -> void:
	ctx.limpiar_orden()
	ctx.cuerpo.detener()
	ctx.animacion.viajar_a(ControlAnimacionJugador.NODO_MORIR)


func procesar_fisica(delta: float, _intencion: IntencionJugador) -> void:
	ctx.cuerpo.aplicar_movimiento(Vector3.ZERO, delta)
