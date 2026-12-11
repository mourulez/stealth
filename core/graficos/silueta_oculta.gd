class_name SiluetaOculta
extends Node
## Pinta la silueta de [member modelo] por delante de lo que lo tapa, para no
## perderlo de vista tras muros y coberturas.
##
## Stencil en dos pasadas: el material del objeto escribe
## [constant REFERENCIA_STENCIL] donde se ve, y una segunda pasada
## ([constant SHADER_SILUETA]) pinta un color plano donde no está marcado (lo tapa
## otra cosa) y lo marca al pintar. Así no tiñe las partes del propio objeto que
## se tapan entre sí y las que se solapan detrás del muro se pintan una sola vez:
## un tono uniforme. (El preset [constant BaseMaterial3D.STENCIL_MODE_XRAY] no
## marca al pintar y acumula el color en los solapes; [BaseMaterial3D] no deja
## leer y escribir el stencil en la misma pasada, de ahí el shader.)
##
## Las superficies reciben una copia del material como override: los materiales
## del modelo importado, que pueden compartir otras instancias, no se tocan.

const SHADER_SILUETA: Shader = preload("res://core/graficos/silueta_oculta.gdshader")
## Valor de stencil que marca "aquí ya está el objeto". Debe coincidir con el de
## [code]stencil_mode[/code] en [constant SHADER_SILUETA].
const REFERENCIA_STENCIL: int = 1
## Prioridad de la pasada de silueta: después de los materiales que marcan.
const PRIORIDAD_SILUETA: int = 1

## Raíz del modelo: se tratan todas sus [MeshInstance3D].
@export var modelo: Node3D
## Color de la silueta; el alfa da su opacidad.
@export var color: Color = Color(1.0, 0.88, 0.55, 0.6)


func _ready() -> void:
	if modelo != null:
		aplicar(modelo, color)


## Pone la silueta de [param color_silueta] en todas las superficies de las
## mallas bajo [param raiz], con una sola pasada de silueta compartida. Una copia
## por material de origen, así las superficies que compartían material lo siguen
## compartiendo.
static func aplicar(raiz: Node3D, color_silueta: Color) -> void:
	var pasada := pasada_silueta(color_silueta)
	var copias: Dictionary[Material, Material] = {}
	for nodo: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		var malla := nodo as MeshInstance3D
		if malla.mesh == null:
			continue
		for i: int in malla.mesh.get_surface_count():
			var activo := malla.get_active_material(i)
			if not activo is BaseMaterial3D:
				push_warning(
					"SiluetaOculta: %s superficie %d no es BaseMaterial3D" % [malla.name, i]
				)
				continue
			if not copias.has(activo):
				copias[activo] = con_silueta(activo as BaseMaterial3D, pasada)
			malla.set_surface_override_material(i, copias[activo])


## Pasada que pinta la silueta de [param color_silueta] (el alfa da la opacidad).
static func pasada_silueta(color_silueta: Color) -> ShaderMaterial:
	var pasada := ShaderMaterial.new()
	pasada.shader = SHADER_SILUETA
	pasada.set_shader_parameter(&"color", color_silueta)
	pasada.render_priority = PRIORIDAD_SILUETA
	return pasada


## Copia de [param material] con la silueta [param pasada].
static func con_silueta(material: BaseMaterial3D, pasada: ShaderMaterial) -> BaseMaterial3D:
	var copia := material.duplicate() as BaseMaterial3D
	configurar(copia, pasada)
	return copia


## Hace que [param material] marque el stencil donde se ve y encadena
## [param pasada] para pintar la silueta donde lo tapan.
static func configurar(material: BaseMaterial3D, pasada: ShaderMaterial) -> void:
	material.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
	material.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
	material.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_ALWAYS
	material.stencil_reference = REFERENCIA_STENCIL
	material.next_pass = pasada
