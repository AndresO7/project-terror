# Estado

**La demo se juega entera, de principio a fin, y ahora se ve como un juego de PlayStation 2.** Los hitos 0 a 4 están hechos. No se recortó nada de la lista del plan.

**Lo que falta es de personas, no de código:** nadie la ha jugado con ratón y teclado, nadie ha oído los sonidos y nadie la ha visto correr en una tarjeta gráfica. Empieza por ahí.

| Hito | Estado | Cómo se comprobó |
| --- | --- | --- |
| 0. Herramientas | Hecho | `instalar-nube.sh` corrido varias veces: la primera tarda unos 20 s, las demás 1 s |
| 1. El contorno se lee | Hecho | Planos 04 y 11 abiertos con el estilo nuevo: se distinguen rodilla, mano y meñique |
| 2. Demo entera | Hecho | El autopiloto completa las ocho escenas: 0 errores, 0 reglas rotas, 12,0 min de juego |
| 3. Modelos, luz y sonido | Hecho, sonido sin oír | Los doce planos en `capturas/`, a 1920×1080, mirados uno por uno contra el storyboard; `carretera.png` y `tienda.png` son fotos extra |
| 4. Entrega | Hecho, sin abrir en Windows | GitHub Actions exporta y deja `demo-windows`; el `.exe` no se ha abierto en un PC |

Versiones: Godot 4.8 estable, Blender 5.3.1 (como `bpy`), Python 3.13.

## El cambio de estilo

El autor pidió *low poly* de PlayStation 2 y más mundo: casas, letreros, suelo con reflejos, árboles y vegetación. Reemplaza a la trama de tinta del documento de arte original, que ya está actualizado. Se rehízo todo lo que se ve:

- **Imagen:** el 3D se dibuja a unas 480 líneas, con 15 bits de color y tramado. Los textos van encima, nítidos. No se puede cambiar en Opciones; con `--pixel=1` se ve sin agrandar.
- **Personajes, manos y objetos:** pocos triángulos, con pliegues, costuras y sombras pintados en la textura (`hornear.py`). Dee bajó de 30 000-38 000 triángulos por pose a unos 5 500-7 000 con cabeza; los recolectores, de 23 000 a unos 5 200.
- **Bosque:** trece árboles de seis clases, helechos, arándanos, pasto, ramas, piedras y hojarasca por manchas.
- **Carretera:** asfalto mojado, tienda cerrada, cabaña con luz, casa rodante con el televisor prendido, postes con cables, letreros, y tres puestos lejanos con su lámpara.
- **Ambiente:** cielo con nubes y estrellas, siluetas del bosque al fondo, bancos de niebla, hojas que caen y polvo en la luz.
- **Reflejos:** carretera, charcos y lago reflejan la escena de verdad, dibujándola otra vez en chico.

## Qué se comprobó y cómo

- **Demo completa.** `godot --headless --path . --fixed-fps 60 -- --autopiloto --rapidez=1` termina en unos 20 s: ocho escenas, 0 errores, 0 reglas rotas. El autopiloto aprieta las teclas y mueve el ratón con eventos de entrada, pero sabe adónde ir: no prueba que una persona lo entienda.
- **Las otras opciones.** Con `--elige=1` y `--elige=2` el autopiloto escoge la segunda o la tercera respuesta en cada diálogo, duerme en las otras dos posturas y espera a que cambie el precio del cartón. Las dos terminan bien.
- **Jugadores torpes.** Catorce personas simuladas terminan la demo, entre 12,9 y 16,3 minutos. Se distraen, se pierden, aprietan teclas de más y miran a otro lado (`herramientas/torpes.sh`). Prueba que nadie queda atascado; no prueba que se diviertan.
- **Los hongos brotan al levantarse.** El autopiloto mira el juego diez veces por segundo y falla si hay hongos crecidos donde alguien sigue acostado (salvo la escena 7 y lo que queda de ella en la 8). Se comprobó que la prueba sirve: en una copia con el error puesto a propósito, falla.
- **Los dos silencios.** El autopiloto mide el volumen de los ambientes. En el claro se cortan en 0,68 s y en el plano 11 en 0,58 s. Los dos duran más de 20 s.
- **Textos.** `python3 pruebas/verificar_textos.py` compara el guion con `datos/dialogos.json` letra por letra: están los 36. Tres textos del juego no están en el guion: el aviso de los hongos (viene del diseño técnico), «A pino.» (olor de la piña) y la etiqueta «EL DE LA HAMACA».
- **El único blanco puro son los hongos.** Se contaron los píxeles casi blancos (235 o más en los tres canales) de los doce planos: solo aparecen en los planos 04, 05, 07, 10 y 11, los que tienen hongos blancos. En Opciones había un texto en blanco; ya es crema. El filtro de pantalla recorta a crema todo lo que no son hongos, así que en el resto de la demo debería cumplirse igual, pero solo se midieron los planos y el menú.
- **Los doce planos.** Se abrieron todos con el estilo nuevo. El 11 y el 12 también en recorte vertical. La prueba de los dos segundos con alguien que no haya jugado **no se ha hecho**.
- **Menú, opciones, pausa y pantalla final.** Fotografiados con `--pantalla=menu|opciones|pausa|final`. Las tildes, «ñ», «¿» y «¡» salen bien.
- **Exportación.** GitHub Actions genera la versión de Windows en cada subida. El `.exe` no se abrió: esta máquina es Linux.

## Quedó flojo

1. **Los sonidos.** Son 58, todos sintetizados. Solo se midieron pico, volumen medio y salto al repetir. La melodía de Dee, los murmullos y la risa son los que más pueden sonar falsos.
2. **El rendimiento.** Aquí se dibuja por software, así que no se sabe a cuántos cuadros corre. Lo contado por cuadro, sumando sombras y reflejo: entre 510 000 y 1 310 000 triángulos y de 300 a 1 400 llamadas de dibujo; lo más pesado son el puesto (03) y los seis recolectores (05). Si va lento, lo primero es quitar el reflejo (`guiones/reflejo.gd`) y bajar el pasto en `Mundo.sotobosque`.
3. **La recolección.** Funciona, pero nadie ha sentido si da gusto arrastrar la hojarasca y cortar.
4. **La duración.** Son 12,0 minutos con autopiloto y unos 14 con un jugador torpe. El plan pide de 12 a 15.
5. **Orientación.** En la escena 1, la carretera queda a 25 m y detrás de quien juega (127°). En la 4 hay objetivos a más de 120°. Los torpes los encuentran, pero una persona puede dudar.
6. **Recolectores.** Cambian de talla, cabeza y pijama, pero comparten la manera de estar parados.
7. **Las texturas repiten** si se mira el suelo de lejos y con calma.
8. **El mando** está asignado, pero nunca se probó.
9. **Plano 10.** Se entiende, pero es el más oscuro. En un monitor mal calibrado las tazas pueden perderse; el brillo se ajusta en Opciones.

## Decisiones tomadas

- **Poses como modelos separados, sin esqueleto animado.** El diseño pide poses fijas, y así cada una se modela entera con la ropa bien puesta. `cuerpo_base` queda solo para sacar las siluetas.
- **PlayStation 2, no 1.** Las texturas no tiemblan ni los vértices saltan.
- **Los letreros de la carretera no están en el guion:** «ABARROTES», «HIELO», «CERRADO», «GASOLINA», «HIELO · CAFÉ», «LUNES NO», «Lago 1», «Pueblo 19», «CAMPAMENTO», «DESPACIO». Son ambiente: no se leen con ningún botón y ninguno insinúa la causa. Si alguno estorba, se borra en `guiones/carretera.gd`.
- **Nada de la carretera se puede usar ni visitar.** Son fondos, para que el campamento esté en algún lado.
- **Los hongos se achican cerca de las manos.** Con tamaño parejo, los dedos y el meñique se volvían un bulto. El meñique de la silueta es un 45 % más largo; el diseño pedía 30 % y no se leía.
- **La imagen tiene un tope de brillo** y los hongos blancos se dibujan después, encima. Los matsutakes y amanitas usan un material aparte, crema, teñido por la luz y con su propio tope.
- **Los charcos nunca reflejan el cielo entero.** De día quedaban tan claros que competían con los hongos.
- **Sin motor de física.** El suelo es una función de altura y los obstáculos son círculos. Es más simple y nadie se atasca.
- **De 3:58 a 4:00 pasan dos minutos de verdad** en la escena 5, para que el jugador pueda mirar el reloj y comprobarlo.
- **«Subir al tronco»** es un texto de interacción que no estaba en el guion. Sin él, nada decía que hay que subir para ver el contorno.
- **El musgo del claro tiene el fondo plano**, para que el contorno del plano 11 no se deforme con la pendiente.
- **En la escena 7 las tazas son claras.** Las azules desaparecían con luz de brasas.
- **`docs/06-encargo-modelos.md`** sirve para pedir modelos a otra instancia. Es opcional: el juego ya tiene una versión propia de los cinco paquetes.

## Cómo seguir

- Mirar lo que vería quien juega: `herramientas/fotos.sh carpeta escena cada_cuantos_segundos`.
- Repetir capturas: `herramientas/capturar.sh 04 11`.
- Saltar a una escena: `godot --path . -- --escena=5`.
- Rehacer un personaje: `/opt/blender-py/bin/python herramientas/blender/gente.py enorme:parado` y mirar `vistas/`. Si cambia el cuerpo, hay que rehacer también las siluetas (`siluetas.py`), porque los contornos salen de ahí.
