# Quaternius Universal Animation Library: inventario

Generado por `res://herramientas/extraer_animaciones_ual.gd`. No editar a mano.

## Origen y licencia

- UAL 1 Standard (gratuita, CC0), versión `Standard-1.0` de la Godot Asset Store (`store.godotengine.org/asset/quaternius/universal-animation-library/`). Se usa `Godot/AnimationLibrary_Godot_Standard.glb`, copiado como `ual1/ual1_standard.glb`.
- UAL 2 Standard (gratuita, CC0), zip `Universal Animation Library 2[Standard].zip` de la página de Quaternius en itch.io. Se usa `Unreal-Godot/UAL2_Standard.glb` (sin root motion), copiado como `ual2/ual2_standard.glb`. La variante `UAL2_Standard_RM.glb` no se importa.
- Maniquí femenino: `Female Mannequin/Unreal-Godot/Mannequin_F.glb` del zip de UAL 2, copiado como `maniqui_f/maniqui_f.glb` (sin clips: usa los de la librería).
- Licencia (CC0): `assets/personajes/quaternius_ual/LICENSE_quaternius.txt`.

## Comprobaciones

- UAL 1: malla `Mannequin`, 1.83 m de alto; esqueleto `GeneralSkeleton` con 53 huesos.
- UAL 2: malla `Mannequin`, 1.83 m de alto; esqueleto `GeneralSkeleton` con 65 huesos.
- maniquí F: malla `Mannequin_F`, 1.81 m de alto; esqueleto `GeneralSkeleton` con 65 huesos.
- Retarget a `SkeletonProfileHumanoid` (`mapa_huesos_ual1.tres` para el rig Rigify de UAL 1, `mapa_huesos_ual2.tres` para el de UAL 2 y el maniquí F). Las pistas quedan como `%GeneralSkeleton:<hueso del perfil>`, independientes de la jerarquía.
- En UAL 2 se quitan las pistas de huesos sin mapear (`*_leaf_*`, puntas de dedos y pies): el perfil y el maniquí de UAL 1 no los tienen.
- Reposo UAL 1 frente a UAL 2: diferencia máxima entre huesos del perfil de 0.0 mm
  (mismo esqueleto con otros nombres).
- Reposo maniquí F frente a UAL 2: diferencia máxima de 93.4 mm
  (proporciones femeninas; la pose de cada clip es la misma: ver `test/integration/retarget_ual_test.gd`).
- Root motion: los clips usados vienen en el sitio; el movimiento lo manda el `CharacterBody3D`.
- Al importar, Godot quita el sufijo `_Loop` y activa el bucle (p. ej. `Walk_Loop` → `Walk`).

## Librería `animaciones_ual.res`

Prefijo `ual/` en el `AnimationPlayer`. Para añadir un clip: ponerlo en `CLIPS_USADOS_*` de la herramienta y volver a ejecutarla.

## Clips de UAL 1 (46)

Diferencias con la lista del visor oficial:

- En el GLB y no en el visor: `A_TPose`, `Punch_Enter`.
- En el visor y no en el GLB: ninguno.

| Clip | Duración (s) | Bucle | En la librería |
|---|---|---|---|
| A_TPose | 0.167 | no |  |
| Crouch_Fwd | 2.000 | sí | sí |
| Crouch_Idle | 2.933 | sí | sí |
| Dance | 1.000 | sí |  |
| Death01 | 2.400 | no | sí |
| Driving | 1.667 | sí |  |
| Fixing_Kneeling | 5.200 | no |  |
| Hit_Chest | 0.333 | no |  |
| Hit_Head | 0.433 | no |  |
| Idle | 2.500 | sí | sí |
| Idle_Talking | 2.933 | sí |  |
| Idle_Torch | 1.267 | sí |  |
| Interact | 2.000 | no |  |
| Jog_Fwd | 0.933 | sí | sí |
| Jump | 2.500 | sí |  |
| Jump_Land | 1.267 | no |  |
| Jump_Start | 1.333 | no |  |
| PickUp_Table | 0.833 | no |  |
| Pistol_Aim_Down | 0.167 | no |  |
| Pistol_Aim_Neutral | 0.167 | no |  |
| Pistol_Aim_Up | 0.167 | no |  |
| Pistol_Idle | 1.667 | sí |  |
| Pistol_Reload | 1.667 | no |  |
| Pistol_Shoot | 0.633 | no |  |
| Punch_Cross | 1.000 | no | sí |
| Punch_Enter | 0.867 | no |  |
| Punch_Jab | 0.867 | no | sí |
| Push | 2.667 | sí |  |
| Roll | 1.467 | no |  |
| Roll_RM | 1.467 | no |  |
| Sitting_Enter | 1.300 | no |  |
| Sitting_Exit | 1.033 | no |  |
| Sitting_Idle | 1.667 | sí |  |
| Sitting_Talking | 2.933 | sí |  |
| Spell_Simple_Enter | 0.533 | no |  |
| Spell_Simple_Exit | 0.433 | no |  |
| Spell_Simple_Idle | 2.100 | sí |  |
| Spell_Simple_Shoot | 0.500 | no |  |
| Sprint | 0.667 | sí | sí |
| Swim_Fwd | 1.333 | sí |  |
| Swim_Idle | 3.333 | sí |  |
| Sword_Attack | 1.533 | no |  |
| Sword_Attack_RM | 1.533 | no |  |
| Sword_Idle | 1.667 | no |  |
| Walk | 1.333 | sí | sí |
| Walk_Formal | 1.333 | sí |  |

## Clips de UAL 2 (43)

Diferencias con la lista del visor oficial:

- En el GLB y no en el visor: `A_TPose`, `ClimbUp_1m`, `Shield_Dash`, `Sword_Dash`, `Sword_Heavy_Combo`.
- En el visor y no en el GLB: `ClimbUp_1m_RM`, `Hit_Knockback_RM`, `Shield_Dash_RM`, `Sword_Dash_RM`.

| Clip | Duración (s) | Bucle | En la librería |
|---|---|---|---|
| A_TPose | 2.500 | no |  |
| Chest_Open | 1.367 | no |  |
| ClimbUp_1m | 0.667 | no |  |
| Consume | 1.333 | no |  |
| Farm_Harvest | 2.500 | no |  |
| Farm_PlantSeed | 2.767 | no |  |
| Farm_Watering | 3.800 | no |  |
| Hit_Knockback | 0.833 | no |  |
| Idle_FoldArms | 2.500 | sí |  |
| Idle_Lantern | 2.500 | sí |  |
| Idle_No | 2.500 | sí |  |
| Idle_Rail | 2.500 | sí |  |
| Idle_Rail_Call | 2.500 | no |  |
| Idle_Shield | 2.500 | sí |  |
| Idle_Shield_Break | 1.067 | no |  |
| Idle_TalkingPhone | 2.933 | sí |  |
| LayToIdle | 1.533 | no |  |
| Melee_Hook | 0.467 | no | sí |
| Melee_Hook_Rec | 0.600 | no | sí |
| NinjaJump_Idle | 2.000 | sí |  |
| NinjaJump_Land | 1.267 | no |  |
| NinjaJump_Start | 0.967 | no |  |
| OverhandThrow | 1.333 | no |  |
| Shield_Dash | 1.100 | no |  |
| Shield_OneShot | 0.833 | no |  |
| Slide | 2.000 | sí |  |
| Slide_Exit | 0.500 | no |  |
| Slide_Start | 0.833 | no |  |
| Sword_Block | 1.233 | no |  |
| Sword_Dash | 1.567 | no |  |
| Sword_Heavy_Combo | 4.333 | no |  |
| Sword_Regular_A | 0.433 | no |  |
| Sword_Regular_A_Rec | 0.967 | no |  |
| Sword_Regular_B | 0.533 | no |  |
| Sword_Regular_B_Rec | 1.033 | no |  |
| Sword_Regular_C | 2.000 | no |  |
| Sword_Regular_Combo | 3.000 | no |  |
| TreeChopping | 0.967 | sí |  |
| Walk_Carry | 2.000 | sí |  |
| Yes | 2.500 | no |  |
| Zombie_Idle | 1.333 | sí |  |
| Zombie_Scratch | 1.800 | no |  |
| Zombie_Walk_Fwd | 1.333 | sí |  |
