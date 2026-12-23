# Todavía son las cuatro

Juego de terror en primera persona (Godot 4.8 + Blender por script). La demo (escenas 1 a 8, 12 a 15 minutos) y la segunda parte (escenas 9 a 13) están construidas.

## Al empezar cada sesión
1. Lee `docs/ESTADO.md`: dice en qué hito va y qué falta.
2. Si `godot` o `/opt/blender-py/bin/python` no existen, corre `bash herramientas/instalar-nube.sh`.
3. Antes de tocar una escena, lee su parte en `docs/02-guion-demo.md` (1 a 8) o `docs/07-guion-segunda-parte.md` (9 a 13). El relato completo (`docs/01-relato.md`) da el tono.

## Quién manda si dos documentos se contradicen
Miedo (`docs/08-miedo.md`) → guion → diseño técnico → arte → plan. Si el guion pide algo que no se puede hacer, propón el cambio en `ESTADO.md` y sigue con lo demás.

## Lo que no se negocia
- **El rumbo del miedo es *Fears to Fathom* y *Outlast 2*** (pedido de quien dirige, diciembre de 2026). Está en `docs/08-miedo.md` y manda sobre lo anterior: sí hay sustos, alguien que se acerca, esconderse y una bajada corriendo. **La historia sigue siendo de Lovecraft y Junji Ito**: escala, tiempo, posturas que se contagian, cuerpos que cambian con calma.
- **Los hongos brotan al levantarse.** La única vez que eso parece fallar es la escena 7. Un error que los haga brotar antes arruina el juego.
- **Nunca se explica la causa.** Sin notas, diarios ni un personaje que aclare. La cinta de la cámara muestra; no explica.
- **Quien arropa** no tiene nombre en pantalla, no ve, oye, y no hace daño: acuesta y tapa. Nunca más de tres segundos a plena luz.
- **Sin** combate, sangre, armas, cultos, tentáculos ni «todo era un sueño».
- **La gente dormida va tapada.** Nada de cuerpos enteros en fila a la luz: da risa.
- **El humor va en serio:** los personajes nunca saben que son graciosos.
- **El único blanco puro en pantalla son los hongos.**
- **Se ve como un juego de PlayStation 2** (no de la 1): pocos polígonos, texturas de 64 a 256 px con el detalle pintado, 480 líneas. Detalles en `docs/04-arte-y-sonido.md`.
- Los textos del guion se usan tal cual, en español, con todas las tildes. El narrador no tiene género: evita adjetivos que se lo den.

## Cómo se trabaja
- Hitos en orden (`docs/05-plan.md`). El hito 1, que el contorno se lea, va antes que todo lo demás.
- **Mira lo que haces.** Después de cada cambio visual, genera la captura, ábrela y compárala con el storyboard. Que compile no significa que se vea bien.
- Commits pequeños en español, y sube la rama al terminar cada parte útil: la sesión puede cortarse.
- Actualiza `docs/ESTADO.md` en cada hito: qué funciona, qué se comprobó y cómo, qué quedó flojo. Si algo no se probó, dilo.
- Los `.glb` y sonidos generados se suben al repo; los scripts que los generan, también.
- Material externo solo CC0 u OFL, anotado en `docs/CREDITOS.md`.
- Para decisiones menores, decide y anótalo. Pregunta solo si la respuesta cambia lo que se construye.

## Comandos
- Instalar: `bash herramientas/instalar-nube.sh`
- Modelo: `/opt/blender-py/bin/python herramientas/blender/<modelo>.py [pieza]` (con `--sin-vista` se salta la vista previa)
- Sonidos: `/opt/blender-py/bin/python herramientas/sonido/sintesis.py [nombres]` (`miedo`: los de `miedo.py`)
- Lo que se oye, grabado: `godot --headless --audio-driver Dummy --path . --max-fps 60 -- --autopiloto --rapidez=1 --escena=12 --hasta=12 --grabar=ruta.wav`
- Importar: `godot --headless --path . --import` (después de cambiar un `.glb`, un sonido o una textura)
- Todo sin manos: `godot --headless --path . -- --autopiloto`; solo la demo: `--hasta=8`
- Lo mismo en 10 s y más fiel: `godot --headless --path . --fixed-fps 60 -- --autopiloto --rapidez=1`
- Una escena: `--escena=5 --hasta=5`; todas por separado y a la vez: `herramientas/autopiloto.sh`
- Las otras respuestas de los diálogos: `--elige=1`, `--elige=2`
- Diez personas torpes que se distraen y se pierden: `herramientas/torpes.sh 1 10`; solo la segunda parte: `herramientas/torpes.sh 1 10 9 13`; una sola, `--torpe=9`. Distancia y ángulo de cada objetivo: `--metas`; dónde va cada diez segundos: `--traza`
- Captura: `xvfb-run -a godot --path . -- --captura=11`; varias: `herramientas/capturar.sh 04 11` (borrador rápido: `RES=960x540`)
- Mirar el escenario desde donde sea: `--captura=3 --ojo=x,alto,z,miraX,miraY,miraZ --luz=noche --salida=ruta.png`; tamaño del píxel: `--pixel=N`
- Triángulos, llamadas y carga de un plano: `--captura=NN --medir`
- Momentos que no son un plano: `--captura=18 --corre=3.2`, `15 --orilla=0.9,12.9,128`, `15 --ronda=1`, `17 --vuelta=2`, `8 --cinta=3`, `12 --cara=vacia`, `19 --tumba=0.6 --manta=-0.1`, `20 --tapan=1`
- Texturas del mundo: `/opt/blender-py/bin/python herramientas/blender/texturas_ps2.py [nombres]`
- Menú, seguir, noches, opciones, pausa, tarjeta o final: `--pantalla=menu --salida=ruta.png`
- Fotos de lo que ve quien juega: `herramientas/fotos.sh carpeta escena cada_cuantos_segundos`
- Con teclado y ratón del sistema, sin autopiloto: `herramientas/teclado.sh carpeta pasos.sh`
- Textos contra el guion: `python3 pruebas/verificar_textos.py`
