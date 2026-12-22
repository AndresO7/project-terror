# Arte y sonido

## La idea visual

**Una foto desteñida de los noventa sobre la que alguien dibujó las sombras con tinta.**

- El color es el de una película Kodak vencida: ocres, verde oliva, azul de anochecer, poca saturación.
- Las sombras no son negras y lisas: son **trama de tinta**, líneas finas que se juntan mientras más oscuro está. Es un efecto de pantalla completa que usa la luminancia.
- Los bordes importantes llevan una línea fina e irregular, sacada de la profundidad.
- **El único blanco puro del juego son los hongos.** Nada más puede ser blanco: ni la luna, ni la ropa, ni el texto. Así la fila se lee sola aunque todo lo demás sea trama.

Esto tapa las limitaciones de los modelos hechos con código y da una captura que se reconoce sin ver el título.

**Es una hipótesis: nadie la ha visto funcionar todavía.** Se prueba temprano, con el plano 04. Si la trama vibra al mover la cámara o el bosque se vuelve ruido, se baja la intensidad, se ancla la trama al mundo en lugar de a la pantalla o se deja solo en las sombras profundas. Lo que no se negocia es que el contorno se lea.

**Parentescos:** *Mundaun* (texturas a lápiz) y *World of Horror* (dibujo a lo Ito en un bit). Aquí hay color, y la tinta vive solo en la sombra.

## Lo que evita el aspecto genérico

- Nada de bosque azul con niebla y linterna temblorosa todo el tiempo. La mitad de la demo pasa con luz de tarde.
- Nada de árboles repetidos en cuadrícula. Troncos gruesos de Oregón, corteza con relieve, ramas altas, suelo con helechos, piñas y troncos caídos.
- Nada de viñeta fuerte, grano exagerado ni aberración cromática.
- Los personajes no son maniquíes lisos. Llevan proporciones algo exageradas, ojeras dibujadas en la textura, ropa con volumen y una silueta propia.

## Modelos (scripts de Blender)

Unidades en metros, origen en la base, nombres en español sin tildes, `.glb` con materiales simples. Primero `comun.py` con lo compartido: ruido, materiales, exportar y **una vista previa en PNG de cada modelo**, para mirarlo antes de meterlo en el juego.

| Prioridad | Modelo | Triángulos | Lo que importa |
| --- | --- | ---: | --- |
| 1 | `hongo_blanco`, 3 variantes | 300 | Liso, tierno, un poco húmedo |
| 1 | `cuerpo_base` con esqueleto | 6 000 | Permite las posturas; manos con cinco dedos separados |
| 1 | `dee`: gorro de lana, chompa, botas; variante en pijama de patitos | 8 000 | Se la reconoce de espaldas |
| 1 | `manos_jugador` y `reloj_pulsera` | 4 000 | Están siempre en pantalla |
| 2 | `matsutake`, `amanita`, `pina` | 600 | Láminas, anillo, escamas distintas |
| 2 | `abeto`, 4 variantes; `tronco_caido`; `helecho`; `hojarasca` | 200 a 3 000 | Con niveles de detalle |
| 2 | `puesto`, `balanza`, `lampara_gas`, `carton` | 2 000 | La aguja es una pieza aparte |
| 2 | `lyle` y su camioneta con cabina | 8 000 | Cinturón puesto |
| 3 | `carpa`, `fogata`, `cafetera`, `taza`, `canasta`, `navaja` | 1 500 | La taza deja ver el meñique |
| 3 | Seis recolectores en pijama | 5 000 | Mismo cuerpo base, ropa y tamaño distintos |

**Dee:** entre 45 y 50 años, robusta, cara ancha, risa fácil y cansancio viejo. No es joven, glamurosa ni frágil.

## Sonido

Todo sale de síntesis en `herramientas/sonido/` (Python). Si se usa algo externo, tiene que ser CC0 y anotarse en `docs/CREDITOS.md`.

- **Ambientes:** viento en copas, lluvia sobre plástico, grillos, fogata, lámpara de gas.
- **Manos:** hojarasca, corte, raspado de navaja, balanza, cafetera, café servido.
- **La melodía de Dee:** cuatro notas originales que nunca resuelven. En la escena 1 las silba; en la 7 las tararea.
- **Brotar:** cinta que se despega, muy suave, muchas veces.
- **El silencio es el susto.** En el claro y en el plano 11 el ambiente se corta en menos de un segundo. No hay golpes, violines ni graves de tráiler.
- No hay música, salvo la radio de Lyle, muy baja, con algo original que suene a *country* de madrugada.

## Letra

Subtítulos en una serif legible con tildes, ñ y signos de apertura (licencia OFL). Los cartones se escriben con letra a mano, en mayúsculas torcidas. Hay que comprobar «¿», «¡», «ñ» y «á» en pantalla.
