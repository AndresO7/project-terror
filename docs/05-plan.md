# Plan de la demo

Los hitos van en orden. Cada uno termina con un commit, la rama subida y una entrada en `docs/ESTADO.md`. Si la sesión se corta por el límite de uso, la siguiente lee `ESTADO.md` y sigue desde ahí.

## Hito 0. Las herramientas funcionan
- [ ] `instalar-nube.sh` corre completo, y correrlo dos veces no rompe nada.
- [ ] Un script de Blender genera `hongo_blanco.glb` y su vista previa.
- [ ] Godot lo importa y guarda una captura con luz y sombra.
- [ ] `ESTADO.md` anota las versiones reales y cuánto tardó la instalación.

## Hito 1. El contorno se lee
Es el riesgo más grande, así que va primero.
- [ ] `cuerpo_base` en la postura `mejor_lugar` y su silueta en JSON.
- [ ] Contorno de hongos generado desde ese JSON.
- [ ] Capturas de los planos 04 y 11 con el efecto de tinta.
- [ ] Se distinguen rodilla, mano y meñique. Si no, se corrige aquí, antes de seguir.

## Hito 2. La demo entera, en cajas grises
- [ ] Las ocho escenas se juegan de principio a fin con todos los textos.
- [ ] El autopiloto la completa sin errores.
- [ ] La recolección ya da gusto con formas simples: arrastrar, levantar, girar, cortar.

## Hito 3. Modelos, luz y sonido
- [ ] Todos los modelos de prioridad 1 y 2 puestos; los de prioridad 3, después.
- [ ] Los doce planos capturados y revisados uno por uno.
- [ ] Sonido completo, con los dos silencios en su lugar.

## Hito 4. Se puede entregar
- [ ] Menú, opciones y pantalla final.
- [ ] Exportación para Windows sin errores.
- [ ] El flujo de GitHub Actions deja el `.zip` descargable.
- [ ] `README.md` explica cómo jugarla en tres pasos.
- [ ] `ESTADO.md` lista con franqueza lo que quedó flojo.

## Si el tiempo no alcanza, se recorta en este orden
1. Los seis recolectores bajan a tres.
2. El ladrón de la escena 5.
3. La radio de Lyle.
4. Las tres posturas del jugador bajan a una.

**Nunca se recorta:** el propio contorno visto desde el tronco, los hongos que brotan cuando Dee se levanta, «cinco minutos más», el plano 11 y el reloj.
