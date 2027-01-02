# Botcrowd

[English](../../README.md) · [Türkçe](README.tr.md) · [Deutsch](README.de.md) · **Español** · [Português (Brasil)](README.pt-BR.md) · [हिन्दी](README.hi.md)

**Jugadores simulados para tu juego de Godot y comandos que arreglan lo que encuentran.** Los bots juegan cientos de partidas en minutos y te dicen dónde y por qué perdieron. Claude hace el resto: de la idea a una primera versión jugable, dificultad, aspecto, pantallas de móvil, partidas guardadas y tiendas.

Esta es la versión corta. Las imágenes, todas las opciones y los límites están en la [página en inglés](../../README.md).

<img src="../demo.gif" width="700" alt="">

## Instalar

Necesitas [Godot](https://godotengine.org/download) 4.5 o posterior y [Claude Code](https://claude.com/claude-code). Inicia Claude así en la carpeta de tu juego:

```sh
git clone https://github.com/emirdege/botcrowd
claude --plugin-dir /path/to/botcrowd
```

Para un juego nuevo basta una carpeta vacía. Después escribe con tus palabras. Claude elige el comando, o lo escribes tú.

## Los comandos

| Comando | Tú dices | Tú recibes |
|---|---|---|
| `/botcrowd:start` | «Quiero hacer un juego de estrategia» «¿Por dónde empiezo?» | Unas preguntas sobre género, tema y lo que ya tienes, un plan de pantallas e ingresos y una primera versión que los bots ya han jugado |
| `/botcrowd:test` | «¿Es demasiado difícil?» «A veces se cierra» «Va a tirones» | Lo que vivió cada jugador simulado, cierres, partidas guardadas dañadas y lo que cuesta cada script |
| `/botcrowd:ui` | «En mi móvil se ve mal» | Cada pantalla en cinco tamaños, medida, arreglada y medida otra vez |
| `/botcrowd:look` | «Funciona, pero se ve aburrido» | Un aspecto nuevo y terminado en tu propio juego, y teclas para comparar versiones mientras juegas |
| `/botcrowd:mobile` | «Guarda el progreso» «¿Qué falta?» | Guardado, tacto, pausa en las llamadas, sonido, ajustes, traducciones, lugares para anuncios |
| `/botcrowd:design` | «Tengo una idea sobre pescar de noche» | Juegos parecidos y cómo lo resolvieron, un documento de diseño y una prueba jugable |
| `/botcrowd:brief` | «Escríbeme un prompt de Blender para la heroína» | Instrucciones con medidas para personajes, animaciones, mapas, pantallas y sonidos, y una revisión de lo que llega |
| `/botcrowd:release` | «¿Puedo publicarlo en Google Play?» | Tus ajustes comparados con las reglas de las tiendas y una versión para probar |

## Probar sin Claude

```sh
cd botcrowd
godot --headless --path . --import
godot --headless --path . --script res://addons/botcrowd/run.gd
```

¿No conoces el término? Busca con tus palabras. La lista está en inglés, turco, alemán, español, portugués e hindi.

```sh
godot --headless --path . --script res://addons/botcrowd/terms.gd -- lang=es find="que el jefe parezca poderoso"
```

## Conviene saber

- Los jugadores simulados son suposiciones. Comparan niveles entre sí, pero no dicen cuántas personas reales se quedarán ni pueden medir la diversión. Si tienes datos de jugadores reales por nivel, `calibrate.gd` los compara. Si un nivel llama la atención, `try.gd` prueba otros valores y muestra cuál ayuda, sin cambiar tu juego.
- Para conectar tu propio juego hay tres plantillas en `addons/botcrowd/templates`: match-3, plataformas e idle. `check_adapter.gd` dice qué falla en la conexión antes de que jueguen los bots, e `idle.gd` juega 30 días de un juego idle. También funciona dentro de Godot: activa "Botcrowd" en los plugins de los ajustes del proyecto y abajo aparece un panel con botones.
- `goals.gd` prueba la economía de un juego con jugadores que quieren cosas distintas: dinero de la nada, recompensas repetidas, niveles saltados, dinero que sobra o falta, muros de pago y productos inútiles.
- `story.gd` recorre todos los caminos de una historia con ramas: escenas inalcanzables, callejones sin salida y decisiones que no cambian nada.
- Un ordenador no es un móvil. Prueba el juego en un teléfono real antes de publicarlo.
- Las herramientas escriben en inglés; Claude habla tu idioma.
- Esta traducción la escribió Claude. Si una frase suena mal, tu corrección nos ayuda.

[Colaborar](../../CONTRIBUTING.md) · [Licencia](../../LICENSE)
