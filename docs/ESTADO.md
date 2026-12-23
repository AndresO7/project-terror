# Estado

**El juego se juega entero, de la primera noche a la última, y ahora va por *Fears to Fathom* y *Outlast 2*** (pedido de quien dirige, diciembre de 2026), con la historia de siempre: Lovecraft y Junji Ito. El rumbo está en `docs/08-miedo.md`.

**Lo que falta es de personas, no de código:** nadie lo ha jugado de principio a fin, nadie ha oído los sonidos y nadie lo ha visto correr en una tarjeta gráfica. **Si asusta o no, todavía no se sabe.** Empieza por ahí.

| Hito | Estado | Cómo se comprobó |
| --- | --- | --- |
| 0. Herramientas | Hecho | `instalar-nube.sh` corrido varias veces. La línea nueva de `espeak-ng` se instaló a mano; el script completo no se volvió a correr |
| 1. El contorno se lee | Hecho | Planos 04 y 11 abiertos: se distinguen rodilla, mano y meñique |
| 2. Demo entera | Hecho | El autopiloto completa las ocho escenas: 0 errores, 0 reglas rotas |
| 3. Modelos, luz y sonido | Hecho, sonido sin oír | Los planos en `capturas/`, a 1920×1080, mirados uno por uno |
| 4. Entrega | Hecho, sin abrir en Windows | GitHub Actions exporta y deja `demo-windows`; el `.exe` no se ha abierto en un PC |
| 5. Segunda parte | Hecho | El autopiloto completa las trece escenas de corrido: 0 errores, 0 reglas rotas, 23,4 minutos |
| 6. El miedo | Hecho, sin probar con nadie | Lo mismo, más las capturas de cada susto. Ver abajo |

Versiones: Godot 4.8 estable, Blender 5.3.1 (como `bpy`), Python 3.13.

## El miedo (diciembre de 2026)

La queja fue que las siluetas y la gente acostada daban risa. Era cierto: cuerpos enteros, tiesos, en fila y con luz. Lo que cambió:

- **Los dormidos van tapados hasta la oreja**, y nadie dice quién los tapó. Noche a noche son un poco más largos.
- **Hay alguien que tapa.** Alto, descalzo, dormido de pie. No ve, oye. No mata: acuesta, tapa, y donde uno quedó brota su forma.
- **Una cámara de video de 1993 con visor nocturno**, desde la escena 4. Hay cosas que solo se ven por ella.
- **Se juega distinto:** agacharse, aguantar la respiración, hacerse el dormido en una cama libre (10), y bajar corriendo con muchos pies descalzos detrás (12). Si voltea, están quietos; en cada parpadeo de la linterna están más cerca.
- **Los contornos son huecos** hundidos y con hongos en racimos, no una línea de tiza.
- **Un susto por escena**, sin repetir el truco. La tabla está en `08-miedo.md`. En Opciones se les quita el golpe de sonido.
- **El final cierra lo que abrió la escena 1:** alguien le sube la cobija a quien juega y la melodía por fin llega a la última nota.

**Sonido.** Pasos nuevos (cinco por suelo), jadeo al correr, ramas y búhos lejos, y grillos que se callan cuando hay alguien cerca. La hora por teléfono la dice una voz que se entiende. Son 175 archivos, todos sintetizados.

**Rendimiento.** Contado en ocho planos: de 8,0 a unos 3,2 millones de triángulos en total, con la misma imagen; las llamadas de dibujo suben cerca de una cuarta parte. El plano más pesado bajó de 1,6 millones a 0,7. El campamento se arma en 0,9 s en vez de 2,5. En Opciones hay **Calidad: baja, media o alta**.

## La segunda parte

El autor pidió más historia, más lugares y más terror lovecraftiano. Se construyó **lo que su propio relato cuenta después de la demo**, con guion en `docs/07-guion-segunda-parte.md`:

- **9. Uña.** Un café que nadie sirvió, tres mañanas de mentirle a Dee con la hora, y una cosecha de tarde entera en un bosque quemado.
- **10. El cartón.** No falta nadie: duermen todos en la misma postura. Lyle no da la mano y se va.
- **11. La fila.** Tres intentos de despertarla, el teléfono que siempre dice la misma hora y un sendero que no termina.
- **12. La cresta.** Amanece de golpe y abajo está el valle entero.
- **13. Todavía son las cuatro.** Por primera vez es verdad. El bosque se acuesta con ella.

**Qué se entendió por «lovecraftiano».** Las reglas prohíben tentáculos, cultos, monstruos y explicar la causa. Así que el miedo es de escala, de tiempo y de cuerpos que copian: el bosque respira entero, el agua refleja un cielo de otra hora, las estrellas giran con el reloj y se paran a las cuatro. Ningún texto dice qué es.

**Lo demás que cambió en todo el juego:**

- **Jugar:** apurar el paso, pisadas según el suelo, linterna que llega un poco tarde a donde se mira, guardado al empezar cada escena y selección de noche.
- **Interfaz:** teclas dibujadas en los avisos, mirilla con anillo cuando hay algo que usar, tarjeta con el nombre de cada noche, menú con hongos en la opción elegida, y opciones nuevas (reflejos, invertir, nitidez de la imagen).
- **Imagen:** el cielo se dibujaba después del filtro de consola y nunca tuvo tramado; ya pasa por él, como todo lo demás. Por eso los planos 01 a 12 se capturaron otra vez.

## El cambio de estilo

El autor pidió *low poly* de PlayStation 2 y más mundo: casas, letreros, suelo con reflejos, árboles y vegetación. Reemplaza a la trama de tinta del documento de arte original, que ya está actualizado. Se rehízo todo lo que se ve:

- **Imagen:** el 3D se dibuja a unas 480 líneas, con 15 bits de color y tramado. Los textos van encima, nítidos. En Opciones se puede elegir más nítida o más gruesa.
- **Personajes, manos y objetos:** pocos triángulos, con pliegues, costuras y sombras pintados en la textura (`hornear.py`). Dee bajó de 30 000-38 000 triángulos por pose a unos 5 500-7 000 con cabeza; los recolectores, de 23 000 a unos 5 200.
- **Bosque:** trece árboles de seis clases, helechos, arándanos, pasto, ramas, piedras y hojarasca por manchas.
- **Carretera:** asfalto mojado, tienda cerrada, cabaña con luz, casa rodante con el televisor prendido, postes con cables, letreros, y tres puestos lejanos con su lámpara.
- **Ambiente:** cielo con nubes y estrellas, siluetas del bosque al fondo, bancos de niebla, hojas que caen y polvo en la luz.
- **Reflejos:** carretera, charcos y lago reflejan la escena de verdad, dibujándola otra vez en chico.

## Qué se comprobó y cómo

- **Todo de corrido.** `godot --headless --path . --fixed-fps 60 -- --autopiloto --rapidez=1`: 0 errores, 0 reglas rotas, 23,4 minutos de juego. El autopiloto aprieta las teclas y mueve el ratón con eventos de entrada, pero sabe adónde ir: no prueba que una persona lo entienda.
- **Las otras opciones.** Con `--elige=1` y `--elige=2` escoge la segunda o la tercera respuesta y duerme en las otras posturas. Las trece escenas terminan bien las dos veces.
- **Jugadores torpes.** Seis terminan el juego completo, en unos 31 minutos; otros seis, la demo sola, entre 15 y 18. Además, doce repitieron el cruce del campamento y doce la bajada corriendo. A varios los atrapan, y todos llegan. Encontraron tres errores, ya arreglados: hongos brotados bajo alguien acostado dos veces en el mismo sitio, y dos rutas donde la prueba se atoraba. Prueba que nadie queda atascado; no prueba que asuste.
- **Teclado y ratón de verdad.** `herramientas/teclado.sh` aprieta teclas del sistema, sin autopiloto. Esta vez: cámara, visor, acercar, agacharse, aguantar el aire, correr y pausa. Antes: menú, «Continuar», linterna, reloj, recolectar y volver al menú.
- **La mezcla, medida.** Se grabó lo que suena en las escenas 3, 6, 8 y 12 (`--grabar`): ningún recorte, y la persecución sube de a poco unos 8 dB. No es lo mismo que oírla.
- **La partida guardada.** Se guardó, se cerró, y «Continuar · octava noche» entra en la escena 10. No se probó dentro del `.exe`.
- **Las llamadas opcionales al teléfono.** Las de las escenas 4 y 10 se probaron con `--telefono=1`. La de la 11 es obligatoria y la hace siempre el autopiloto.
- **Los hongos brotan al levantarse.** El autopiloto mira el juego diez veces por segundo y falla si hay hongos crecidos donde alguien sigue acostado, quien juega incluido (salvo la escena 7 y lo que queda de ella en la 8). Se comprobó que la prueba sirve: en una copia con el error puesto a propósito, falla.
- **Los silencios.** El autopiloto mide el volumen de los ambientes. En el claro se cortan en 0,68 s, en el plano 11 en 0,58 s y en la escena 13 en 1,5 s. Los tres duran más de 20 s.
- **Textos.** `python3 pruebas/verificar_textos.py` compara los dos guiones con `datos/dialogos.json` letra por letra: están los 79. Tres textos del juego no están en el guion: el aviso de los hongos (viene del diseño técnico), «A pino.» (olor de la piña) y la etiqueta «EL DE LA HAMACA».
- **El único blanco puro son los hongos.** Se contaron los píxeles casi blancos (235 o más en los tres canales) de los veinte planos: solo aparecen en 04, 05, 07, 10, 11, 14, 17 y 18, los que tienen hongos blancos. En las fotos extra, solo en `persecucion`, por la fila. El filtro de pantalla recorta a crema todo lo demás, pero solo se midieron los planos.
- **Los veinte planos.** Capturados otra vez y abiertos todos. `carretera`, `telefono`, `bosque`, `persecucion`, `faros`, `visor` y `cinta` son fotos extra; `telefono` y `bosque` son de antes de este cambio. La prueba de mostrárselos a alguien que no haya jugado (el 11 en dos segundos, el 18 en cinco) **no se ha hecho**.
- **Menú, opciones, pausa y pantalla final.** Fotografiados con `--pantalla=menu|seguir|noches|opciones|pausa|tarjeta|final`. Las tildes, «ñ», «¿» y «¡» salen bien.
- **Exportación.** GitHub Actions genera la versión de Windows en cada subida. El `.exe` no se abrió: esta máquina es Linux.

## Quedó flojo

1. **Si da miedo.** Está hecho con lo que se sabe de los dos juegos, pero el miedo solo se prueba con alguien jugando, a oscuras y con audífonos.
2. **Los sonidos.** Nadie los ha oído. Los que más riesgo tienen de sonar falsos: el tarareo, el jadeo, la risa de Dee y la respiración de quien arropa.
3. **El rendimiento real.** Aquí se dibuja por software: hay menos trabajo por cuadro, pero no se sabe a cuántos cuadros corre. Si va lento: Calidad en baja y reflejos apagados.
4. **La dificultad del cruce (10).** Afinada con jugadores simulados. Los números están en `quien.gd` (`oido`, `andar`, `venir`) y en `_tensar`/`a_escondidas` de `escena.gd`.
5. **La gente de pie sigue algo tiesa.** De espaldas y a oscuras funciona; de frente y con luz (07, 16) todavía parece muñeco.
6. **Lo oscuro.** La bajada (12) y el final (13) son casi negros a propósito. En un monitor malo se pueden perder; está el brillo en Opciones.
7. **La recolección.** Funciona, pero nadie ha sentido si da gusto arrastrar la hojarasca y cortar.
8. **La duración.** La demo dura 13 minutos con autopiloto y entre 15 y 18 con un jugador torpe; la segunda parte, 10 y unos 16. El plan pedía de 12 a 15 para la demo.
9. **Orientación.** En la escena 1, la carretera queda a 25 m y detrás de quien juega (127°). En la 4 hay objetivos a más de 120°. Los torpes los encuentran, pero una persona puede dudar.
10. **Recolectores.** Cambian de talla, cabeza y pijama, pero comparten la manera de estar parados.
11. **Las texturas repiten** si se mira el suelo de lejos y con calma.
12. **El mando** está asignado, pero nunca se probó.
13. **El sendero que no termina (11).** Para salir hay que dejar la fila y subir por las piedras iluminadas. Los torpes salen, pero una persona puede dar más vueltas de la cuenta; las piedras se iluminan más en cada una.
14. **La cosecha (9).** Es larga a propósito. Si cansa, se baja `META` en `escena_9.gd`. La tarde se acaba sola a los cuatro minutos.
15. **Plano 10.** Se entiende, pero es el más oscuro. En un monitor mal calibrado las tazas pueden perderse; el brillo se ajusta en Opciones.

## Decisiones tomadas

- **Quien arropa no mata ni persigue por maldad.** Perder es que te acuesten y te tapen. Así hay peligro sin romper el relato, y sin sangre.
- **La persecución no se anima:** el grupo se queda quieto mientras se lo mira. Da más miedo y evita ver caminar a siete muñecos.
- **El cruce se ayuda solo:** cada vez que lo encuentra oye menos, a la cuarta se fue, y a los tres minutos se va igual.
- **En el final, Dee ya no se apoya en un codo:** está tapada como todos, con los ojos abiertos. Sentada y en pijama daba risa.

- **La segunda parte no inventa un final:** sigue el relato. Las pocas líneas que no están en él van marcadas con asterisco en su guion.
- **El teléfono de la hora** es idea nueva. Dice la hora bien en las noches 3 y 8, y en la última repite «las cuatro en punto» hasta que se cuelga. No explica nada: solo se niega a avanzar.
- **La demo termina igual** con `--hasta=8`. En el juego completo, la escena 8 cierra con el título y sigue.
- **Los hongos de contornos viejos se ven del color de la tierra**, para que en la segunda parte no compitan con los nuevos.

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
- Probar con teclado de verdad: `herramientas/teclado.sh carpeta pasos.sh`.
- Saltar a una escena: `godot --path . -- --escena=5`.
- Rehacer un personaje: `/opt/blender-py/bin/python herramientas/blender/gente.py enorme:parado` y mirar `vistas/`. Si cambia el cuerpo, hay que rehacer también las siluetas (`siluetas.py`), porque los contornos salen de ahí.
