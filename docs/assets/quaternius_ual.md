# Quaternius Universal Animation Library: inventario

Generado por `res://herramientas/extraer_animaciones_ual.gd`. No editar a mano.

## Origen y licencia

- UAL 1 Standard (gratuita, CC0), versión `Standard-1.0` de la Godot Asset Store
  (`store.godotengine.org/asset/quaternius/universal-animation-library/`).
  Se usa `Godot/AnimationLibrary_Godot_Standard.glb`, copiado como `ual1/ual1_standard.glb`.
- UAL 2 Standard: **pendiente de descarga** (itch.io no permite automatizarla).
- Licencia: `assets/personajes/quaternius_ual/LICENSE_quaternius.txt`.

## Comprobaciones

- Maniquí: sí, malla `Mannequin` dentro del GLB, 1.83 m de alto (sin corregir escala).
- Esqueleto: 53 huesos, retarget a `SkeletonProfileHumanoid` con `mapa_huesos_ual.tres`;
  el nodo pasa a llamarse `GeneralSkeleton` y las pistas usan nombres del perfil.
- Comparación de esqueletos UAL 1 / UAL 2: pendiente (falta UAL 2).
- Root motion: los clips de locomoción vienen en el sitio (variantes `_RM` aparte);
  el movimiento lo manda el `CharacterBody3D`.
- Al importar, Godot quita el sufijo `_Loop` y activa el bucle (p. ej. `Walk_Loop` → `Walk`).

## Diferencias con la lista del visor (spec 2.2)

- Clips de más en el GLB: `A_TPose`, `Punch_Enter`.
- Clips de la lista que faltan: ninguno.

## Clips de UAL 1 (46)

| Clip | Duración (s) | Bucle | En `animaciones_ual1.res` |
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
