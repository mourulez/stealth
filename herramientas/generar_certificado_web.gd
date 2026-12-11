extends SceneTree
## Genera una clave RSA y un certificado autofirmado para servir la versión web
## por HTTPS en la red local (el cargador web de Godot exige contexto seguro).
## Lo usa [code]herramientas/web.py[/code]; la carpeta de destino va tras [code]--[/code]:
## [codeblock]
## godot --headless --path . -s res://herramientas/generar_certificado_web.gd -- <carpeta>
## [/codeblock]
## Escribe [code]<carpeta>/web.key[/code] y [code]<carpeta>/web.crt[/code].

const NOMBRE_CLAVE := "web.key"
const NOMBRE_CERTIFICADO := "web.crt"
const BITS_RSA := 2048
const EMISOR := "CN=stealth-local,O=stealth,C=ES"


func _initialize() -> void:
	quit(_generar())


func _generar() -> int:
	var argumentos := OS.get_cmdline_user_args()
	if argumentos.size() != 1:
		push_error("Uso: ... -s res://herramientas/generar_certificado_web.gd -- <carpeta>")
		return 1
	var carpeta: String = argumentos[0]
	var error_carpeta := DirAccess.make_dir_recursive_absolute(carpeta)
	if error_carpeta != OK:
		push_error("No puedo crear %s (%s)" % [carpeta, error_string(error_carpeta)])
		return 1

	var crypto := Crypto.new()
	var clave := crypto.generate_rsa(BITS_RSA)
	var certificado := crypto.generate_self_signed_certificate(clave, EMISOR)
	for guardado: Array in [
		[clave.save(carpeta.path_join(NOMBRE_CLAVE)), NOMBRE_CLAVE],
		[certificado.save(carpeta.path_join(NOMBRE_CERTIFICADO)), NOMBRE_CERTIFICADO],
	]:
		var error: int = guardado[0]
		if error != OK:
			push_error("No puedo guardar %s (%s)" % [guardado[1], error_string(error)])
			return 1
	print("Certificado generado en %s" % carpeta)
	return 0
