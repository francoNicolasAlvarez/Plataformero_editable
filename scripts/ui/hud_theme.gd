class_name HudTheme
extends RefCounted
## Diseños del HUD (2026-12-03). Tres estilos que contrastan con la paleta de
## cada nivel, elegidos según el color medio de su cielo:
##  - ACERO (azul verdoso con placas y remaches): cielos cálidos.
##  - BRONCE (madera ámbar con vetas y clavos): cielos fríos.
##  - CRISTAL (pizarra azul clara con rombos): cielos oscuros.

enum Style { STEEL, BRONZE, CRYSTAL }

const DATA := {
	Style.STEEL: {"name": "ACERO", "bar": Color("#155064"), "plate": Color("#0c3241"), "accent": Color("#6ef5ff")},
	Style.BRONZE: {"name": "BRONCE", "bar": Color("#6a3f1c"), "plate": Color("#442612"), "accent": Color("#ffc964")},
	Style.CRYSTAL: {"name": "CRISTAL", "bar": Color("#51619a"), "plate": Color("#333f6c"), "accent": Color("#e4ecff")},
}
## Niveles sin degradado de cielo propio (zonas antiguas).
const FALLBACK_DARK := [3, 4, 16, 17, 18, 19, 20]
const FALLBACK_WARM := [2, 9, 10, 11, 12, 13, 14, 15]


static func for_level(level: Node, number: int) -> Style:
	var color := sky_color(level)
	if color.a > 0.0:
		return for_color(color)
	if FALLBACK_DARK.has(number):
		return Style.CRYSTAL
	return Style.STEEL if FALLBACK_WARM.has(number) else Style.BRONZE


static func for_color(sky: Color) -> Style:
	if sky.get_luminance() < 0.2:
		return Style.CRYSTAL
	return Style.STEEL if sky.r > sky.b else Style.BRONZE


## Color medio del degradado del cielo; transparente si el nivel no tiene.
static func sky_color(level: Node) -> Color:
	for node in level.find_children("*Sky*", "TextureRect", true, false):
		var texture := (node as TextureRect).texture as GradientTexture2D
		if texture == null or texture.gradient == null:
			continue
		var sum := Color(0.0, 0.0, 0.0, 0.0)
		for color in texture.gradient.colors:
			sum += color
		var result := sum / float(maxi(1, texture.gradient.colors.size()))
		result.a = 1.0
		return result
	return Color(0.0, 0.0, 0.0, 0.0)
