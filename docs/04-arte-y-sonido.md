# Arte y sonido

## La idea visual

**Un juego de terror de PlayStation 2 que alguien guardó en un cajón.**

- **Pocos polígonos y texturas chicas.** El detalle no se modela, se pinta: pliegues, costuras, corteza, óxido y sombra de los huecos van dentro de una textura de 64 a 256 píxeles con paleta corta.
- **La imagen 3D se dibuja a unas 480 líneas** y se agranda sin suavizar, con 15 bits de color y tramado de 4 × 4. Los textos y menús van encima, nítidos.
- El color es el de una película Kodak vencida: ocres, verde oliva, azul de anochecer, poca saturación.
- **Sombras duras y niebla que se nota.** El bosque del fondo son siluetas pintadas en el cielo. El cielo pasa por el mismo filtro que el suelo: si no tiene tramado, parece pegado.
- **El agua refleja de verdad**, con el truco de la época: el mundo se dibuja otra vez, en chico, desde una cámara espejada bajo el suelo. Carretera, charcos y lago.
- **El único blanco puro del juego son los hongos.** Nada más puede ser blanco: ni la luna, ni la ropa, ni el texto, ni un cartel encendido.

No es PlayStation 1: las texturas no tiemblan y los vértices no saltan.

**La cámara de video** es la otra manera de ver: cinta de 1993, líneas que tiemblan, color corrido y, con **F**, un visor nocturno verde y sucio. Los ojos ven oscuro; la cámara ve lo que ellos no. Los letreros de la cámara usan VT323.

**Qué reemplaza.** La primera idea era una foto con las sombras dibujadas en trama de tinta. Se construyó, funcionaba, y se cambió por esta a pedido del autor.

## Lo que evita el aspecto genérico

- Nada de bosque azul con niebla y linterna temblorosa todo el tiempo. La mitad de la demo pasa con luz de tarde.
- Nada de árboles repetidos en cuadrícula. Trece modelos de seis clases: abetos de Douglas con raíz ancha, pinos ralos, arces con hojas naranjas, troncos secos, renuevos. El suelo tiene helechos, arándanos, pasto y hojarasca por manchas.
- **La orilla de la carretera está habitada, no embrujada:** una tienda cerrada, una cabaña con luz, una casa rodante con el televisor prendido, otros puestos a lo lejos. Nada de eso se usa y nada insinúa la causa.
- Nada de viñeta fuerte, grano exagerado ni aberración cromática, salvo dentro de la cámara.
- **La gente dormida va tapada.** Asoman el pelo y una mano. Noche a noche son un poco más largos: 3 % en la escena 5, 20 % en la última.
- **Quien arropa** casi nunca recibe luz de frente. Si son varios, ninguno es copia: cambian la ropa, la altura, la postura y la cabeza (`Quien.otro`).
- Los personajes no son maniquíes lisos. Llevan proporciones algo exageradas, ojeras dibujadas en la textura, ropa con volumen y una silueta propia.

## Modelos (scripts de Blender)

Unidades en metros, origen en la base, nombres en español sin tildes, `.glb` con materiales simples. `comun.py` tiene lo compartido, incluida **una vista previa en PNG de cada modelo** (`vistas/`), para mirarlo antes de meterlo en el juego.

**Cómo se hace un personaje:** se modela fino con volúmenes que se funden (`sdf.py`), se reduce a pocos triángulos y `hornear.py` pinta en su textura el color, los pliegues, las costuras y la sombra del modelo fino. Cada pose se hace entera; no hay huesos.

| Modelo | Triángulos | Textura | Script |
| --- | ---: | --- | --- |
| Cuerpo de un recolector / Lyle / Dee, por pose | 2 900 / 3 600 / 3 400 a 4 500 | 256 por prenda, 64 a 128 en manos y pies | `gente.py`, `dee.py` |
| Cabeza, por expresión, con pelo y gorro | 2 100 a 2 800 | 256 la cara, 128 lo demás | `cabeza.py` |
| Manos del jugador, con manga y reloj | 2 300 a 2 800 | 256 | `manos.py` |
| `hongo_blanco`, 3 variantes | 210 | — | `hongo_blanco.py` |
| Matsutakes, amanita, piña | 2 500 | — | `hongos.py` |
| Árboles, 13 modelos | 200 a 1 100 | 128 × 256 la corteza, 256 las ramas | `arboles.py` |
| Helechos, pasto, arbustos, piedras, ramas | 6 a 180 | 64 a 128 | `arboles.py` |
| Árboles quemados, 3 modelos | 144 a 224 | 128 × 256 | `arboles.py` |
| Teléfono, reloj de pared, cajas, riscos, pinitos del valle | 5 a 402 | 128 | `noches.py` |
| Tienda, cabaña, casa rodante, cobertizo | 130 a 1 000 | 128 por material | `carretera.py` |
| Letreros, postes, surtidor, buzón | 20 a 210 | 128 | `carretera.py` |
| Carpas, fogata, puesto, camioneta, cocina | 760 a 3 800 | 128 o color por vértice | `objetos.py` |

Las texturas del mundo salen de `texturas_ps2.py`; las de ropa, de `texturas.py`.

**Dee:** entre 45 y 50 años, robusta, cara ancha, risa fácil y cansancio viejo. No es joven, glamurosa ni frágil.

## Sonido

Todo sale de síntesis en `herramientas/sonido/` (Python). Si se usa algo externo, tiene que ser CC0 y anotarse en `docs/CREDITOS.md`.

- **Ambientes:** viento en copas, lluvia sobre plástico, grillos, fogata, lámpara de gas.
- **Manos:** hojarasca, corte, raspado de navaja, balanza, cafetera, café servido.
- **La melodía de Dee:** cuatro notas originales que nunca resuelven. En la escena 1 las silba; en la 7 las tararea.
- **Brotar:** cinta que se despega, muy suave, muchas veces.
- **El silencio avisa.** En el claro y en el plano 11 el ambiente se corta en menos de un segundo. **Los grillos se callan cuando alguien anda cerca**: es la única alarma del juego, y nadie la explica.
- **Los golpes son pocos** (escenas 5, 8, 10 y cuando lo encuentran), y en Opciones se pueden callar. Van ásperos, entre 30 y 80 golpes por segundo.
- **La noche tiene vida:** cada 13 a 32 segundos, una rama, un búho o algo que pisa hojas, lejos. Nunca es nada.
- **La voz de la hora** se arma con pedazos de cinta, como la de verdad, y dice la hora que es. En la última noche siempre dice las cuatro, cada vez más lento.
- **Respirar:** aguantar el aire ahoga todo lo demás y deja el corazón. Correr deja un jadeo, que también se oye.
- **El soplo:** un grave de once segundos que entra y sale, a la vez que todos los árboles. Cuando se corta, en la cresta, se nota más que cuando sonaba.
- **El bosque que se acuesta** (escena 13): crujidos bajos y largos, sin golpe final.
- **Pisadas por suelo:** hojarasca, asfalto, musgo, ceniza, roca y tablas, cinco de cada una, talón y punta. Descalzo suena distinto.
- No hay música, salvo la radio de Lyle, muy baja, con algo original que suene a *country* de madrugada.

## Letra

Subtítulos en una serif legible con tildes, ñ y signos de apertura (licencia OFL). Los cartones se escriben con letra a mano, en mayúsculas torcidas. Hay que comprobar «¿», «¡», «ñ» y «á» en pantalla.
