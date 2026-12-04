# Cómo publicar el juego en internet (itch.io)

itch.io es gratuita y permite las dos cosas: jugar en el navegador y descargar
el ejecutable de Windows.

## Archivos que hay que subir

| Archivo (en tu escritorio) | Para qué |
| --- | --- |
| `GranjaDeAltura-web.zip` | Jugar en el navegador, sin descargar nada |
| `GranjaDeAltura-windows.zip` | Descargar y jugar en Windows |

## Pasos

1. Crea una cuenta en https://itch.io y confirma tu correo.
2. Arriba a la derecha, en el menú de tu cuenta, elige **Upload new project**.
3. Rellena:
   - **Title:** Granja de Altura
   - **Kind of project:** `HTML` (así se puede jugar en la página)
   - **Pricing:** No payments, o "donate" si quieres aceptar donaciones
4. En **Uploads**, sube `GranjaDeAltura-web.zip` y marca
   **This file will be played in the browser**.
5. Sube también `GranjaDeAltura-windows.zip` y márcalo como **Windows**.
6. En **Embed options**:
   - **Viewport dimensions:** 1152 x 648
   - Activa **Fullscreen button**
   - Deja desactivado **SharedArrayBuffer support** (no hace falta)
7. Añade una descripción, los controles, una portada (630 x 500) y varias
   capturas.
8. Guarda con **Visibility: Draft**, abre **View page** y pruébalo.
9. Cuando funcione, cambia la visibilidad a **Public** (o **Restricted** si solo
   quieres compartirlo con quien tú elijas).

## Texto de controles para la página

A/D o flechas: moverse · Espacio: saltar (hay doble salto) · S o abajo: caer
rápido · Tab: impulso · Enter: pausa. También funciona con mando.

## Cosas a saber

- En el navegador hay que hacer clic dentro del juego para que responda al
  teclado y suene.
- El progreso del navegador se guarda en ese navegador; si se borran sus datos,
  se pierde. No se comparte con la versión de Windows.
- El `.exe` no está firmado: Windows puede mostrar "Windows protegió su PC".
  Se abre con **Más información > Ejecutar de todas formas**. Conviene avisarlo
  en la página.
- Para actualizar, vuelve a subir los dos zip y borra los antiguos.

## Texto para la página sobre el aviso de Windows

> Al abrir el .exe, Windows puede mostrar "Windows protegió su PC" porque el
> juego no tiene firma digital (es de pago). Pulsa **Más información** y luego
> **Ejecutar de todas formas**. Si prefieres no hacerlo, juega la versión web.

El zip de Windows lleva esta explicación en `LEEME.txt`. El aviso solo
desaparece firmando el ejecutable con un certificado de firma de código.

## Cómo regenerar los archivos

```
Godot_console.exe --headless --path . --export-release "Windows Desktop"
Godot_console.exe --headless --path . --export-release "Web"
```

Salen en `dist/` y `dist/web/`. El zip web debe llevar `index.html` en la raíz.
