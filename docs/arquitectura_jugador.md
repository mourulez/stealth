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
| `SelectorDestino` | Rayo desde la cámara: solo hay destino si el primer impacto es suelo navegable y hay navmesh cerca. | `core/entrada/` |
| `EntradaJugador` | Convierte órdenes y acciones del `InputMap` en una `IntencionJugador` por frame. | `core/entrada/` |
| `MaquinaEstados` + estados | Autoridad del estado. Valida transiciones con una tabla. | `features/jugador/fsm/` |
| `Jugador` | API física (`aplicar_movimiento`, `girar_hacia`, `matar`, `golpear`), gravedad y `move_and_slide`. Emite `estado_cambiado`, `orden_cambiada`, `murio`, `ataco`. | `features/jugador/` |
| `SeguidorRuta` | Envuelve el `NavigationAgent3D`; los estados no hablan con el agente. | `features/jugador/navegacion/` |
| `DetectorTecho` | ¿Cabe de pie? ¿Hay techo bajo delante en la ruta? | `features/jugador/` |
| `ControlAnimacionJugador` | Adaptador al `AnimationTree` (`viajar_a`, mezclas). El árbol solo refleja; nunca se lee estado de juego de él. | `features/jugador/animacion/` |
| `CamaraSeguimiento` | Sigue a un objetivo inyectado; posición calculada en funciones estáticas puras. | `features/camara/` |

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

UAL 2 Standard aún no está en el proyecto (pendiente del zip). Según el visor
oficial de Quaternius (dic 2026) trae 42 clips gratis: Chest_Open, ClimbUp_1m_RM,
Consume, Farm_Harvest, Farm_PlantSeed, Farm_Watering, Hit_Knockback,
Hit_Knockback_RM, Idle_FoldArms, Idle_Lantern, Idle_No, Idle_Rail,
Idle_Rail_Call, Idle_Shield, Idle_Shield_Break, Idle_TalkingPhone, LayToIdle,
Melee_Hook, Melee_Hook_Rec, NinjaJump_Idle, NinjaJump_Start, NinjaJump_Land,
OverhandThrow, Shield_Dash_RM, Shield_OneShot, Slide, Slide_Start, Slide_Exit,
Sword_Block, Sword_Dash_RM, Sword_Regular_A, Sword_Regular_A_Rec,
Sword_Regular_B, Sword_Regular_B_Rec, Sword_Regular_C, Sword_Regular_Combo,
TreeChopping, Walk_Carry, Yes, Zombie_Idle, Zombie_Scratch, Zombie_Walk_Fwd.
Al importarlo: comprobar esta lista, que comparte esqueleto con UAL 1 y añadirlo
a `extraer_animaciones_ual.gd`. `Melee_Hook` es alternativa al ataque.

Clips útiles para specs futuras: OverhandThrow (lanzar para distraer),
Hit_Chest / Hit_Head / Hit_Knockback, Roll, Slide, ClimbUp_1m_RM, Interact,
PickUp_Table, Push, Pistol_*, LayToIdle.

## Controles

Un toque anda, un doble toque corre. El primer toque arranca ya (no se espera a
descartar el doble); el segundo convierte en carrera. Tocar al jugador lo para.
Pellizco y rueda hacen zoom; un gesto de dos dedos deshace la orden que dio el
primer dedo. Botones táctiles a la derecha (atacar abajo, agacharse encima) que
pulsan acciones del `InputMap` y respetan la *safe area*; se muestran en
dispositivos táctiles o con `forzar_visible`. En móvil cada toque llega también
como clic emulado (`DEVICE_ID_EMULATION`), que se ignora.

| Acción | PC |
|---|---|
| andar / correr | clic / doble clic izquierdo |
| `cancelar_movimiento` | clic derecho o S |
| zoom | rueda |
| `agacharse` | C o Ctrl izquierdo |
| `atacar` | Espacio |
| `debug_morir` / `debug_revivir` | K / R (solo builds de depuración) |

## Cámara

Perspectiva, ángulo y yaw fijos (el mapa siempre se lee igual), elevada y lejana
para ver mucho terreno: con *click and go* se decide adónde ir mirando la
pantalla. Sigue al jugador con suavizado corto y adelanta la vista hacia el
destino marcado, con tope. El zoom cambia solo la distancia, entre sus límites.
Orientación de pantalla horizontal con sensor. Pendiente para otra spec: desplazar
la cámara libremente con dos dedos y tratar la oclusión.

## Pendiente de validar jugando

Distancia de cámara y rango de zoom; agacharse como alternar o mantener; si
tocar a un guardia será "ir y atacar". El ataque es un puñetazo provisional
(`# HACK:` en `estado_atacar.gd`) hasta tener un clip de ataque sigiloso.
