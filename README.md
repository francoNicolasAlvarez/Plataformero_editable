# Plataformero

Videojuego 2D de plataformas lineal y contrarreloj hecho con **Godot 4.7
(GL Compatibility)** y GDScript. La jugabilidad está inspirada en Super Mario
Bros.: saltos, enemigos, trampas y controles (banderas). Hay **40 niveles
jugables en 8 zonas**.

## Jugar

Desde el editor de Godot 4.7:

```
Godot_v4.7.2-stable_win64_console.exe --path .
Godot_v4.7.2-stable_win64_console.exe --path . res://scenes/ui/main_menu.tscn
```

Para tener un ejecutable de Windows, expórtalo (ver *Desarrollo*): se genera
`dist/PlataformasRoguelite.exe` (~110 MB, no necesita Godot). La carpeta
`dist/` no se sube al repositorio.

## Objetivo y reglas

Atraviesa los niveles hasta el final del juego. Cada nivel:

- Es una **prueba contrarreloj de 70 segundos**. El HUD muestra el tiempo
  restante, el tiempo real invertido y la medalla proyectada (oro, plata o
  bronce, calculadas según la longitud del recorrido).
- Da **tres vidas**. El jugador aguanta tres golpes y es invulnerable 0,5 s
  tras cada golpe. Al morir reapareces en el control (bandera) activado, con
  la vida completa y el tiempo que quedaba al activarlo; el tiempo real sigue
  contando para la medalla.
- Sin vidas aparece la pantalla de muerte: reintentar el nivel, empezar la
  zona, volver a la zona 1, ir al menú o salir. Si se agota el tiempo, la
  partida vuelve al nivel 1.

Al completar un nivel se muestran el tiempo, la medalla, las muertes y la mejor
marca. Los niveles se nombran "zona-nivel" (por ejemplo, 3-4). **Una zona se
desbloquea al completar seguidos, en una misma pasada, todos los niveles de la
anterior**; cualquier nivel desbloqueado se puede practicar suelto desde
SELECCIÓN DE NIVEL.

## Zonas

| Zona | Niveles | Ideas principales |
| --- | --- | --- |
| 1 · Praderas y colinas | 1-5 | Pozos, plataformas móviles, sierras, granja nocturna, gran pozo, cielo con voladores, fortaleza con centinela |
| 2 · Ruinas antiguas | 6-10 | Gravedad invertida (7), controles espejo (8), rocas que caen, bruto lanzarrocas, babosas |
| 3 · Desierto | 11-15 | Viento, lanceros, orbes perseguidores, saltadores explosivos, oasis de plataformas móviles |
| 4 · Cavernas y minas | 16-20 | Plataformas que se derrumban, respiraderos de vapor, zonas a oscuras, derrumbe final |
| 5 · Torres y alturas | 21-25 | Laberinto vertical, corrientes ascendentes, plataformas temporizadas, cintas, prensas de púas, baja gravedad, ciudadela con palancas |
| 6 · Fortaleza medieval | 26-30 | Puentes levadizos, botones, cañones, catapultas, gravedad invertida por zonas, llaves, resortes que se llevan encima, enemigos con escudo |
| 7 · Laboratorio | 31-35 | Por construir |
| 8 · Volcán y final | 36-40 | Por construir |

## Nivel 51 (bonus)

Al terminar el juego se abre «La gran fiesta»: cincuenta veces más larga que un
nivel normal, con una sola vida, sin curas ni puntos de control. Al caer se
muestra hasta qué porcentaje del mapa llegaste.

## Controles

| Acción | Teclado | Mando |
| --- | --- | --- |
| Mover | A/D o flechas | Stick / DPAD |
| Saltar / doble salto | Espacio | A |
| Caer rápido | S o flecha abajo | Stick abajo / DPAD abajo |
| Impulso (atraviesa enemigos) | Tab | X |
| Pausa | Enter | Start |

Se corre siempre. El doble salto está siempre disponible y el impulso no lo
gasta. Los controles de teclado se reasignan desde **Opciones**; el mando usa un
mapeo fijo. En el nivel 8 los controles horizontales están invertidos.

Durante la partida, **Enter** abre la pausa: continuar, guía de controles,
configuración (brillo, música, efectos, teclas), menú principal o salir.

## Enemigos

- **Caminante:** patrulla su plataforma.
- **Mago:** carga energía en el bastón y lanza orbes azules en horizontal.
- **Arquero:** tensa el arco y dispara una flecha rápida.
- **Bruto:** tiembla, coge una roca de su pila y la lanza en parábola.
- **Babosa:** se agacha y salta hacia ti con alturas distintas.
- **Lancero:** se prepara y barre con la lanza un abanico de 90°.
- **Orbe:** persigue con giro limitado (se esquiva con cambios bruscos) o sube
  y baja.
- **Saltador explosivo:** se comprime, salta hacia ti y crea una onda al aterrizar.
- **Volador:** cruza la pantalla ondulando.
- **Centinela** (rincón superior) y **centinela aspirador** (abajo a la
  izquierda): disparan conos de proyectiles; el aspirador además atrae objetos.

Todos avisan antes de atacar y solo empiezan un ataque cuando se les ve en
pantalla. Ningún enemigo está en la primera mitad de la pantalla al empezar
un nivel.

## Trampas y elementos

Hierba curativa, controles, pozos, pinchos (sobre el suelo o en los bordes de
las plataformas con clavos), sierras con su recorrido dibujado, bolas de púas
que caen tras marcar el impacto, prensas de púas, minas, ruedas de cuchillas,
lanzadores, teletransportes, respiraderos, plataformas que se derrumban o se
temporizan, cintas, corrientes ascendentes, viento, zonas oscuras, palancas,
botones, compuertas, puentes levadizos, cañones, catapultas, llaves y portal
bloqueado (con candado).

## Unidad de medida

El juego mide en **píxeles**. Como referencia se usa la unidad **J (un
Jugador)** = 48 px, la altura del personaje (ancho 30 px):

| Objeto | Píxeles | En J |
| --- | --- | --- |
| Jugador (alto) | 48 | 1 |
| Muro bajo del laberinto | 96 | 2 |
| Altura de un salto | 125 | 2,6 |
| Salto + doble salto | ~312 | 6,5 |
| Impulso (distancia) | 154 | 3,2 |
| Pasillo del laberinto (alto) | 288 | 6 |
| Foso entre tramos | 300 | 6,3 |
| Onda del saltador explosivo (radio) | 260 | 5,4 |
| Pantalla | 1152 x 648 | 24 x 13,5 |
| Correr | 532 px/s | 11 J/s |

`GameUnits` (`scripts/core/game_units.gd`) convierte entre píxeles, J y metros
aproximados (jugador = 1,7 m).

## Desarrollo

Requisitos: Godot 4.7.2 con las plantillas de exportación 4.7.2 (para exportar).

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --import   # tras crear/renombrar scripts
powershell -File tools/run_tests.ps1 -Jobs 4                          # suite completa (~3 min)
powershell -File tools/run_tests.ps1 -Filter "*enemy*"                # solo algunos tests
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop"
```

La suite también se ejecuta en GitHub Actions en cada push. Pruebas que
recorren todos los niveles: `project_integrity` (todo carga), `all_levels`
(estructura), `critical_path` (reglas de diseño R1-R12 y portal que completa
el nivel) y `performance_budget` (coste por fotograma).

Los niveles se editan a mano en el editor: ver `EDITAR_NIVELES.md`.

## Documentación

| Archivo | Contenido |
| --- | --- |
| `AGENTS.md` | Guía técnica vigente (arquitectura, reglas, convenciones) |
| `CHANGELOG.md` | Historial numerado de cambios |
| `DISENO_NIVELES.md` | Reglas de diseño R1-R12 y diseño de las zonas 5-8 |
| `GUIA_DISENO_VISUAL.md` | Silueta, color, avisos de ataque, accesibilidad |
| `EDITAR_NIVELES.md` | Cómo editar y crear niveles en el editor |

## Estructura

```
scenes/      Menús, niveles (horneados y editables), jugador, enemigos, mundo y UI
scripts/     Lógica en GDScript (jugador, niveles, enemigos, mundo, UI, audio, FX)
assets/      Sprites SVG, partículas y decoración
resources/   Recursos exportables (estadísticas del jugador, configuración de niveles)
tests/       Smoke tests headless de cada sistema
tools/       Runner de tests y horneado de niveles
dist/        Ejecutable de Windows exportado (local, no versionado)
```
