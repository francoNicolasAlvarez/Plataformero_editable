# Diseño de niveles (reglas generales y zonas 5 a 8)

Documento de diseño (2026-11-23, actualizado el 2026-11-27). Contiene las
reglas que cumplen TODOS los niveles (sección 0) y la guía de las zonas 5-8.
Los niveles 1-30 ya existen; faltan los 31-40 (zonas 7 y 8). Un nivel nuevo
se escribe con un generador (`scripts/levels/level_*_layout.gd` y los kits),
se hornea UNA vez a escena editable y desde entonces se edita la escena
(ver `AGENTS.md`, sección 5).

## 0. Reglas generales de diseño (obligatorias en TODOS los niveles)

Se aplican a cualquier nivel nuevo o editado. Están centralizadas en
`scripts/levels/level_design_rules.gd` (`LevelDesignRules`) y las comprueba
`critical_path_smoke_test` sobre todos los niveles del registro: si un nivel
incumple una regla, la suite falla.

- **R1 · Salida a la vista**: ningún enemigo en la **primera mitad de la
  pantalla inicial** (lo que muestra la cámara al empezar; la mitad del lado
  por el que se empieza: izquierda si el portal está a la derecha, derecha si
  el nivel va hacia la izquierda). El jugador debe poder ver el nivel antes de
  que nada pueda atacarle. En niveles tipo hub (el jugador empieza en el
  centro de la pantalla) eso incluye la mitad que queda detrás de él.
- **R2 · Salida segura**: el jugador nace apoyado y ningún enemigo nace a
  menos de 160 px de él.
- **R1 + R2 + R10 son la regla general al crear o colocar CUALQUIER enemigo**
  (2026-12-01): lejos del punto de inicio y de los controles. `LevelDesignRules.enemy_spawn_violations()`
  las comprueba juntas; además de la suite, avisa con `[AVISO]` al hornear un
  nivel (`tools/bake_levels.gd`) y con un warning en la consola al ejecutar un
  nivel desde el editor (F5/F6), para detectarlo mientras se edita.
- **R3 · Espaciado**: huecos entre plataformas >= 1,5x el jugador (45 px en
  horizontal, 72 px en vertical); en diagonal basta con uno (`PlatformSpacing`).
- **R4 · Meta alcanzable**: portal y controles apoyados en suelo, dentro de la
  cámara, y la escena siguiente existe.
- **R5 · Clavos legibles**: si una plataforma lleva clavos, se usa la
  plataforma con clavos en los bordes y el centro libre
  (`Platform.Kind.SPIKED`); nunca un pincho suelto encima de una plataforma.
  Los pinchos sueltos solo van sobre el suelo.
- **R6 · Curación**: al menos una hierba curativa por nivel.
- **R7 · Un control**: exactamente un control (bandera) por nivel (salvo 6-3 y 6-4, sin control desde 2026-12-01), a mitad
  del recorrido (en niveles no lineales, en el centro de la estructura).
- **R8 · Aviso suficiente**: toda trampa con ciclo avisa al menos **0,4 s**
  antes de dañar (0,8 s si el golpe es pesado: prensas, catapultas, rocas);
  los ataques enemigos siguen la misma regla y empiezan solo dentro de la
  pantalla (`EnemySenses`). Peligros estáticos y visibles (pinchos, sierras
  con recorrido dibujado) no necesitan aviso.
- **R9 · Meta despejada**: sobre el portal y sobre el control hay hueco
  libre para el jugador (ni techo ni plataforma fija encima a menos de
  1,5 J = 72 px; las plataformas móviles que pasan por encima no cuentan).
- **R10 · Control despejado** (2026-12-01): ningún enemigo nace a menos de
  320 px (6,7 J) de un control. Al reaparecer, todos los enemigos y objetos
  vuelven a su posición inicial, así que esa posición no puede estar junto
  al punto de reaparición. Si no cabe, mover el control o quitar el enemigo.
- **R11 · Salida de portal limpia** (2026-12-02): ningún enemigo (< 220 px) ni
  trampa (< 170 px; láser < 150 px) junto al punto donde un portal enlazado deja
  al jugador (`LevelDesignRules.portal_exit_violations()`).
- **R12 · Enemigos fuera de las trampas** (2026-12-02): ningún enemigo comparte
  espacio con una trampa, ni en su posición inicial ni en su patrulla
  (pinchos ±70 px, sierras su recorrido, láser y suelo eléctrico su haz o
  franja). Excluye las plataformas con ciclo. `LevelDesignRules.enemy_trap_overlaps()`;
  `tools/fix_overlaps.gd` mueve enemigos o trampas de un nivel horneado.

## 1. Principios

1. **Una idea nueva por nivel.** Cada nivel introduce *una* mecánica, enemigo,
   trampa o regla; los siguientes la combinan con lo ya aprendido.
2. **Enseñar, probar, combinar.** El primer nivel de un mundo presenta la
   mecánica en un espacio seguro; el segundo la complica; el tercero la mezcla;
   el cuarto la lleva al límite; el quinto es un examen que mezcla todo el mundo.
3. **Variedad de estructura**, no solo de decorado. Cada mundo usa al menos
   tres tipos de estructura distintos (ver sección 3) y al menos dos niveles
   *no lineales*.
4. **Legibilidad.** Toda trampa avisa antes de dañar (parpadeo, temblor,
   sonido) según R8 (≥ 0,4 s; ≥ 0,8 s si es pesada). Ninguna trampa mata de
   un golpe salvo los pozos.
5. **Justicia.** Todo se puede esquivar con salto (125 px de alto, ~300 px de
   largo), impulso o carrera. Las holguras de pasillo son ≥ 72 px.
6. **El tiempo es del jugador.** Cada nivel tiene 70 s de límite y medallas por
   longitud de ruta; los niveles no lineales declaran su ruta más corta con
   `set_route()`.
7. **Cada nivel tiene un control (bandera) y mínimo una hierba** (R6 y R7).

## 2. Mecánicas (kit de bloques)

Ya existen: plataformas (fija, vaivén, circular, pinchos, giratoria), sierras,
pinchos, plataformas que se derrumban, respiraderos de vapor, zonas oscuras,
viento horizontal, rocas, murciélagos, centinela, minas, teletransporte,
lanzador, rueda de cuchillas, gravedad invertida, controles espejo.

Nuevas (la columna *Estado* indica si ya está implementada):

| Mecánica | Qué hace | Mundo | Estado |
| --- | --- | --- | --- |
| Corriente ascendente (`UpdraftZone`) | Empuja al jugador hacia arriba mientras está dentro; permite subir sin plataformas. | 5 | hecha |
| Plataforma temporizada (`TimedPlatform`) | Aparece y desaparece en ciclo, con parpadeo de aviso. | 5 | hecha |
| Cinta transportadora (`Platform.conveyor_speed`) | Arrastra al jugador a la velocidad indicada. | 5 | hecha |
| Palanca y compuerta (`LeverSwitch`, `SwitchGate`) | Mundos no lineales: activar palancas abre compuertas. | 5-6 | hecha |
| Prensa (`CrusherTrap`) | Bloque que cae tras un aviso al pasar el jugador por debajo. | 5-6 | hecha |
| Baja gravedad (regla de nivel) | Reduce la gravedad del jugador en todo el nivel. | 5 | hecha |
| Centinela aspirador (`VacuumSentry`) | Centinela azul abajo a la izquierda: dispara conos y aspira objetos decorativos. | 5 | hecha |
| Cañón de pared (`WallCannon`) | Dispara proyectiles horizontales con aviso. | 6 | hecha |
| Catapulta (`Catapult`) | Marca el impacto en el suelo y lanza una roca en arco. | 6 | hecha |
| Puente levadizo (`Drawbridge`) | Muro hasta activar su canal; baja y se levanta tras un tiempo. | 6 | hecha |
| Botón de suelo (`FloorButton`) | Interruptor que se activa al caer encima (también en el techo con gravedad invertida). | 6 | hecha |
| Escudo de canal (`ChannelLock`) | Protege a un enemigo hasta activar todos los interruptores de su canal. | 6 | hecha |
| Llaves y condición de victoria (`KeyPickup`, `VictoryCondition`) | El portal está bloqueado (candado) hasta reunir llaves, activar un canal o derrotar enemigos. | 6 | hecha |
| Objetos sujetables (`GrabItem`) | Caja (peldaño), roca (se lanza y derriba enemigos), resorte (salto x1,55; solo el doble salto gasta sus 3 cargas). | 6 | hecha |
| Zona de gravedad (`GravityZone`) | Invierte la gravedad mientras estás dentro. | 6-7 | hecha (usada en 27 y 30) |
| Rayo láser | Haz con ciclo (aviso, activo, pausa) entre dos emisores. | 7 | pendiente |
| Portales enlazados | Pareja de portales; entrar por uno sale por el otro. | 7 | pendiente |
| Cambio de reglas (sin doble salto, sin impulso, controles invertidos por zonas) | Quita o cambia una habilidad en un tramo. | 7 | pendiente |
| Lava ascendente | Línea de lava que sube y empuja a avanzar. | 8 | pendiente |
| Géiser de lava | Columna con ciclo, parecido al respiradero pero con más alcance. | 8 | pendiente |
| Plataformas que se hunden | Bajan al pisarlas y vuelven si se sale. | 8 | pendiente |

## 3. Tipos de estructura

- **Franja** (lineal horizontal): la mayoría de los niveles 1-20.
- **Torre / ascenso** (vertical): la cámara sigue en vertical; se sube.
- **Laberinto** (nivel 21): corredores serpenteantes en un edificio.
- **Bifurcación** (dos rutas que se separan y se vuelven a unir): una ruta
  corta y arriesgada, otra larga y segura.
- **Hub y radios** (central con varias ramas): se resuelven ramas en cualquier
  orden y se vuelve al hub; palancas abren la salida.
- **Descenso** (caer controlado hacia abajo).
- **Persecución** (algo avanza detrás: lava, derrumbe).
- **Arena** (una sala cerrada con oleadas de peligros y salida que se abre).

## 4. Cambios de reglas entre mapas

Cada mundo cambia al menos una regla de base en un nivel concreto:

| Regla | Nivel | Cómo |
| --- | --- | --- |
| Baja gravedad (55 %) | 24 | Saltos más altos y largos: los huecos se hacen más anchos. |
| ~~Sin impulso (dash)~~ | 30 | Retirada a petición del usuario; `LevelRules.no_dash()` queda disponible. |
| Un solo golpe de vida por nivel | 33 | Fragilidad: todo daño es letal; trampas con más aviso. |
| Doble salto desactivado | 36 | Se juega solo con salto simple y plataformas más generosas. |
| Controles invertidos por zonas | 37 | Cartel claro al entrar y salir. |
| Sin control intermedio | 40 | Final: una sola pasada larga con más hierbas. |

## 5. Mundos y niveles

Los números son `nivel`/`zona-nivel`. *Estructura* y *No lineal* indican la
topología. Los enemigos nombrados ya existen salvo los marcados (nuevo).

### Mundo 5 — TORRES Y ALTURAS (21-25) · construido (2026-11-23/24)

Tema: ciudad en lo alto, torres, puentes, campanarios. Paleta cielo azul
pálido y piedra clara. Mecánicas: corrientes ascendentes, plataformas
temporizadas, cintas, palancas, prensas, baja gravedad.

| N.º | Nombre | Estructura | Idea nueva | Enemigos / trampas | No lineal |
| --- | --- | --- | --- | --- | --- |
| 21 | LABERINTO (hecho) | Laberinto | Cámara vertical, un camino largo. | Lancero, arquero, babosa, mago, minas, lanzadores, ruedas | Sí |
| 22 | CAMPANARIO | Torre de 7 pisos (alargada el 2026-12-01) | Corrientes ascendentes hasta el techo del piso siguiente (la losa sigue sólida). | Arquero, babosa, mago, lanceros, prensas, sierras, techos con espinas | Sí: balcones laterales con hierbas y atajos |
| 23 | PUENTES | Franja con pozo | Cintas, después un pozo mortal de 6450 px cruzado por plataformas temporizadas y dos de descanso. | Lancero, mago, arqueros, murciélagos y centinela en el tramo de cintas | No |
| 24 | NUBES | Franja con vertical | Regla: baja gravedad; trampolín a una ruta alta con un mago por nube; todas las plataformas llevan obstáculo o enemigo; centinela aspirador. | Murciélagos, ruedas, minas, magos, arqueros | Parcial: alturas opcionales |
| 25 | CIUDADELA | Hub y radios | Palancas: tres torres, tres palancas, cualquier orden; abren la compuerta del portal. | Mezcla (arquero, mago, bruto, prensas) | Sí |

### Mundo 6 — FORTALEZA MEDIEVAL (26-30)

Tema: castillo, almenas, foso, mazmorra. Mecánicas: cañón de pared, catapulta,
puente levadizo, botones de suelo, escudos de canal, llaves, objetos
sujetables y zonas de gravedad. En vez de enemigos nuevos, los existentes
llevan escudo (`ChannelLock`) y las rocas sujetables los derriban.
**Construida (2026-11-24).**

| N.º | Nombre | Estructura | Idea (tal como está construido) | No lineal |
| --- | --- | --- | --- | --- |
| 26 | FOSO | Franja | Puentes levadizos con botones, caja contra un muro, arqueros y mago con escudo. | No |
| 27 | MURALLAS | Torre + cruce | Cañones de pared y pasillo de techo con gravedad invertida. | Parcial |
| 28 | MAZMORRA | Hub | Tres llaves en celdas, rastrillos con palanca/botón, resorte; el portal se abre con las llaves. | Sí |
| 29 | CATAPULTAS | Franja amplia | Tres catapultas, tres muros, rocas para derribar soldados. | No |
| 30 | SALA DEL TRONO | Torre de 3 pisos (3600 px de ancho, 1200 de subida) | Botones = cambio inmediato (resorte que aparece, puerta, puente, gravedad, portal); palancas = cambio mayor (escalera de plataformas, pared). El botón final, arriba, abre el portal del suelo. | No |

### Mundo 7 — LABORATORIO Y TECNOLOGÍA (31-35) · construido (2026-12-01)

Tema: laboratorio. Mecánicas nuevas (cada una con escena en `scenes/world/` o
`scenes/enemies/` y prueba en `lab_smoke_test`): **láser con ciclo**
(`LaserBeam`, aviso de 0,9 s que parpadea cada vez más rápido), **portales
enlazados** (`LinkedPortal`, parejas por `link_id`, bloqueo de 0,6 s),
**suelo eléctrico** (`ElectricFloor`, se esquiva saltando a >10 px), **zonas
de gravedad por tramos** (`GravityZone` sobre suelo eléctrico y techo con
vallas láser) y la **regla de un solo golpe** (`Player.one_hit`,
`LevelRules.one_hit`: vida máxima 1; sin hierbas, ver `min_herbs()`).
Enemigos nuevos: **torreta** (`TurretEnemy`: el cañón sigue al jugador, una
línea roja avisa, se bloquea 0,3 s y dispara a ese punto) y **dron
bombardero** (`PatrolDrone`: patrulla, se para con luz roja 0,8 s y suelta una
bomba vertical). Los niveles se componen de SEGMENTOS de 1050 px de `LabKit`
(`gate`, `fences`, `turret`, `drone`, `electric`, `wall_portal`, `pit_portal`,
`gravity`, `belt`, `rest`, `calm`) con un enemigo de suelo entre ranuras.

| N.º | Nombre | Largo | Idea (tal como está construido) | No lineal |
| --- | --- | --- | --- | --- |
| 31 | LÁSERES | 14 500 | Láseres verticales desfasados, vallas bajas (se saltan) y de techo (no se salta), torretas y drones. | No |
| 32 | PORTALES | 14 500 | Muros de 460 px que solo cruza el par de portales y fosos de 470 px con isla (el portal es el atajo). | No |
| 33 | GRAVEDAD | 13 600 | Zonas de gravedad por tramos: se vuela al techo, se camina por él saltando vallas y se cae al salir. | No |
| 34 | CORTOCIRCUITO | 15 500 | Tramos de suelo eléctrico de 640 px con piedras de apoyo a 110 px, drones y torretas. | No |
| 35 | NÚCLEO | 13 700 | Un solo golpe: láseres, portales, suelo eléctrico, torretas y drones; control en el centro. | No |

**Tramos de fuego** (2026-12-02): suelo eléctrico de 3 200 px (5 veces el antiguo de
640) sin piedras de apoyo y con UNA sola plataforma segura, más alta (190 px), en el
centro. Encima hay amenazas de tipos distintos (láser, drones, láser de techo,
torretas altas, murciélagos), una por tipo: 1 en el 7-1 y +1 en cada nivel con
tramos de fuego (7-2: 2 ... 7-5: 5). Ocupan 4 ranuras de `LabKit` (`fire` + 3
`fire_cont`). Las zonas de gravedad del 7-3 llevan ahora pinchos bajo ellas.

#### Métricas de referencia (niveles 1-25, `tools/level_metrics.gd`)

Para estimar un nivel nuevo se midieron los 30 niveles anteriores (ruta en px,
enemigos, trampas = ciclo + sierras + pinchos, plataformas, hierbas):

| Zona | Ruta media | Enemigos / 1000 px | Trampas / 1000 px | Plataformas / 1000 px | Hierbas |
| --- | --- | --- | --- | --- | --- |
| 1 Praderas | 15 560 | 2,3 | 10,6 | 2,5 | 4,6 |
| 2 Ruinas | 17 240 | 1,4 | 13,3 | 3,1 | 4,8 |
| 3 Desierto | 16 400 | 1,0 | 9,4 | 2,3 | 2,4 |
| 4 Cavernas | 15 400 | 0,9 | 8,3 | 1,8 | 2,6 |
| 5 Torres | 17 000 | 0,9 | 9,6 | 1,9 | 2,6 |
| 6 Fortaleza | 9 270 | 1,9 | 8,3 | 1,8 | 2,2 |

Reglas prácticas: un nivel lineal mide ~15 000 px (28 s corriendo; con los
70 s de margen sobra tiempo para esperar trampas); ~1,0-1,5 enemigos por 1000 px
(más en niveles cortos); ~6-10 trampas por 1000 px contando pinchos sueltos
(un láser o suelo eléctrico pesa como 3 pinchos); ~2 plataformas por 1000 px;
2-3 hierbas y un control a mitad. Los niveles verticales (22, 30) miden la
ruta, no el ancho. `lab_smoke_test` exige para 31-35: 13 000-16 000 px, 0,9-2,6
enemigos y >= 3,4 trampas por 1000 px.

### Mundo 8 — VOLCÁN Y FINAL (36-40) · construido (2026-12-02)

Misma filosofía que el mundo 7 (segmentos de 1050 px en `VolcanoKit`, tramos de
fuego, R11/R12, métricas de referencia). El "fuego" es ahora lava (`LavaFloor`,
hereda de `ElectricFloor`): tramos de 3 200 px con UNA plataforma segura más
alta en el centro, sin piedras de apoyo, y amenazas de tipos distintos encima
(géiseres, lluvia de rocas con marca, murciélagos, torretas altas, drones): 1 en
el 8-1 y +1 en cada nivel (8-5: las 5). Mecánicas nuevas, cada una con escena y
prueba en `volcano_smoke_test`: **géiser** (`Geyser`, columna de 330 px con
aviso), **plataforma que se hunde** (`SinkingPlatform`, tiembla y cae), **suelo
de lava** y **muro de lava que persigue** (`ChaseLava`, 200 px/s, arranca 1500
px detrás; al reaparecer vuelve atrás). Enemigo nuevo: **elemental de fuego**
(`FireElemental`, se agacha con aviso y salta en arco; daña en el mismo instante
del contacto). Los suelos de fuego (7 y 8) lanzan además una **llamarada cada
2,5 s** (0,7 s de aviso, columna de 280 px, nunca sobre la plataforma segura).
Lluvia de rocas densa en todo el mundo 8. Cada nivel tiene su paleta, cordillera
y orden de segmentos (`VolcanoKit.PALETTES`). Fondo: volcán y crestas
con ríos de lava en dos capas con parallax (`RidgeLayer`).

| N.º | Nombre | Largo | Idea (tal como está construido) | No lineal |
| --- | --- | --- | --- | --- |
| 36 | GÉISERES | 14 500 | Géiseres, SECCIÓN LARGA de plataformas sobre lava (25 % del nivel), lluvia de rocas y el primer tramo de lava (1 amenaza). | No |
| 37 | HUNDIMIENTO | 14 500 | Fosos de 650 px con plataformas que se hunden, elementales y lava con 2 amenazas. | No |
| 38 | ELEMENTALES | 14 500 | Elementales de fuego, hundimientos y lava con 3 amenazas. | No |
| 39 | CASCADA DE ROCAS | 15 500 | Rocas, hundimientos y DOS tramos de lava con 4 amenazas. | No |
| 40 | CORAZÓN DEL VOLCÁN | 13 700 | Final con persecución: el muro de lava avanza detrás mientras se cruzan hundimientos, elementales y un tramo de lava con 5 amenazas. | No |

## 6. Orden de construcción

1. (hecho) Kit del mundo 5 y niveles 22-25.
2. (hecho) Cañón de pared, catapulta, puente levadizo y niveles 26-30.
3. Zona de gravedad, láser, portales y niveles 31-35.
4. Lava, géiser, plataforma que se hunde y niveles 36-40.
5. Pasada de equilibrio: tiempos de medalla, `DEV_UNLOCK_ALL = false`,
   créditos y exportación.

Cada paso incluye: escena de cada mecánica nueva en `scenes/world/` (o
`scenes/enemies/`), su test, layout con los kits, horneado UNA vez (después se
edita la escena), registro en `LevelRegistry`, smoke test del nivel, reglas
R1-R12 en verde y entrada en `CHANGELOG.md`.
