extends EstadoJugador
## Agachado: cápsula reducida y velocidad propia; no corre. Conserva la orden
## activa. Si se agachó solo por un techo bajo, se levanta solo al salir de él;
## si fue por elección, sigue agachado hasta que se pulse agachar y quepa de pie.


func entrar(_anterior: StringName) -> void:
	ctx.cuerpo.fijar_postura_agachada(true)
	ctx.animacion.viajar_a(ControlAnimacionJugador.NODO_AGACHADO)


func procesar_fisica(delta: float, intencion: IntencionJugador) -> void:
	if intencion.quiere_atacar:
		_transicionar(ATACAR)
		return
	if intencion.cancelar_destino:
		ctx.limpiar_orden()
	if intencion.tiene_destino_nuevo():
		# Agachado por elección no se corre: el doble toque cuenta como simple. Si
		# el agachado es por un techo, la orden conserva su modo para cuando salga.
		var modo := (
			IntencionJugador.MODO_ANDAR if ctx.agachado_voluntario else intencion.modo_destino
		)
		var destino: Vector3 = intencion.nuevo_destino
		ctx.fijar_orden(destino, modo)
	if intencion.quiere_agacharse:
		if not ctx.agachado_voluntario:
			ctx.agachado_voluntario = true
		elif ctx.techo.hay_espacio_para_levantarse():
			ctx.agachado_voluntario = false
			_transicionar(_estado_segun_orden())
			return

	var direccion := _avanzar_por_ruta(delta, ctx.parametros.velocidad_agachado)
	ctx.animacion.fijar_mezcla_agachado(
		clampf(ctx.cuerpo.velocidad_horizontal() / ctx.parametros.velocidad_agachado, 0.0, 1.0)
	)
	if (
		not ctx.agachado_voluntario
		and ctx.techo.hay_espacio_para_levantarse()
		and not ctx.techo.hay_techo_bajo_delante(direccion)
	):
		_transicionar(_estado_segun_orden())
