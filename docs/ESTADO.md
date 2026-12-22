# Estado

**La demo se juega entera, de principio a fin.** Los hitos 0 a 4 están hechos. No se recortó nada de la lista del plan: están los seis recolectores, el ladrón, la radio de Lyle y las tres posturas.

**Lo que falta es de personas, no de código:** nadie la ha jugado con ratón y teclado, nadie ha oído los sonidos y nadie la ha visto correr en una tarjeta gráfica. Empieza por ahí.

| Hito | Estado | Cómo se comprobó |
| --- | --- | --- |
| 0. Herramientas | Hecho | `instalar-nube.sh` corrido varias veces: la primera tarda unos 20 s, las demás 1 s |
| 1. El contorno se lee | Hecho | Planos 04 y 11 abiertos y corregidos hasta que se distinguen rodilla, mano y meñique |
| 2. Demo entera | Hecho | El autopiloto completa las ocho escenas: 0 errores, 0 reglas rotas, 11,8 min de juego |
| 3. Modelos, luz y sonido | Hecho, sonido sin oír | Los doce planos en `capturas/`, a 1920×1080, mirados uno por uno contra el storyboard |
| 4. Entrega | Hecho, sin abrir en Windows | GitHub Actions exporta y deja `demo-windows`; el `.exe` no se ha abierto en un PC |

Versiones: Godot 4.8 estable, Blender 5.3.1 (como `bpy`), Python 3.13.

## Qué se comprobó y cómo

- **Demo completa.** `godot --headless --path . -- --autopiloto` termina en unos 70 s. Con `--fixed-fps 60 -- --autopiloto --rapidez=1` termina en 10 s y es más fiel, porque cada cuadro dura lo mismo que en un PC a 60 cuadros por segundo. El autopiloto aprieta las teclas y mueve el ratón con eventos de entrada, pero sabe adónde ir: no prueba que una persona lo entienda.
- **Las otras opciones.** Con `--elige=1` y `--elige=2` el autopiloto escoge la segunda o la tercera respuesta en cada diálogo, duerme en las otras dos posturas y espera a que cambie el precio del cartón. Las tres pasadas terminan bien.
- **Los hongos brotan al levantarse.** El autopiloto mira el juego diez veces por segundo y falla si hay hongos crecidos donde alguien sigue acostado (salvo la escena 7 y lo que queda de ella en la 8). Se comprobó que la prueba sirve: en una copia con el error puesto a propósito, falla.
- **Los dos silencios.** El autopiloto mide el volumen de los ambientes. En el claro se cortan en 0,68 s y en el plano 11 en 0,58 s. Los dos duran más de 20 s.
- **Textos.** `python3 pruebas/verificar_textos.py` compara el guion con `datos/dialogos.json` letra por letra: están los 36. Tres textos del juego no están en el guion: el aviso de los hongos (viene del diseño técnico), «A pino.» (olor de la piña) y la etiqueta «EL DE LA HAMACA».
- **Los doce planos.** Se abrieron todos. El 11 y el 12 también en recorte vertical. La prueba de los dos segundos con alguien que no haya jugado **no se ha hecho**.
- **La trama de tinta no vibra más que la imagen sin ella.** Medido en un paneo lento del plano 01, a 960×540: entre cuadros alineados cambia el 44 % del detalle con trama y el 45 % sin ella (`pruebas/medir_trama.py`). Es un solo plano y una sola velocidad.
- **Menú, opciones, pausa y pantalla final.** Fotografiados con `--pantalla=menu|opciones|pausa|final`. Las tildes, «ñ», «¿» y «¡» salen bien.
- **Paquete exportado.** El `.pck` del preset de Windows se generó aquí y el autopiloto lo completó. Contiene los mismos datos que lleva el `.exe`, pero el `.exe` en sí no se abrió: esta máquina es Linux y su red no deja bajar el artefacto.

## Quedó flojo

1. **Los sonidos.** Son 58, todos sintetizados. Solo se midieron pico, volumen medio y salto al repetir. La melodía de Dee, los murmullos y la risa son los que más pueden sonar falsos.
2. **El rendimiento.** Aquí se dibuja por software. Los personajes pasan del presupuesto del documento de arte: Dee tiene unos 30 000 a 38 000 triángulos por pose, contra 8 000; los recolectores, 23 000 contra 5 000. El hongo blanco sí cumple (294). Si va lento, lo primero es bajar los triángulos en `desde_campo(...)` de `dee.py` y `gente.py`.
3. **La recolección.** Funciona, pero nadie ha sentido si da gusto arrastrar la hojarasca y cortar.
4. **La duración.** Son 11,8 minutos con autopiloto, que no se distrae. El plan pide de 12 a 15; una persona debería tardar más, pero no está medido.
5. **Manos y ropa.** El borde entre la manga y la piel sale dentado en algunos planos (se nota en el 09). Las muñecas son gruesas.
6. **Recolectores.** Comparten cuerpo: cambian talla, cabeza y pijama. De cerca se nota.
7. **El mando** está asignado, pero nunca se probó.
8. **Plano 10.** Se entiende, pero es el más oscuro. En un monitor mal calibrado las tazas pueden perderse; el brillo se ajusta en Opciones.

## Decisiones tomadas

- **Poses como modelos separados, sin esqueleto animado.** El diseño pide poses fijas, y así cada una se modela entera con la ropa bien puesta. `cuerpo_base` queda solo para sacar las siluetas.
- **Los hongos se achican cerca de las manos.** Con tamaño parejo, los dedos y el meñique se volvían un bulto. El meñique de la silueta es un 45 % más largo; el diseño pedía 30 % y no se leía.
- **La trama va anclada al mundo**, no a la pantalla.
- **La imagen con tinta tiene un tope de brillo de 0,93** y los hongos se dibujan después, encima. Así nada más llega a blanco puro. Los matsutakes y amanitas usan un material aparte, crema y teñido por la luz.
- **Sin motor de física.** El suelo es una función de altura y los obstáculos son círculos. Es más simple y nadie se atasca.
- **De 3:58 a 4:00 pasan dos minutos de verdad** en la escena 5, para que el jugador pueda mirar el reloj y comprobarlo.
- **«Subir al tronco»** es un texto de interacción que no estaba en el guion. Sin él, nada decía que hay que subir para ver el contorno.
- **El musgo del claro tiene el fondo plano**, para que el contorno del plano 11 no se deforme con la pendiente.
- **En la escena 7 las tazas son claras.** Las azules desaparecían con luz de brasas.

## Cómo seguir

- Mirar lo que vería quien juega: `herramientas/fotos.sh carpeta escena cada_cuantos_segundos`.
- Repetir capturas: `herramientas/capturar.sh 04 11`.
- Saltar a una escena: `godot --path . -- --escena=5`.
