class_name BancoFsm
extends RefCounted
## Monta una [MaquinaEstados] real con sus seis estados y dobles de cuerpo, ruta,
## techo y animación, para probar la FSM sin escena ni física.

const DIR_FSM := "res://features/jugador/fsm/"
const DELTA := 1.0 / 60.0

var maquina: MaquinaEstados
var contexto: ContextoJugador
var cuerpo: JugadorFalso
var seguidor: SeguidorRutaFalso
var techo: DetectorTechoFalso
var animacion: ControlAnimacionFalso


## [param padre]: nodo del árbol donde colgar el cuerpo (necesita posición global).
func _init(padre: Node) -> void:
	cuerpo = JugadorFalso.new()
	padre.add_child(cuerpo)
	seguidor = SeguidorRutaFalso.new()
	techo = DetectorTechoFalso.new()
	animacion = ControlAnimacionFalso.new()
	contexto = ContextoJugador.new(cuerpo, cuerpo.parametros, animacion, seguidor, techo)
	maquina = MaquinaEstados.new()
	maquina.name = "FsmBajoPrueba"
	for estado: String in ["reposo", "andar", "correr", "agachado", "atacar", "morir"]:
		var nodo: EstadoJugador = load(DIR_FSM + "estado_%s.gd" % estado).new()
		nodo.name = estado.capitalize()
		maquina.add_child(nodo)
	cuerpo.add_child(maquina)
	maquina.iniciar(contexto)


## Libera los nodos creados.
func liberar() -> void:
	techo.free()
	cuerpo.queue_free()


func estado() -> StringName:
	return maquina.estado_actual()


## Procesa un frame físico con [param intencion] (vacía si se omite).
func frame(intencion: IntencionJugador = null) -> void:
	maquina.procesar_fisica(DELTA, intencion if intencion != null else IntencionJugador.new())


func frames(cantidad: int) -> void:
	for i: int in cantidad:
		frame()


static func toque(
	destino: Vector3, modo: StringName = IntencionJugador.MODO_ANDAR
) -> IntencionJugador:
	var intencion := IntencionJugador.new()
	intencion.nuevo_destino = destino
	intencion.modo_destino = modo
	return intencion


static func doble_toque(destino: Vector3) -> IntencionJugador:
	return toque(destino, IntencionJugador.MODO_CORRER)


static func agacharse() -> IntencionJugador:
	var intencion := IntencionJugador.new()
	intencion.quiere_agacharse = true
	return intencion


static func atacar() -> IntencionJugador:
	var intencion := IntencionJugador.new()
	intencion.quiere_atacar = true
	return intencion


static func cancelar() -> IntencionJugador:
	var intencion := IntencionJugador.new()
	intencion.cancelar_destino = true
	return intencion
