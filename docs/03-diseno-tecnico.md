# Diseño técnico

## Motor y herramientas

- **Godot 4.8 estable**, GDScript, escenas de texto (`.tscn`). Unity queda descartado: pide licencia activada y no se instala bien en una máquina en la nube.
- **Blender como módulo de Python** (`bpy`), sin ventana. Cada modelo sale de un script en `herramientas/blender/` y se exporta a `.glb`. Nada se modela a mano, así todo se puede regenerar y corregir.
- `bash herramientas/instalar-nube.sh` instala las dos cosas. **Ese script nunca se ha ejecutado todavía**: si algo falla, se corrige y se sube.
- La nube no tiene tarjeta gráfica. Las capturas se hacen con `xvfb` y render por software. Es lento, pero fiel. Los FPS medidos ahí no significan nada.

## Estructura

```
project.godot
escenas/            una por escena del guion, más jugador.tscn e interfaz.tscn
guiones/            GDScript: jugador, interaccion, contorno, reloj, dialogo, director
datos/posturas/     contornos en JSON, generados desde Blender
datos/dialogos.json todos los textos del juego
modelos/            .glb generados (se suben al repo)
materiales/  sonidos/  fuentes/
herramientas/blender/   un script por modelo y comun.py
herramientas/sonido/    síntesis en Python
pruebas/            autopiloto y verificaciones
capturas/           los veinte planos de los dos storyboards
docs/               guías y ESTADO.md
```

## Sistemas

### Jugador
Primera persona, caminar, apurar el paso (**Mayús**) y agacharse, sin saltar. Las pisadas suenan según el suelo: hojarasca, asfalto, musgo, ceniza, roca o tablas. Tres acciones: **E** interactuar, **F** linterna, **Q** mirar el reloj. Ratón para mirar y arrastrar. Mando opcional.

### Contornos (el sistema que define el juego)
La postura es **un solo dato** que se usa en todo: el modelo acostado, los hongos y, en el juego completo, el cerro.

1. Un script de Blender pone el cuerpo base en la postura, lo mira desde arriba y extrae la silueta.
2. La guarda como polígono cerrado en metros: `datos/posturas/<nombre>.json` → `{ "puntos": [[x, z], ...], "largo_m": 1.7 }`.
3. `contorno.gd` recorre el polígono y coloca un hongo cada 6 a 9 cm, con variación de tamaño, giro y desplazamiento (máximo 1,5 cm hacia afuera). Usa `MultiMeshInstance3D`.
4. Función única: `brotar(postura, escala, duracion)`. Los hongos salen de la tierra en orden, siguiendo el recorrido.

Posturas: `jugador_lado`, `jugador_boca_arriba`, `jugador_brazo`, `dee_tabla`, `mejor_lugar`, `matrimonial`, `borroso`.

**Prueba obligatoria:** vista desde arriba, la silueta de `mejor_lugar` tiene que dejar ver la rodilla doblada, la mano bajo la mejilla y el meñique. El meñique se exagera un 30 % para que se lea.

### Recolección
Estados de cada bulto: `oculto → descubierto → en_mano → cortado o devuelto → tapado`. Tipos: `matsutake`, `amanita`, `pina`, `blanco`. Cada hongo tiene peso, anillo entero o roto, y olor. Todo se siente con la mano: la hojarasca se aparta arrastrando, no con una barra de progreso.

### Puesto de Lyle
Balanza con aguja que responde al peso, con rebote. Cartón con precio escrito a mano que cambia cada 25 s. Pago = peso × precio.

### Reloj
Reloj digital de pulsera dentro del mundo; no hay hora en la interfaz. `reloj.gd` maneja la hora y su velocidad. En la escena 8 pasa de 4:00:59 a 4:00:00.

### Diálogo
Subtítulos con el nombre y hasta tres opciones. Los textos salen de `datos/dialogos.json`. La caja nunca tapa lo que hay que mirar.

### Dee y los demás
**Casi sin animación, a propósito.** Dee tiene poses fijas: agachada de espaldas, de pie con brazos cruzados, sentada con taza, acostada como tabla, acostada en `mejor_lugar`, incorporándose. Entre poses hay un corte, un parpadeo o el jugador mirando a otro lado (el chiste de «Voltéate» existe por eso). Solo se mueven la respiración, los ojos y el dedo.

### Director
`director.gd` avanza por las trece escenas y permite saltar a cualquiera con `--escena=N`. Las ocho primeras son la demo (`--hasta=8`). `partida.gd` guarda al empezar cada escena; el menú ofrece «Seguir» y la lista de noches ya vistas.

### Lugares
Cada lugar es un `conjunto_*.gd` que se arma una vez y se guarda: `bosque`, `campamento` (carretera, puesto, fogata y claro), `ladera` (el bosque quemado), `sendero` y `cresta`. `reponer()` lo deja como al principio; una escena puede cambiar de lugar a la mitad con `dir.mudar()`.

- **El sendero no termina** porque es un azulejo de 34 m repetido en las dos direcciones. Quien camina de verdad avanza; el lugar es el que se repite. Los árboles usan `periodo` para tener el mismo tono en cada copia.
- **La cresta** dibuja el valle entero a escala real: la silueta es la de `mejor_lugar.json` multiplicada por 940. Mide casi dos kilómetros. La línea blanca es una cinta aparte (`raya.gdshader`), no hongos sueltos.

### El bosque como un solo cuerpo
`ambiente.gd` tiene dos números: `respira` mece todos los árboles a la vez, al ritmo del sonido `aliento` (once segundos), y `tumba` los acuesta hasta 75°. Los dos salen por el uniforme global `inclina`, que leen follaje y troncos. `agua_a_otra_hora()` le da al reflejo un cielo distinto del que hay arriba.

## Cómo se prueba

- `--autopiloto` juega todo sin manos, a velocidad acelerada, y falla si alguna escena no se completa o si hay un error en consola.
- `--captura=NN` coloca la cámara de ese plano, espera a que todo cargue y guarda `capturas/plano-NN.png`.
- **Las capturas se miran.** Después de generarlas hay que abrirlas y compararlas con el storyboard. Un plano que no se entiende se rehace.

## Interfaz

Sin minimapa, marcadores de misión, barra de vida ni inventario con cuadrícula. La canasta se mira en el mundo. Menú: Seguir, Jugar, Noches, Opciones (sensibilidad, invertir, volumen, subtítulos, brillo, reflejos, imagen) y Salir. Los avisos muestran la tecla dibujada. Al inicio, una línea: «No uses este juego para reconocer hongos de verdad».

## Fuera del juego

Otros idiomas, logros, tienda, enemigos, sustos de volumen.
