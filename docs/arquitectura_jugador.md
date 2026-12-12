# Jugador, controles y cámara: decisiones de diseño

Resumen de lo que fijó el prototipo de movimiento. Los valores numéricos viven en
`features/jugador/parametros_jugador.tres` y `features/camara/ajustes_camara.tres`;
aquí va el porqué y las reglas.

## Sensación buscada

El personaje arranca en cuanto se toca (sin inercia perceptible), gira rápido,
sigue trayectorias limpias y la cámara deja leer el entorno. Referencia de ritmo:
Hotline Miami en 3D.

## Responsabilidades ("llamar hacia abajo, señales hacia arriba")

| Pieza | Qué hace | Dónde |
|---|---|---|
| `EntradaMundo` | Recoge toques y clics en `_unhandled_input` (la interfaz se queda antes los suyos) y emite órdenes y zoom. | `features/controles_tactiles/` |
| `DetectorToques` | Lógica pura: toque simple o doble, con el tiempo inyectado. | `core/entrada/` |
| `ClasificadorArrastre` | Lógica pura: un puntero pulsado es toque (apuntar) o arrastre (mover la vista), y cuánto se arrastra. | `core/entrada/` |
| `SelectorDestino` | Rayo desde la cámara: atraviesa lo que no es suelo y da destino en el primer suelo bajo el cursor (aunque lo tape la geometría) si hay navmesh cerca. | `core/entrada/` |
| `EntradaJugador` | Convierte órdenes y acciones del `InputMap` en una `IntencionJugador` por frame. | `core/entrada/` |
| `MaquinaEstados` + estados | Autoridad del estado. Valida transiciones con una tabla. | `features/jugador/fsm/` |
| `Jugador` | API física (`aplicar_movimiento`, `girar_hacia`, `matar`, `golpear`), gravedad y `move_and_slide`. Emite `estado_cambiado`, `orden_cambiada`, `murio`, `ataco`. | `features/jugador/` |
| `SeguidorRuta` | Envuelve el `NavigationAgent3D`; los estados no hablan con el agente. | `features/jugador/navegacion/` |
| `DetectorTecho` | ¿Cabe de pie? ¿Hay techo bajo delante en la ruta? | `features/jugador/` |
| `ControlAnimacionJugador` | Adaptador al `AnimationTree` (`viajar_a`, mezclas). El árbol solo refleja; nunca se lee estado de juego de él. | `features/jugador/animacion/` |
| `CamaraSeguimiento` | Sigue a un objetivo inyectado; vista elevada que pasa a sobre el hombro con el zoom; pose calculada en funciones estáticas puras. | `features/camara/` |
| `DesvioCamara` | Lógica pura: cuánto apartan la vista los arrastres (foco, yaw, inclinación), cómo se apaga con el zoom y cómo vuelve. | `features/camara/` |
| `SiluetaOculta` | Silueta de un solo tono del `modelo` inyectado por delante de lo que lo tapa: stencil en dos pasadas (el material marca donde se ve; `silueta_oculta.gdshader` pinta donde no y marca al pintar). Trabaja sobre copias de sus materiales. El anillo del destino usa lo mismo en sus materiales. | `core/graficos/` |

Los estados reciben sus dependencias de la máquina (contexto inyectado), nunca con
`get_parent()`. Todo lo que tiene lógica se testea con dobles en `test/dobles/`.

## Reglas de la máquina de estados

Una **orden** es un destino más su modo (andar o correr); toda orden nueva
sustituye a la anterior y se obedece en el mismo frame físico.

| Desde | Condición | Hacia |
|---|---|---|
| reposo / andar / correr | toque simple en suelo | andar hacia ese punto |
| reposo / andar / correr | doble toque en suelo | correr hacia ese punto |
| andar / correr | llega al destino, o la ruta no existe | reposo |
| andar / correr | toque sobre el jugador o `cancelar_movimiento` | reposo |
| reposo / andar / correr | `agacharse` | agachado (conserva la orden, a velocidad agachado) |
| agachado | toque o doble toque | se mueve agachado (el doble cuenta como simple) |
| agachado | `agacharse` y cabe de pie | andar/correr según la orden, o reposo |
| andar / correr | la ruta entra bajo techo más bajo que la cápsula de pie | agachado automático |
| agachado automático | sale de la zona baja | andar/correr según la orden, o reposo |
| reposo / andar / correr / agachado | `atacar` | atacar (cancela la orden) |
| atacar | termina `duracion_ataque` | reposo, o agachado si venía de ahí |
| cualquiera salvo morir | `matar()` | morir (terminal, ignora la entrada) |

- **Zonas bajas sin marcarlas a mano**: el navmesh se hornea con la altura del
  jugador agachado, así que incluye huecos bajos; el `DetectorTecho` decide
  agacharse al entrar y levantarse al salir. Se distingue agachado voluntario de
  automático: si era voluntario, sigue agachado al salir.
- **Sondas del `DetectorTecho` desde espacio libre**: las colisiones del nivel
  congelado son `ConcavePolygonShape3D`, caras de una sola cara que no se ven
  desde dentro del volumen. Por eso ninguna sonda puede empezar dentro de un
  obstáculo: la alta es una losa fina que sube desde encima de la cabeza
  agachada hasta la altura de pie (encuentra la cara inferior del techo por
  delante) y la baja, un rayo a media altura, descarta muros antes. Los tests
  del hueco se repiten con obstáculos de malla y el conducto del nivel real
  tiene su propio test.
- Frenada: al acercarse al destino la velocidad baja con `frenada_anticipada`
  (sin pasar de `velocidad_minima_llegada`); al cambiar de rumbo o reducir
  velocidad se usa la deceleración, nunca la aceleración.
- El ataque no desplaza; golpea hacia donde mira con la forma de `ZonaAtaque`.

## Animación

`AnimationNodeStateMachine` con `locomocion` (BlendSpace1D reposo 0 / andar 0,5 /
correr 1, por velocidad horizontal), `agachado` (BlendSpace1D quieto / andando),
`atacar` y `morir`; transiciones con *xfade* `tiempo_mezcla`. Locomoción sin
*root motion*: el movimiento lo manda el `CharacterBody3D`. Clips y retarget en
[assets/quaternius_ual.md](assets/quaternius_ual.md).

### Ritmo proporcional a la velocidad

Los clips de UAL vienen en el sitio y se reproducen a ritmo fijo; su velocidad
natural medida en los pies es Walk ≈0,95 m/s, Sprint ≈3,6 m/s, Crouch_Fwd
≈0,53 m/s (Jog_Fwd ≈2,55 m/s). Para que subir la velocidad del cuerpo no haga
patinar más los pies, `locomocion` y `agachado` son `AnimationNodeBlendTree` con
`mezcla` (el BlendSpace1D) → `ritmo` (`AnimationNodeTimeScale`):

- Cada clip va a ritmo 1 a su *velocidad de referencia* (`referencia_andar`,
  `referencia_correr`, `referencia_agachado` en `ParametrosJugador`) y escala
  linealmente con la velocidad real. Bajar las referencias hacia la velocidad
  natural del clip reduce el patinaje a costa de un paso más rápido.
- `ritmo_locomocion(v)`: de 0 a `velocidad_andar` va de 1 (el Idle no se
  acelera) a `velocidad_andar / referencia_andar`; de andar a correr,
  `v / lerp(referencia_andar, referencia_correr, t)`, continuo en andar.
  `ritmo_agachado(v)` igual, de 1 a `velocidad_agachado / referencia_agachado`.
  Cálculo puro y estático en `ControlAnimacionJugador`; los estados llaman a
  `reflejar_locomocion` / `reflejar_agachado` en vez de repetirlo.
- `sync_mode = SYNC_MODE_CYCLIC_MUTABLE` en el BlendSpace de locomoción: Walk y
  Sprint empiezan con el mismo pie delante, así que al mezclarlos los pies no se
  cruzan.

### Personajes y clips

- **Jugadora: maniquí femenino** de UAL 2 (`maniqui_f/maniqui_f.glb`).
  **Enemigos: maniquí masculino** (el de UAL 1/UAL 2, misma malla). El color de
  los materiales de Quaternius ya los distingue (morado / naranja).
- UAL 1 (Rigify) y UAL 2 (nombres estilo Unreal) son el mismo esqueleto con
  otros nombres; el maniquí femenino comparte rig con UAL 2 y solo cambia de
  proporciones. Todo se retargetea a `SkeletonProfileHumanoid` y las pistas
  quedan como `%GeneralSkeleton:<hueso>`, así que **cualquier clip vale para
  cualquier modelo** sin depender de la jerarquía del GLB.
- Una sola librería, `animaciones_ual.res` (prefijo `ual/`), con los clips que
  usa el juego de ambas fuentes. Se regenera con `extraer_animaciones_ual.gd`;
  para usar un clip nuevo se añade a su lista `CLIPS_USADOS_*`.
- `test/integration/retarget_ual_test.gd` garantiza que las pistas del jugador
  resuelven en su modelo y que cada clip da la misma pose en el maniquí
  femenino y en el masculino.
- Para los enemigos, instanciar `ual1_standard.glb` trae dentro un
  `AnimationPlayer` con sus 46 clips (memoria de sobra en móvil). Al crear el
  enemigo, valorar importar una copia solo con la malla (`animation/import`
  desactivado), como ya ocurre con el maniquí femenino.

Clips útiles para specs futuras: `Melee_Hook` (+ `_Rec`, ya en la librería:
alternativa al ataque), OverhandThrow (lanzar para distraer), Hit_Chest /
Hit_Head / Hit_Knockback, Roll, Slide, ClimbUp_1m (en el GLB sin root motion;
la variante `_RM` no se importa), Interact, PickUp_Table, Push, Pistol_*,
LayToIdle.

## Controles

Un toque anda, un doble toque corre. El primer toque arranca ya (no se espera a
descartar el doble); el segundo convierte en carrera. Tocar al jugador lo para.
Pellizco y rueda hacen zoom; un gesto de dos dedos deshace la orden que dio el
primer dedo. Arrastrar un dedo (más de `umbral_arrastre` px) mueve la vista y
deshace igual la orden de su toque (también la parada de tocar al jugador); al
soltar un toque que ordenó, la vista vuelve a seguir al jugador. Botones táctiles a la derecha (atacar abajo, agacharse encima) que
pulsan acciones del `InputMap` y respetan la *safe area*; se muestran en
dispositivos táctiles o con `forzar_visible`. En móvil cada toque llega también
como clic emulado (`DEVICE_ID_EMULATION`), que se ignora.

| Acción | PC |
|---|---|
| andar / correr | clic / doble clic izquierdo |
| `cancelar_movimiento` | clic derecho o S |
| zoom | rueda |
| mover la vista | arrastrar con el botón izquierdo |
| `agacharse` | C o Ctrl izquierdo |
| `atacar` | Espacio |
| `debug_morir` / `debug_revivir` | K / R (solo builds de depuración) |

## Cámara

Perspectiva, ángulo y yaw fijos (el mapa siempre se lee igual), elevada y lejana
para ver mucho terreno: con *click and go* se decide adónde ir mirando la
pantalla. Sigue al jugador con suavizado corto y adelanta la vista hacia el
destino marcado, con tope. El zoom controla una sola cosa, la distancia
(multiplicativa, entre sus límites); por encima de `distancia_transicion` solo
cambia la distancia.
FOV bajo (30°, casi teleobjetivo) para que los muros converjan poco hacia el
punto de fuga, y sol sin giro (luz desde el sur, sombras rectas hacia el norte):
con FOV amplio o sombras en diagonal la vista parece torcida. La proyección
ortográfica quita toda convergencia pero aplana demasiado la escena.
Orientación de pantalla horizontal con sensor. La oclusión se resuelve sin mover la
cámara: el toque atraviesa lo que no es suelo (`SelectorDestino`) y la jugadora y
el destino tapados se ven como silueta (ver más abajo).

### Vista cercana sobre el hombro

El juego se juega en la vista elevada; si se acerca más allá de
`distancia_transicion` la cámara baja poco a poco hasta una tercera persona
sobre el hombro derecho, detrás de la jugadora, y recorre el mismo camino al
alejarse.

- **Transición `t`** (0 lejos, 1 en `distancia_minima`): lineal en escala
  logarítmica de la distancia (el pellizco la recorre a ritmo constante) y con
  `smoothstep`. Con `t` se interpolan inclinación, FOV, altura del foco,
  desplazamiento al hombro (derecha de la vista: la jugadora queda a la
  izquierda) y yaw; el adelanto hacia el destino se apaga. El tamaño aparente de
  la jugadora (∝ 1 / (d · tan(fov/2))) crece de forma monótona en todo el recorrido.
- **Estado suavizado, pose exacta**: se suavizan foco, distancia y yaw
  (`lerp_angle`); la pose se calcula con funciones estáticas puras
  (`calcular_foco`, `calcular_pose`, `transicion`, `giro_deseado`).
- **Yaw a la espalda**: el frente del objetivo es -Z, así que la cámara queda
  detrás con `yaw = objetivo.global_rotation.y`; el deseado es
  `lerp_angle(giro_fijo, yaw_objetivo, t)`. Con `t` intermedio y la jugadora
  mirando justo al sur, el camino corto del ángulo cambia de lado y la cámara la
  rodea: pendiente de validar jugando.
- **Colisión**: en `_physics_process` (el espacio físico solo es seguro ahí), una
  esfera barrida (`cast_motion`) del foco a la posición deseada da la fracción
  libre. Pesa según `t` (`lerp(1, libre, t)`): de lejos la oclusión la siguen
  resolviendo el toque que atraviesa y la silueta; de cerca la cámara no se mete
  en los muros. Se acerca al instante y se aleja con `suavizado_colision`.

### Arrastre: de traslación a giro

Arrastrar aparta la vista del seguimiento con un único movimiento para todo el
zoom: la cámara (con su foco) gira alrededor de un **pivote** que se acerca con
la transición `t`.

- **Horizontal**: eje vertical por un pivote delante del foco, a `r_h / t` de la
  cámara (`r_h`, distancia horizontal cámara-foco). Con `t = 0` está en el
  infinito: traslación pura (el mapa sigue al dedo). Con `t = 1` está en el foco:
  órbita alrededor de la jugadora. En medio, arco de curvatura `t / r_h`.
- **Vertical**: igual con la derecha de la vista como eje y el pivote bajo el
  foco: lejos, avanzar/retroceder sobre el suelo (con `1 / sin(inclinación)` para
  que el suelo siga al dedo); cerca, inclinación entre `inclinacion_minima` e
  `inclinacion_maxima`.
- Para un arrastre `s` (metros en el plano del foco, `2 · d · tan(fov/2) / alto`
  por píxel) el foco se desplaza `s · (1 − t)` y el ángulo cambia `s · t / radio`:
  la cámara recorre siempre `s`. `multiplicador_arrastre_cercano` escala `s` con
  `t` (1 lejos, para el agarre exacto).
- **Sentido**: con el pivote delante, agarrar el mapa en cenital lleva de forma
  continua a que de espaldas arrastrar a la derecha mire a la derecha y arriba
  mire arriba. Que de espaldas el escenario siguiera al dedo no puede ser
  continuo: a mitad del zoom la jugadora saldría del encuadre o el sentido se
  invertiría.
- **Estado**: el desvío (foco, yaw, inclinación) se suma a la pose sin suavizado;
  el seguimiento base sigue suavizado. El yaw es relativo a la espalda de la
  jugadora. El foco tiene tope (`desvio_maximo`).
- **Con el zoom solo se apaga, nunca crece**: al acercar, el foco se multiplica
  por `(1 − t_nuevo) / (1 − t_anterior)`; al alejar, yaw e inclinación por
  `t_nuevo / t_anterior`. No queda desvío invisible que aparezca al cambiar de
  zoom (ni vista de espalda lejos de la jugadora, ni mapa cenital girado).
- **Vuelta**: el desvío se mantiene al soltar (se puede explorar y luego tocar el
  destino visto). Al soltar un toque que dio una orden, `EntradaMundo` emite
  `recentrado_solicitado` y el desvío decae con `suavizado_recentrado`; un
  arrastre nuevo la detiene. Se pide al soltar, no al pulsar, porque al pulsar
  aún no se sabe si el gesto será un arrastre.

## Silueta tras la geometría

La jugadora y el anillo del destino se pintan como silueta de un solo tono donde
los tapa un muro, una cobertura o un bloque (`SiluetaOculta`, `core/graficos/`).
Stencil en dos pasadas:

- El material del objeto (`STENCIL_MODE_CUSTOM`, `STENCIL_FLAG_WRITE`,
  `COMPARE_ALWAYS`) escribe `REFERENCIA_STENCIL` donde se ve.
- Su `next_pass` es `silueta_oculta.gdshader`: sin prueba de profundidad,
  `stencil_mode read, write, compare_not_equal, 1` y `render_priority` 1. Pinta
  donde el objeto no se ve y marca el píxel al pintar: no tiñe las partes del
  propio cuerpo que se tapan entre sí, y las que se solapan tras el muro se
  pintan una sola vez (tono uniforme aunque la silueta sea semitransparente).
- Por qué no el preset `STENCIL_MODE_XRAY`: su pasada solo lee el stencil y el
  color se acumula en los solapes. `BaseMaterial3D` no deja leer y escribir en la
  misma pasada (se queda solo con escribir) y el preset regenera su pasada al
  cargar o duplicar el material.
- `SiluetaOculta` trabaja sobre copias de los materiales del modelo (los del GLB
  son compartidos), con una pasada para todo el modelo. Sirve igual para enemigos.
- Los materiales que escriben stencil van en la pasada de transparentes (orden de
  pintado de transparentes). El stencil es experimental en Godot: probar en móvil.

## Depuración

Contador de FPS (`features/depuracion/contador_fps`): `CanvasLayer` con un
`Label` arriba a la izquierda, dentro de la *safe area*, actualizado por un
`Timer` cada 0,5 s (no en `_process`). Solo en builds de depuración salvo
`forzar_visible`.

## Pendiente de validar jugando

Distancia de cámara, rango de zoom y ajustes de la vista cercana; sensibilidad
del arrastre de cerca, `umbral_arrastre` y tiempo de vuelta del desvío; agacharse como alternar o mantener; si
tocar a un guardia será "ir y atacar". El ataque es un puñetazo provisional
(`# HACK:` en `estado_atacar.gd`) hasta tener un clip de ataque sigiloso.
