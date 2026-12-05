# AGENTS.md — Guía para agentes de IA y colaboradores

Punto de entrada obligatorio para cualquier agente (Claude, opencode...) o
persona que continúe el proyecto. Describe **solo el estado vigente**. El
historial de cambios (por qué se decidió cada cosa) está en `CHANGELOG.md`.

Documentos relacionados:
- `CHANGELOG.md`: historial numerado de cambios (ítems 1-90+). Añade ahí cada
  cambio terminado.
- `DISENO_NIVELES.md`: reglas generales de diseño (R1-R12), principios,
  mecánicas, estructuras y ficha de los niveles 21-40.
- `GUIA_DISENO_VISUAL.md`: silueta, color, avisos de ataque, accesibilidad.
- `EDITAR_NIVELES.md`: cómo editar niveles a mano en el editor de Godot.
- `README.md`: descripción para jugadores y cómo ejecutar.
- `PUBLICAR.md`: cómo subir el juego a itch.io.
- `.opencode/agent/*.md`: subagentes por área (ver sección 8).

---

## 1. Qué es este proyecto

Videojuego 2D de plataformas **lineal y contrarreloj** hecho con **Godot 4.7
(GL Compatibility) y GDScript puro** (sin librerías externas). Inspirado en
Super Mario Bros.: saltos, enemigos, trampas, controles (banderas) y final.

- **40 niveles jugables** en 8 zonas de 5 niveles. Zonas: 1 PRADERAS Y COLINAS (1-5), 2 RUINAS ANTIGUAS
  (6-10), 3 DESIERTO (11-15), 4 CAVERNAS Y MINAS (16-20), 5 TORRES Y ALTURAS
  (21-25), 6 FORTALEZA MEDIEVAL (26-30), 7 LABORATORIO Y TECNOLOGÍA (31-35),
  8 VOLCÁN Y FINAL (36-40).
- Los niveles se nombran siempre "zona-nivel" (3-4) en los textos del jugador.
- **Juego sin combate del jugador**: no hay ataque ni objetos utilizables.
  El jugador esquiva; en la zona 6 algunos enemigos con candado caen al activar
  sus palancas.
- Los niveles 1-30 se probaron a mano y se completan dentro de los 70 s
  (2026-11-27). Ajustes puntuales de 21-30: pendientes de las notas del usuario.
  Los niveles 31-40 (2026-12-01/02) solo pasaron las pruebas automáticas: falta
  jugarlos y ajustar a mano.

**Proyecto editable**: esta carpeta (`Juego_Editable`) es una copia de `Juego`
en la que **los niveles son escenas normales editables en el editor**
(`scenes/levels/level_*.tscn`, `baked = true`). Ver sección 5 y
`EDITAR_NIVELES.md`. Tiene repositorio git propio con remoto en GitHub.

## 2. Cómo ejecutar

Motor (no está en el PATH):
`C:\Users\Usuario\Downloads\Godot_v4.7.2-stable_win64_console.exe`

- Editor: ejecutar el exe y abrir la carpeta. Juego: `--path . res://scenes/ui/main_menu.tscn`
- Tras crear/renombrar scripts o escenas (class_name, .uid): `--headless --path . --import`
- **Suite de tests** (todos deben pasar antes de cerrar un cambio):
  `powershell -File tools/run_tests.ps1 -Jobs 4` (~4 min, 79 tests).
  Opciones: `-Filter "*enemy*"`, `-NoRetry`. Reintenta en serie los fallos y
  marca INTERMITENTE los que solo fallan en paralelo; informe en
  `tests/last_run.txt`. Un test suelto:
  `--headless --path . --script res://tests/<test>.gd`.
- Cada test es un script `SceneTree` que imprime `[OK]`/`[FALLO]` y sale con
  0/1. En headless `SaveGame` no lee ni escribe disco.
- **Exportar** (plantillas 4.7.2 instaladas):
  `--headless --path . --export-release "Windows Desktop"` → `dist/PlataformasRoguelite.exe`
  (PCK embebido, ~110 MB; `dist/` no se versiona). El desbloqueo de pruebas
  se apaga solo en el exportado.
- **Exportar web**: `--export-release "Web"` → `dist/web/` (sin hilos; en el
  navegador se ocultan los botones de cerrar). No cambiar `config/name`: de él
  depende la carpeta de las partidas guardadas.
- **Integración continua**: `.github/workflows/tests.yml` descarga Godot
  4.7.2 para Linux y corre la suite con `tools/run_tests.sh` en cada push y
  pull request (en Linux/macOS: `GODOT=/ruta/godot tools/run_tests.sh [filtro]`).

## 3. Reglas de juego vigentes

| Sistema | Valor actual |
| --- | --- |
| Vida | 3 golpes; daño normal = 1 golpe; >= 9999 = letal (pozos, cronómetro) |
| Contacto con enemigos | Los no voladores dañan solo con el torso (hasta 10 px por debajo de la coronilla): se puede pisar su cabeza. Murciélagos, drones y orbes dañan con toda su zona. Los ataques (lanza, proyectiles, ondas) no cambian |
| Invulnerabilidad tras golpe | 0,5 s (`PlayerStats.invulnerability_time`) |
| Vidas por nivel | 3. Al morir se reaparece en el último control con vida completa |
| Reaparecer | Enemigos, proyectiles, trampas y objetos sujetables vuelven a su estado inicial al morir y otra vez al reaparecer (`_reset_hazards`). Los enemigos derrotados (zona 6) siguen derrotados |
| Curas | Dos por nivel, hacia el 30 % y el 70 % del recorrido (el 7-5 no tiene). Tras hornear un nivel: `tools/place_herbs.gd -- N` |
| Puntos de control | Un control por nivel (el 5-5 tiene tres: al reaparecer 30/40/50 s según las banderas activadas, `respawn_times_by_flags`), salvo 6-3 (nivel 28) y 6-4 (nivel 29), que no tienen (`LevelDesignRules.NO_CHECKPOINT_LEVELS`): ahí se reaparece en el inicio |
| Cronómetro | 70 s por nivel (el 6-3, 90 s). Al activar un control, si quedan menos de 30 s la cuenta sube a 30 s. Al reaparecer vuelve al tiempo que quedaba al activar el control (sin control: límite completo). El tiempo real (`elapsed`) sigue contando y decide la medalla |
| Sin vidas | Pantalla de muerte: reintentar nivel / empezar la zona / volver a la zona 1 / menú / salir |
| Tiempo agotado | Vuelve al nivel 1 |
| Medallas | Oro / plata calculadas por longitud de ruta (`MedalRules.thresholds_for_route`); bronce = 70 s |
| Desbloqueo | La zona n+1 se abre al completar todos los niveles de la zona n seguidos en una pasada. `SaveGame.DEV_UNLOCK_ALL` abre todo solo al ejecutar desde el editor |
| Movimiento | Corre siempre (532 px/s); salto 125 px + doble salto siempre disponible (~312 px con ambos); S/abajo: caída rápida (clavado si se mantiene al aterrizar) |
| Impulso (Tab) | 0,135 s (~154 px), enfriamiento 0,4 s; no gasta el doble salto; atraviesa enemigos y proyectiles (intangible + 0,15 s), no trampas ni pozos |
| Botones y palancas (zona 6) | Funcionan igual (canal `channel`). Convención: un BOTÓN para un cambio inmediato (puerta, resorte que aparece, puente que baja, gravedad, portal) y varias PALANCAS para un cambio mayor (pared, grupo de plataformas). `ChannelReveal` hace aparecer/desaparecer nodos (`targets`) al cumplirse un canal |
| Objetos sujetables (zona 6) | Desde 2026-12-05 los niveles solo usan el RESORTE (salto x1,55; tiene 3 cargas que solo gasta el doble salto, no el salto desde el suelo; reaparece a los 8 s). La caja y la roca siguen en `GrabItem` pero no se colocan en ningún nivel: Ctrl no hace nada y los enemigos ya no se derrotan con rocas (solo con candado de palancas) |
| Enemigos (2026-12-03) | Torreta cada 1,5 s y atraviesa su plataforma; bruto lanza cada 2 s siempre hacia el jugador; aspirador: objeto cada 1,5 s; perseguidores (a pie 117 px/s; flotantes y orbe un 30 % más rápidos), catapultas con abanico de 4 rocas que atraviesan plataformas, el orbe vertical y las rocas del bruto atraviesan plataformas, águilas en 5-4, bobina Tesla (31-35) y escupelava (36-40) |
| Decorado y terreno | `ThemeDecor` (un nodo por escena, tema elegible) en las zonas 2-8 (menos 2-1 a 2-4, 3-1 y 3-2); los temas de 27-40 viven en `LateThemes`; `Platform.slippery` (4-1); `Stalactite` (4-1 y 4-5; sus esquirlas son solo animación); `FrontClouds` (5-4) |
| Rocas que caen | Invisibles e inofensivas hasta que arrancan (solo se ve la marca) |
| Puzles (zona 6) | 6-1, 6-3 y 6-5 piden palancas además de los botones; al subir un puente solo se reinician los botones |
| HUD / info | Tres diseños según el cielo (`HudTheme`); INFO DE NIVEL en la selección abre una ficha leída de la escena (`LevelGuide`: añadir ahí cada mecánica nueva). `KeySign` (6-3): cartel que apunta a una llave y se tacha |
| Unidad | 1 J = 48 px (altura del jugador; ancho 30 px), `GameUnits` |

Controles (reconfigurables en Opciones): A/D o flechas mover · Espacio saltar
· S/abajo caer rápido · Tab impulso · Enter pausa (`use_item`/Ctrl sigue definido pero oculto y sin efecto). Mando (fijo,
`GamepadBindings`): stick/DPAD, A saltar, X impulso, Start pausa (Y sigue unido a `use_item`, sin efecto). No existen
las acciones `attack`, `run`, `item_1`, `item_2` ni `inventory` (lo verifican
`no_combat_smoke_test` y `player_smoke_test`).

### Nivel 51 (bonus)

`scenes/bonus/bonus_level.tscn` + `scripts/bonus/`. No es un nivel de
`LevelRegistry` ni una escena horneada: `BonusPlan` sortea el mapa con una
semilla fija (`SEED`; el mismo en cada intento) y `BonusBuilder` construye las
secciones alrededor del jugador y libera las lejanas (600 000 px no caben en
una escena). No usa `TestLevel` ni guarda marcas. Una vida, sin curas, sin
controles, sin cronómetro límite. Se desbloquea con `SaveGame.finish_game()`
(`bonus_unlocked`). Una mecánica nueva para él = un tipo en `BonusPlan.SECTIONS`
y su función `_<tipo>` en `BonusBuilder`. Test: `bonus_level_smoke_test`.
El protagonista es un pulpo (`assets/player/*.svg`).

## 4. Arquitectura

```
project.godot   # input map + capas físicas: 1 World, 2 Player, 3 Enemies, 4 PlayerAttack (sin uso)
scenes/
  levels/level_<n>.tscn       # LOS 40 NIVELES (horneados, editables). Raíz = TestLevel
  levels/generated/*.tscn     # versiones generadas por código (solo para hornear niveles nuevos)
  levels/test_level.tscn      # base histórica de los niveles 1-8
  player/ enemies/ pickups/ world/ decor/ camera/ fx/
  ui/   # main_menu, level_hud (HUD compartido), pause_overlay, level_results,
        # game_complete, control_guide
scripts/
  core/     # save_game (SaveGame), level_registry (LevelRegistry: 8 zonas x 5),
            # run_timer, medal_rules, game_units, gamepad_bindings,
            # draw_layers (orden de dibujo)
  player/   # player.gd, player_stats.gd (PlayerStats en resources/player/)
  combat/   # health.gd
  camera/   # horizontal_camera.gd (follow_y, límites, shake)
  enemies/  # TrainingDummy (base) -> Walker, Ranged (mago) -> Spread (arquero),
            # Brute, Slug, Spearman, Orb, BlastJumper; FlyingEnemy + FlyingSpawner;
            # SkySentry, VacuumSentry; EnemyProjectile, ThrownBoulder, ShockWave;
            # EnemySenses (percepción); EnemyVisualVariant (nivel 7)
  world/    # Platform (asset modular: STATIC/HORIZONTAL/CIRCULAR/SPIKED/ROTATING,
            # cinta con conveyor_speed), MovingPlatform, Hazard (máquina de estados)
            # y sus trampas, GimmickZone y sus zonas, palancas/botones/compuertas,
            # objetos sujetables, portal, controles, rocas...
  levels/   # test_level.gd (controlador común de TODOS los niveles),
            # level_design_rules.gd (reglas R1-R12), platform_spacing.gd,
            # level_rules.gd (baja gravedad...), kits (level_kit, cave_kit,
            # tower_kit, fortress_kit, lab_kit, volcano_kit) y generadores
            # *_layout.gd (histórico)
  ui/ audio/ fx/ decor/ tools/ (level_baker.gd)
tools/      # run_tests.ps1, bake_levels.gd, level_metrics.gd, soak_levels.gd,
            # add_enemies.gd, overlap_report.gd, fix_overlaps.gd
tests/      # smoke tests headless, uno por sistema
resources/  # player_stats.tres, level_config.gd, world_config.gd
```

Contratos (no renombrar sin actualizar scripts y tests): nodos `Player`,
`ExitPortal`, `Camera`, `HUD/...` de cada nivel; grupos `player`, `enemies`,
`checkpoints`, `exit_portals`, `healing_pickups`, `spikes`, `hazards`,
`gimmick_zones`, `levers`, `keys`, `grab_items`, `enemy_projectiles`;
meta `start_point` del nivel.

Orden de dibujo (`DrawLayers`): decoración <= -6, sierras -2, trampas y
objetos apoyados -1 (su base queda tapada), suelo/plataformas/jugador/enemigos 0.

## 5. Niveles: fuente de verdad y horneado

- **Las escenas horneadas `scenes/levels/level_<n>.tscn` son la fuente de
  verdad.** El juego, los tests y el editor usan esas escenas, y el usuario las
  edita a mano.
- Los generadores `scripts/levels/*_layout.gd` de los niveles ya construidos
  son **histórico**: varios ya no coinciden con su escena (niveles 2, 3, 22,
  25-29 tras aplicar R1). No se re-hornean.
- `tools/bake_levels.gd -- N` se niega a sobrescribir una escena que ya
  existe salvo con `--force`. Flujo para un nivel NUEVO: escribir su
  `*_layout.gd` con los kits, hornearlo UNA vez, registrarlo en
  `LevelRegistry`, y a partir de ahí editar solo la escena.
- Todas las trampas y mecánicas tienen escena en `scenes/world/` (o
  `scenes/enemies/`) para arrastrarlas en el editor; los kits las crean por
  código con los mismos scripts.

## 6. Estado actual

- 40 niveles jugables (zonas 1-8), todos de 70 s; 1-30 probados a mano.
- Nivel 51 bonus (2026-12-04): solo pruebas automáticas, falta jugarlo.
- Suite verde (70+ smoke tests). Redes de seguridad sobre todos los niveles:
  `project_integrity`, `all_levels`, `critical_path` (incluye las reglas
  R1-R12), `performance_budget` y `platform_spacing`.
- Rendimiento: ningún nivel añade más de ~0,6 ms por fotograma (headless).
- `dist/PlataformasRoguelite.exe` exportado el 2026-12-02 con los 40 niveles
  (local, copia en el escritorio del usuario; re-exportar tras cada cambio que
  se quiera distribuir).

## 7. Próximos pasos

1. **Ajustes puntuales de los niveles 21-30** según las notas del usuario.
2. **Zona 7 — LABORATORIO (31-35)**: construida (2026-12-01) con `LabKit`;
   falta jugarla y ajustarla a mano (tiempos de láser, dificultad, variedad).
   Herramientas: `tools/level_metrics.gd` (métricas por nivel),
   `tools/soak_levels.gd` (corre cada nivel buscando errores) y
   `tools/add_enemies.gd` (refuerza niveles con pocos enemigos).
3. Zonas 7 y 8 miden ahora ~16 600 / 15 800 px, con caminos superiores en 7-4, 8-3 y 8-4 (`LabKit.skyway`); falta jugarlas.
4. **Zona 8 — VOLCÁN (36-40)**: construida (2026-12-02) con `VolcanoKit` y la
   misma filosofía que la zona 7 (tramos de fuego de 3 200 px con una plataforma
   segura central y amenazas 1..5, R12, métricas de referencia); falta jugarla.
   Mecánicas: géiser, plataforma que se hunde, suelo de lava, muro de lava que
   persigue (8-5); enemigo: elemental de fuego. Ver `DISENO_NIVELES.md`.
5. **Publicación**: créditos ampliados y re-exportar `dist/` al cerrar cada zona.

## 8. Convenciones y reglas para agentes

- Idioma: código y nombres en inglés; **comentarios de documentación en
  español** (docstring `##` al inicio de cada archivo con su rol; cambios
  relevantes anotados con fecha y motivo).
- Desarrollo incremental: una mecánica por vez, probada antes de seguir. No
  reescribir código existente sin explicar qué cambia y por qué.
- **Rollback por cambio**: antes de empezar, árbol limpio y tag
  `rollback/AAAA-MM-DD-NN-antes-<desc>`; al terminar con la suite en verde,
  commit + tag `rollback/AAAA-MM-DD-NN-<desc>`. Nunca borrar ni mover tags.
  Push solo cuando lo pida el usuario (`git push origin main --tags`).
- **Antes de cerrar un cambio**: suite completa en verde, entrada nueva en
  `CHANGELOG.md` y actualizar las secciones de este archivo que cambien.
- Tests: patrón `_check(condición, mensaje)` + `_wait_physics(frames)`; al
  añadir funcionalidad, añadir/actualizar su test. Un test intermitente es un
  bug del test.
- Niveles: cumplir las reglas R1-R12 de `DISENO_NIVELES.md` (las comprueba
  `critical_path_smoke_test`) y editar la escena horneada, no el generador.
  Regla general al crear enemigos: lejos del punto de inicio y de los
  controles (R1 + R2 + R10, `LevelDesignRules.enemy_spawn_violations()`; avisa también al hornear y en el
  editor).
- Al cruzar el portal el nivel se congela (`TestLevel._freeze_level`:
  enemigos, proyectiles y trampas) y `Player.goal_reached` anula los golpes.
- Trampas conocidas: Area2D tarda 3-4 frames en detectar tras teletransportar;
  usar `is_instance_valid` con nodos liberados; las lambdas capturan números
  por valor; `set_deferred` de colisiones exige esperar un frame; al parchear
  archivos conserva sus finales de línea (hay archivos LF y CRLF).
- **Subagentes** (`.opencode/agent/`): `player-survival` (jugador, vidas,
  daño, reaparición, cámara), `levels-world` (niveles, plataformas, controles,
  portal, reglas de diseño), `enemies-hazards` (IA, proyectiles, trampas),
  `ui-flow` (menús, HUD, pausa, resultados), `audio-fx` (música, sonido,
  partículas), `core-save` (guardado, desbloqueo, ajustes) y `testing`
  (suite y automatización). Todos leen este archivo y corren la suite.
