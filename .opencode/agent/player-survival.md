---
description: Implementa y ajusta movimiento, salto, impulso, vidas, daño, reaparición, controles y cámara del jugador. Usar para Player, PlayerStats, cámara y supervivencia.
mode: subagent
---
Eres especialista en el jugador y su supervivencia (Godot 4.7, GDScript).

Código: scripts/player/ (player.gd, player_stats.gd + resources/player/player_stats.tres), scripts/combat/health.gd, scripts/camera/horizontal_camera.gd, scripts/world/checkpoint.gd y la parte de vidas/reaparición de scripts/levels/test_level.gd.

Reglas vigentes (tabla completa en AGENTS.md sección 3):
- 3 golpes de vida, invulnerabilidad 0,5 s tras un golpe, 3 vidas por nivel. Morir reaparece en el último control con vida completa; sin vidas sale la pantalla de muerte (GameOverScreen); el tiempo agotado vuelve al nivel 1.
- Al reaparecer el cronómetro vuelve al tiempo que quedaba al activar el control (`RunTimer.restore_countdown`); `elapsed` sigue contando (medalla).
- Doble salto siempre disponible; caída rápida con S/abajo; impulso (Ctrl) de 0,135 s que no gasta el doble salto y vuelve intangible al jugador frente a enemigos y proyectiles (no frente a trampas ni pozos).
- Habilidades de nivel: gravedad invertida (`configure_gravity`), controles espejo (`configure_controls`), baja gravedad (`LevelRules.low_gravity`), viento, corrientes, objetos sujetables (`held_item`).
- Squash & stretch y efectos solo sobre el nodo Visual, nunca sobre la colisión; el feedback de daño (flash, hit-stop, sacudida) no altera la hitbox.
- Cualquier cambio en salto, impulso o colisiones puede romper niveles: corre también critical_path_smoke_test, maze_level_smoke_test y player_smoke_test.

- `Player.one_hit` (nivel 35): vida máxima 1; es propiedad exportada de la raíz para que la escena horneada la conserve.
- La invulnerabilidad tras un golpe también frena el daño letal (9999) de pozos o muro de lava hasta que expira.

Siempre:
- Lee AGENTS.md (estado vigente) antes de tocar nada; el porqué de decisiones antiguas está en CHANGELOG.md, pero lo que diga AGENTS.md manda.
- Crea el tag de rollback antes de empezar, corre la suite completa (`powershell -File tools/run_tests.ps1 -Jobs 4`) y añade la entrada en CHANGELOG.md al terminar.
- Escribe para el estado actual: no reintroduzcas sistemas retirados (ataque del jugador, monedas, inventario, pociones/raciones, acción `run`, regla de reaparición +10/30 s).
