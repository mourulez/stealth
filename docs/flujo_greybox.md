# Flujo greybox (niveles con CSG Blockout)

Los niveles de prototipo se modelan con nodos CSG (addon CSG Blockout) y se
**commitean congelados**: cada árbol CSG convertido en `MeshInstance3D` +
`StaticBody3D`. En móvil nunca se evalúa CSG en ejecución. El test
`test/integration/nivel_prototipo_congelado_test.gd` lo comprueba (sin nodos
CSG, con colisión de mundo y de suelo, descongelable, con navmesh y punto de
inicio).

## Capas y navegación

| Capa física | Bit | Uso |
|---|---|---|
| 1 `mundo` | 1 | Muros, coberturas, bloques: tapan la vista; un toque sobre ellos va al suelo que tapan. |
| 2 `suelo_navegable` | 2 | Suelo, plataformas, rampas, escalera: un toque aquí da destino. |
| 3 `jugador` | 4 | Cápsula del jugador. |

- Cada pieza congelada hereda la capa de su raíz CSG (`collision_layer`). Al
  crear una pieza nueva, poner en la raíz `use_collision = true` y la capa que
  toque: suelo pisable en `suelo_navegable`, todo lo demás en `mundo`.
- El `NavigationRegion3D` (`Navegacion`) se hornea desde los colisionadores
  estáticos de las capas 1 y 2, con las métricas del jugador **agachado**
  (altura 1.1 m, radio 0.35 m, escalón 0.25 m, celda 0.05 m) para que los huecos
  bajos sean navegables; el jugador se agacha solo al entrar en ellos.
- El navmesh se guarda aparte (`navmesh_<nivel>.res`).

## Editar un nivel en el editor

1. Abrir la escena del nivel (p. ej. `features/niveles/prototipo/nivel_prototipo.tscn`).
2. Seleccionar la pieza congelada y **Unfreeze** (CSG Blockout): vuelve el árbol
   CSG original, guardado en la metadata `_csg_blockout_source`.
3. Editar con las herramientas del addon (dibujar, abrir huecos, medir con las
   métricas del jugador de `project.godot` > `[addons]`).
4. **Freeze** de nuevo la pieza.
5. Seleccionar `Navegacion` y **Bake NavigationMesh**. Siempre después de
   cualquier cambio de geometría.
6. Pasar los tests (`nivel_prototipo_congelado_test` y los de integración) y
   probar la escena principal.

Regla: no commitear un nivel con nodos CSG vivos ni con el navmesh sin rehornear.

Materiales de la greybox: suelo, muro y cobertura usan el shader de cuadrícula de
CSG Blockout (`grid_triplanar.gdshader`), duplicado de `mat_grid_light` /
`mat_grid_dark` con nuestro color de fondo y el dibujo atenuado (cuadros alternos
un 4 % más oscuros y líneas al 35 % de su opacidad; constantes `OSCURECER_CUADROS`
y `OPACIDAD_LINEAS` del generador). Cuadros de 1 m alineados al mundo y sublíneas
cada 0,5 m, también en paredes: sirven para medir distancias y alturas a ojo,
aunque las piezas se redimensionen o recorten.

## Regenerar el prototipo desde código

`herramientas/generar_prototipo.gd` crea de forma determinista los recursos y
escenas del prototipo de movimiento: materiales, `parametros_jugador.tres`,
`ajustes_camara.tres`, árbol de animación, jugador, marcador, interfaz táctil,
nivel (CSG según `docs/planos/nivel_prototipo.svg`, congelado y horneado) y la
escena principal.

```sh
godot --headless --path . -s res://herramientas/generar_prototipo.gd
godot --headless --path . -s res://herramientas/generar_prototipo.gd -- --sobrescribir
godot --headless --path . --import
```

- Sin `--sobrescribir` conserva lo que ya existe, para no pisar ajustes hechos
  en el editor (tuning en los `.tres`, retoques del nivel). Con él, regenera todo.
- Congela con el mismo pipeline que el Freeze del addon, así que las piezas
  generadas se pueden descongelar en el editor como cualquier otra.
- Una vez que el nivel se edite a mano en el editor, el editor manda: no volver a
  regenerarlo con `--sobrescribir` o se perderán los cambios.

## Assets de personaje (Quaternius UAL)

Ver [assets/quaternius_ual.md](assets/quaternius_ual.md). Para rehacer la
importación del GLB con retarget humanoide y la librería de animaciones:

```sh
godot --headless --path . -s res://herramientas/configurar_importacion_ual.gd
godot --headless --path . --import
godot --headless --path . -s res://herramientas/extraer_animaciones_ual.gd
```
