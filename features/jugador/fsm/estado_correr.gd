extends EstadoDesplazamiento
## Va corriendo hacia el destino de la orden activa.


func _velocidad_maxima() -> float:
	return ctx.parametros.velocidad_correr
