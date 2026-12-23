# Plan de la demo

Los hitos van en orden. Cada uno termina con un commit, la rama subida y una entrada en `docs/ESTADO.md`. Si la sesión se corta por el límite de uso, la siguiente lee `ESTADO.md` y sigue desde ahí.

## Hito 0. Las herramientas funcionan
- [x] `instalar-nube.sh` corre completo, y correrlo dos veces no rompe nada.
- [x] Un script de Blender genera `hongo_blanco.glb` y su vista previa.
- [x] Godot lo importa y guarda una captura con luz y sombra.
- [x] `ESTADO.md` anota las versiones reales y cuánto tardó la instalación.

## Hito 1. El contorno se lee
Es el riesgo más grande, así que va primero.
- [x] `cuerpo_base` en la postura `mejor_lugar` y su silueta en JSON.
- [x] Contorno de hongos generado desde ese JSON.
- [x] Capturas de los planos 04 y 11 con el efecto de tinta (después reemplazado por la imagen de PlayStation 2).
- [x] Se distinguen rodilla, mano y meñique. Si no, se corrige aquí, antes de seguir.

## Hito 2. La demo entera, en cajas grises
- [x] Las ocho escenas se juegan de principio a fin con todos los textos.
- [x] El autopiloto la completa sin errores.
- [ ] La recolección ya da gusto con formas simples: arrastrar, levantar, girar, cortar.

## Hito 3. Modelos, luz y sonido
- [x] Todos los modelos de prioridad 1 y 2 puestos; los de prioridad 3, después.
- [x] Los doce planos capturados y revisados uno por uno.
- [x] Sonido completo, con los dos silencios en su lugar.

## Hito 4. Se puede entregar
- [x] Menú, opciones y pantalla final.
- [x] Exportación para Windows sin errores.
- [x] El flujo de GitHub Actions deja el `.zip` descargable.
- [x] `README.md` explica cómo jugarla en tres pasos.
- [x] `ESTADO.md` lista con franqueza lo que quedó flojo.

## Hito 5. La segunda parte (pedida después de la demo)
Guion en `07-guion-segunda-parte.md`: noches séptima, octava y última.
- [x] Escenas 9 a 13 jugables de principio a fin, con guardado y selección de noche.
- [x] Tres lugares nuevos: la ladera quemada, el sendero que no termina y la cresta con el valle.
- [x] Las señales de horror cósmico sembradas y cobradas (tabla en el guion).
- [x] Planos 13 a 20 capturados y revisados.
- [ ] Alguien que no jugó mira el plano 18 y dice «ahí hay alguien acostado» en menos de cinco segundos.

## Si el tiempo no alcanza, se recorta en este orden
1. Los seis recolectores bajan a tres.
2. El ladrón de la escena 5.
3. La radio de Lyle.
4. Las tres posturas del jugador bajan a una.

**Nunca se recorta:** el propio contorno visto desde el tronco, los hongos que brotan cuando Dee se levanta, «cinco minutos más», el plano 11 y el reloj.
