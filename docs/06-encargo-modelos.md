# Encargo de modelos 3D

> **Es opcional.** El juego ya tiene una versión propia de los cinco paquetes, hecha con los scripts de `herramientas/blender/`. Lo que llegue de este encargo reemplaza a la propia solo si queda mejor.

Prompts para pedirle a otra instancia (con Blender) lo que más se ve del juego. Cada bloque se copia tal cual.

## Cómo usarlo

1. Abre una conversación nueva por paquete. En orden de importancia: **A, Dee**; **B, manos y reloj**; **C, Lyle y los recolectores**; **D, árboles y vegetación**; **E, casas y letreros**. Si solo haces uno, que sea A.
2. Pega primero las **Reglas comunes** y, debajo, el paquete. Adjunta las capturas que indica cada uno.
3. Cuando diga que terminó, pega la **Revisión final**.
4. Devuélveme los `.glb` y los `.blend` en un `.zip` por este chat, o en una carpeta `entrega/` en una rama aparte del repo.

**Formato:** `.glb` con la textura incrustada, más el `.blend` por si hay que corregir algo. Nada de `.fbx` ni `.obj`.

**Qué no pedir:** poses, animaciones ni hongos blancos. Las poses las pongo yo con los huesos, porque tienen que calzar al centímetro con los contornos de hongos.

**Lo que se hace dentro del juego, no en Blender:** suelo, charcos, reflejos, cielo, niebla, luces y partículas. 

---

## Reglas comunes (pegar siempre primero)

```text
Vas a modelar en Blender para un juego de terror en primera persona hecho en
Godot 4.8. Ocurre en octubre de 1993, en un bosque de Oregón, entre gente que
recolecta hongos. El estilo es el de un juego de PlayStation 2 de 2001 a 2003,
como Silent Hill 2 o 3: pocos triángulos bien puestos y mucho detalle pintado
en la textura. No es estilo PS1 ni cartoon ni realismo moderno.

FORMA
- Modela a propósito en low poly. No esculpas ni generes una malla densa para
  después decimarla: quiero anillos de aristas limpios, sobre todo en hombros,
  codos, rodillas, cadera, boca y ojos.
- La silueta manda. Tiene que reconocerse a contraluz a 10 metros.
- Proporciones humanas adultas y creíbles, un poco exageradas en la cara.
- La ropa tiene volumen propio: cuelga, hace bolsas en codos y rodillas, y
  termina en puños, cuello y dobladillo con grosor. La piel nunca atraviesa
  la tela y no quedan bordes dentados donde se juntan.
- Caras cerradas, normales hacia afuera, sin caras dobles ni n-gons. Suavizado
  de normales activado, con aristas vivas solo donde haga falta.

TEXTURA
- Un solo mapa de color por material (base color), PNG de 256 x 256, salvo que
  el paquete diga otra cosa. Sin mapas de normales, metal ni rugosidad.
- Todo el detalle va pintado: arrugas de la tela, costuras, botones, ojeras,
  vello, suciedad, sombras suaves en los pliegues y una luz tenue desde
  arriba. Nada de sombras duras con dirección.
- Colores de película Kodak vencida: ocres, verde oliva, granate, azul gris,
  poca saturación.
- PROHIBIDO el blanco puro. El color más claro permitido es RGB 215, 205, 180.
  En este juego solo los hongos son blancos.
- UV sin estirar. La cara ocupa al menos un tercio de su textura. Los lados
  izquierdo y derecho de cuerpo y manos pueden compartir espacio.
- Pinta tú las texturas, a mano o por script. No uses fotos, marcas, logos
  reales ni modelos o texturas descargados que no sean CC0. Si usas algo CC0,
  dime qué es y de dónde salió.

ESQUELETO (solo paquetes A, B y C)
- Pose en A: brazos bajados unos 45 grados, palmas hacia el cuerpo, piernas
  rectas y apenas separadas, dedos relajados y separados.
- Metros, Z hacia arriba, el personaje mira hacia -Y, pies en Z = 0, origen
  entre los pies. Aplica escala y rotación antes de exportar.
- Un armature con estos huesos y EXACTAMENTE estos nombres (los pares llevan
  .L y .R; .L es el lado izquierdo del personaje):
  raiz, pelvis, columna, pecho, cuello, cabeza,
  hombro, brazo, antebrazo, mano,
  pulgar_1, pulgar_2, indice_1, indice_2, medio_1, medio_2, anular_1,
  anular_2, menique_1, menique_2, menique_3,
  muslo, pierna, pie, punta
- Cada hueso empieza en su articulación y apunta a la siguiente. Máximo 4
  influencias por vértice y pesos normalizados.
- Comprueba la deformación doblando codos a 120 grados, rodillas a 130,
  cadera a 100 y girando la cabeza 60 grados. No debe colapsar ni romperse.
  Después vuelve a la pose en A.
- No hagas animaciones.

CÓMO TRABAJAR
- Avanza por partes: primero proporciones y silueta en gris, después malla
  final, después textura, después huesos. No pases a la siguiente parte sin
  mirar la anterior.
- Al final de cada parte, renderiza desde las mismas cámaras: frente, lado,
  espalda, tres cuartos y un primer plano de la cara. Mira las imágenes de
  verdad, di qué está mal y corrígelo. Haz al menos tres vueltas de
  corrección en la cara y en las manos.
- Juzga siempre en un render de 640 x 480 sin suavizar: así se verá en el
  juego. Lo que no se entienda a ese tamaño, exagéralo.
- Mide en coordenadas globales y dame una tabla con lo pedido, lo medido y la
  diferencia. Corrige lo que se pase de 1 cm.

ENTREGA
- Un archivo .glb por modelo, con textura incrustada, armature y shape keys.
- El .blend correspondiente.
- Una hoja PNG con las vistas y otra con la malla en alambre.
- Nombres en minúsculas, en español, sin tildes ni espacios.
```

---

## Paquete A: Dee (el más importante)

Adjunta: `capturas/plano-09.png`, `plano-11.png` y `plano-06.png`.

```text
Modela a DEE, el personaje principal. Las capturas adjuntas son la versión
actual. Úsalas para entender ropa, colores y encuadre. NO copies su
anatomía ni su cara: eso es justo lo que hay que mejorar.

QUIÉN ES
Mujer de entre 45 y 50 años. Once años en una panadería y ahora recolecta
hongos. Robusta, de brazos fuertes, cara ancha, papada suave, nariz ancha,
risa fácil y cansancio viejo. Ojeras marcadas, patas de gallo, mejillas
rojizas por el frío, piel tostada. Pelo castaño oscuro y maltratado que
asoma bajo el gorro hasta la mandíbula. Es cálida y graciosa sin saberlo.
No es joven, ni glamurosa, ni frágil, ni una caricatura.

La cámara la ve a 70 cm de la cara. Tiene que caerte bien y verse cansada
a la vez.

MEDIDAS (metros)
Altura total sin gorro 1,64. Pelvis 0,90. Base del cuello 1,38.
Hombros a 1,34 de alto y a 0,17 del centro cada uno. Centro del cráneo 1,54.
Brazo 0,265. Antebrazo 0,236. Muslo 0,40. Pierna 0,39. Mano 0,18.
Los hombros caen desde el cuello, no son una repisa recta.

ARCHIVOS
1. dee_calle.glb: chompa de lana gruesa color granate con tres franjas crema
   en el pecho y dos en cada antebrazo (la del medio más ancha), que dan toda
   la vuelta al cuerpo; cuello alto doblado, puños y elástico. Jeans gastados
   azul gris con tierra en las rodillas. Botas de trabajo cafés con cordones.
2. dee_pijama.glb: pijama de dos piezas celeste gris, con patitos amarillos
   de unos 6 cm repartidos sin alinear. Camisa suelta por fuera del pantalón,
   cuello de solapa, cuatro botones, un bolsillo en el pecho y ribete más
   oscuro. Medias gruesas color óxido.
Los dos usan la misma cabeza, el mismo esqueleto y el mismo gorro de lana
mostaza con una franja granate, dobladillo grueso y pompón granate.

PRESUPUESTO
Entre 2.500 y 3.500 triángulos por archivo. De ellos, unos 900 en la cabeza
con gorro y pelo, y unos 350 en cada mano.
Texturas: cabeza 256 x 256, ropa 256 x 256, manos 128 x 128.

OBJETOS SEPARADOS dentro de cada .glb, con estos nombres:
cabeza, ojos, pelo, gorro, arriba, abajo, pies, mano_i, mano_d

CARA
Párpados y labios con aristas suficientes para moverse. Ojos como piezas
aparte, café oscuro, con un brillo pequeño pintado que no sea blanco.
Shape keys en el objeto cabeza, de 0 a 1, combinables entre sí:
- ojos_cerrados: párpados cerrados y relajados, como dormida de verdad
- susto: ojos muy abiertos, cejas arriba, boca apenas abierta
- sonrisa: sonrisa cansada con la boca cerrada; suben las mejillas
- alivio: la frente se afloja y la boca descansa

MANOS
Fuertes, de dedos gruesos y uñas cortas. El meñique derecho es importante en
la historia: en una escena queda estirado al sostener una taza. Tiene que
poder estirarse solo, sin arrastrar a los otros dedos. Pruébalo.
```

---

## Paquete B: Manos en primera persona y reloj

Adjunta: `capturas/plano-01.png`, `plano-02.png` y `plano-12.png`.

```text
Modela los BRAZOS EN PRIMERA PERSONA del jugador y su reloj. Es lo que está
siempre en pantalla: se ven a 30 cm de la cámara y pueden llenar media
imagen. Las capturas son la versión actual; hay que superarlas en forma,
sobre todo los dedos, que ahora parecen palmeados, y la muñeca, que es un
tubo.

QUIÉN ES
Una persona adulta que trabaja en el bosque. No se sabe si es hombre o mujer
y no debe notarse. Manos normales, secas, con tierra en las uñas y en los
pliegues, nudillos algo rojos, un par de rasguños viejos. Piel media.

MEDIDAS (metros)
Mano 0,19 de la muñeca a la punta del dedo medio. Palma 0,085 de ancho.
Muñeca 0,060 de ancho y 0,042 de grosor. Antebrazo 0,25.
El brazo llega hasta 10 cm más arriba del codo y termina cerrado.

ARCHIVOS
1. brazos_jugador.glb: brazo_i y brazo_d (piel) y manga_i y manga_d (camisa
   de franela gruesa a cuadros verde oliva y granate). La manga termina en un
   puño con botón, 9 cm antes de la muñeca, con grosor y hueco oscuro por
   dentro. Usa solo los huesos hombro, brazo, antebrazo, mano y los dedos.
   Origen del archivo en el punto medio entre los dos hombros.
2. reloj.glb: reloj digital barato de 1993, de plástico negro gastado, sin
   marca. Caja de 0,038 x 0,034 x 0,010 con esquinas achaflanadas, cuatro
   botones laterales y correa de resina que rodea la muñeca izquierda sin
   hundirse en ella. Origen en el centro de la muñeca.
   La pantalla es un plano aparte llamado "pantalla", de 0,033 x 0,020, con
   UV de 0 a 1 en todo el rectángulo, derecho y sin espejo. Ahí el juego
   dibuja la hora. Déjala color verde gris liso, sin números.

PRESUPUESTO
Unos 900 triángulos por brazo con su manga y 300 para el reloj.
Texturas: piel 256 x 256, manga 256 x 256, reloj 128 x 128.

PRUEBAS OBLIGATORIAS
Coloca una cámara a la altura de los ojos, con 66 grados de campo de visión
vertical, y comprueba estas cuatro poses. Después vuelve a la pose en A.
- Las dos manos abiertas apoyadas en la tierra, brazos estirados.
- La palma hacia arriba con un hongo de 12 cm encima.
- El puño cerrado sobre el mango de una navaja.
- El antebrazo izquierdo cruzado frente a la cara para leer la hora.
Los dedos deben verse separados, con nudillos y uñas, en las cuatro.
```

---

## Paquete C: Lyle y los seis recolectores

Adjunta: `capturas/plano-05.png` y `plano-03.png`.

```text
Modela siete personajes secundarios. Las capturas son la versión actual: el
problema son los cuerpos, que parecen muñecos inflados con cintura de avispa
y hombros cuadrados. Quiero siete siluetas distintas, reconocibles a
contraluz.

Seis van en pijama por un campamento, muy serios, con la almohada bajo el
brazo. Es una escena cómica y funciona porque ELLOS NO SABEN que son
graciosos: caras serias, cansadas y dignas. Nada de caricatura.

Empieza por uno, "enorme". Muéstrame las vistas y corrige hasta que esté bien.
Después reutiliza su esqueleto y su topología para los demás, cambiando de
verdad el cuerpo y la cara, no solo la escala.

LOS PIJAMAS
Camisa suelta por fuera del pantalón, cuello de solapa, botones, bolsillo y
ribete. Pantalón con bolsas en las rodillas. El estampado va pintado en la
textura y sigue la caída de la tela.

PERSONAJES (altura; pelvis; base del cuello; hombro alto y a cuánto del centro)
1. enorme: 1,93; 1,06; 1,63; 1,57 y 0,22. Hombre gigante de barriga enorme y
   barba café espesa. Pijama de rayas verticales crema y gris. Medias.
2. hamaca: 1,84; 1,01; 1,55; 1,50 y 0,18. Hombre alto, encorvado y flaco,
   calvo arriba con pelo a los lados, orejas grandes. Lunares sobre crema.
   Medias.
3. senora: 1,57; 0,86; 1,32; 1,28 y 0,165. Mujer de unos 60, baja y ancha, con
   ruleros rosa viejo. Pijama de cuadros. Medias gruesas.
4. muchacho: 1,76; 0,96; 1,48; 1,44 y 0,175. Joven de 19, desgarbado, pelo
   negro cortado con tazón. Pijama celeste con cohetes, corto de mangas y de
   piernas porque ya le queda chico. Descalzo.
5. barbudo: 1,74; 0,95; 1,47; 1,42 y 0,19. Hombre ancho y bajo, barba y pelo
   negros revueltos, piel morena. Pijama verde gris con ovejas. Botas sin atar.
6. flaco: 1,70; 0,93; 1,43; 1,39 y 0,165. Viejo flaco de bigote gris y orejas
   grandes. Calzón largo de una pieza, rojo óxido, con botones al frente.
   Botas.
7. lyle: 1,76; 0,96; 1,48; 1,44 y 0,18. Compra hongos en una mesa junto a la
   carretera. Unos 55 años, seco, desconfiado, bigote gris, ojeras hondas.
   Gorra verde de camionero sin logo, camisa de franela roja a rayas, jeans y
   botas. Se lo ve de cerca, a 1,2 m.

PRESUPUESTO
De 1.800 a 2.300 triángulos cada uno; Lyle hasta 2.800. Cabeza de 500 a 700.
Texturas por personaje: cabeza 256 x 256 y cuerpo 256 x 256.

OBJETOS SEPARADOS en cada .glb: cabeza, pelo, arriba, abajo, pies, mano_i,
mano_d (y gorra en Lyle).

Shape keys en cabeza: ojos_cerrados para lyle, susto para muchacho.

ADEMÁS
almohada.glb: 0,62 x 0,42 x 0,14, blanda y hundida en el centro, con las
cuatro puntas marcadas, costura en el borde y una funda crema sucia a rayas
finas. 150 triángulos, textura 128 x 128.

ARCHIVOS: enorme.glb, hamaca.glb, senora.glb, muchacho.glb, barbudo.glb,
flaco.glb, lyle.glb, almohada.glb
```

---

## Paquete D: Árboles y vegetación

Adjunta: `capturas/plano-02.png`, `plano-05.png` y `plano-08.png`.

```text
Modela la vegetación de un bosque de Oregón en octubre, para un juego con
estilo de PlayStation 2. Las capturas son la versión actual. El problema: los
árboles son todos iguales, con ramas en pisos regulares como de juguete, y
falta vida entre el suelo y las copas.

CÓMO SE HACE
- Troncos con volumen de 6 a 8 lados, base ensanchada con raíces, corteza
  pintada con relieve falso, musgo en el lado norte (+Y) y muñones de ramas
  secas en el tercio de abajo.
- Follaje con planos de textura recortada (alfa de sí o no, sin semitonos).
  Ramas caídas por su peso, de largo y ángulo irregulares, con huecos por
  donde se vea el cielo. Cada plano, doblado una vez para que no parezca papel.
- Las normales del follaje apuntan hacia afuera desde el tronco, para que la
  luz lo tome como un volumen.
- Nada de esqueleto ni animación. Origen en el centro de la base, Z arriba.
- Cada planta es una sola malla. Máximo dos materiales: "corteza" y "follaje".

TEXTURAS
Un atlas compartido vegetacion.png de 512 x 512 con alfa para todo el follaje
y una corteza por especie de 128 x 256 que se repita a lo alto sin costura.

ARCHIVOS (alto en metros; triángulos máximos)
- abeto_a, abeto_b, abeto_c: abeto de Douglas adulto. 26, 31 y 22; 900.
  Tronco de 0,9 a 1,3 de diámetro, primeras ramas verdes sobre los 7 metros.
- pino_a, pino_b: pino delgado de corteza rojiza, copa rala. 17 y 20; 600.
- abeto_joven_a, abeto_joven_b: 1,6 y 3,2; 250. Ramas desde el suelo.
- arce_a, arce_b: arce enredadera, varios troncos finos e inclinados, hojas
  naranjas y rojas a medio caer. 4 y 5; 500.
- seco_a, seco_b: árbol muerto en pie, partido, sin ramas verdes. 9 y 13; 250.
- tronco_caido_a: 6 m de largo, hueco, con musgo; 350.
- tocon_a, tocon_b: 0,5 y 0,8; 120.
- helecho_a, helecho_b: 0,7 y 0,9 de ancho; 80.
- arandano_a: arbusto bajo de hojas rojizas. 0,8; 120.
- pasto_a, pasto_b, pasto_seco: matas de 0,25 a 0,5; 16.
- piedra_a, piedra_b, piedra_c: 0,4 a 1,4, con musgo arriba; 80.
- rama_caida_a, rama_caida_b: 1 a 1,8 de largo; 60.
- hojas_suelo: mancha irregular de hojas y agujas, plana. 1 x 1; 8.

PRUEBA
Reparte 60 árboles y 200 plantas al azar en un plano de 40 x 40 m, con giros
y escalas distintas, niebla suave y sol bajo de tarde. Renderiza desde 1,6 m
de alto a 640 x 480. Si se nota que hay dos iguales juntos, o si las ramas
forman pisos, corrígelo.
```

---

## Paquete E: Casas, letreros y carretera

Adjunta: `capturas/plano-03.png` y `plano-05.png`.

```text
Modela un tramo de carretera secundaria de Oregón en 1993, junto a un bosque,
para un juego con estilo de PlayStation 2. De noche, con el asfalto mojado.
Tiene que sentirse habitado, gastado y un poco triste. No embrujado: nada de
ruinas de terror, sangre, cruces ni ventanas rotas a propósito.

CÓMO SE HACE
- Construye todo por script, con las medidas pedidas como parámetros.
- Huecos reales de puertas y ventanas. Techos con alero y canaleta. Nada
  flotando ni atravesado.
- Madera despintada, chapa con óxido, zócalos sucios de barro y musgo en los
  techos, todo pintado en la textura.
- Cada ventana que pueda encenderse es un plano aparte llamado luz_1, luz_2...
- Cada cartel tiene su cara escrita como un plano aparte llamado "texto", con
  UV de 0 a 1, derecho y sin espejo. Déjala lisa y sin letras: los textos los
  pongo yo en español.
- Metros, Z arriba, la fachada mira hacia -Y, origen en el centro de la
  fachada a ras de suelo.

ARCHIVOS (medidas en metros; triángulos máximos)
- tienda.glb: almacén de carretera de una planta, 9 x 6, alto 4,2, con porche,
  dos vitrinas, puerta con campanilla, banca y máquina de hielo. 1.800.
- surtidor.glb: un surtidor de gasolina viejo sobre isla de cemento. 300.
- cabana.glb: cabaña de madera de 6 x 8, paredes de 2,6 y cumbrera a 4,2,
  chimenea, porche con una lámpara. 1.500.
- cobertizo.glb: 3 x 2,5, techo de chapa. 400.
- casa_rodante.glb: remolque de los setenta, 5,5 de largo. 700.
- letrero_alto.glb: cartel luminoso sobre poste, 5,5 de alto, panel de
  2,2 x 1,2, dos tubos apagados. 200.
- letrero_carretera.glb: chapa verde de 1,6 x 0,7 sobre dos postes. 60.
- letrero_madera.glb: tablas pintadas a mano, 1,2 x 0,8, clavadas a una
  estaca. 80.
- letrero_flecha.glb: tabla cortada en flecha, 0,9 x 0,25. 40.
- poste_luz.glb: poste de madera de 8 con lámpara de vapor y aisladores. 250.
- guardarrail.glb: módulo de 4 que se repite. 80.
- buzon.glb, bidon.glb, hielera.glb, silla_plegable.glb, cajones.glb,
  neumaticos.glb: de 60 a 200 cada uno.

Texturas: 256 x 256 por edificio; 128 x 128 para lo demás.

PRUEBA
Arma la escena completa junto a una carretera de 6 m de ancho y renderiza a
1,6 m de alto, a 640 x 480, de noche, con una sola lámpara encendida en el
porche. Se tiene que entender qué es cada cosa por su silueta.
```

---

## Revisión final (pegar cuando diga que terminó)

```text
Antes de entregar, revisa tu propio trabajo como si fuera de otra persona.

1. Abre una escena vacía, importa cada .glb exportado y trabaja sobre eso, no
   sobre tu escena original.
2. Dame una tabla por archivo: triángulos, medidas pedidas y obtenidas,
   nombres de objetos, nombres de huesos, shape keys, tamaño de cada textura
   y su color más claro.
3. Si hay personajes: confirma que los nombres de huesos coinciden exactamente con la lista, que
   hay un solo armature y que mira hacia -Y con los pies en Z = 0.
4. Si hay personajes: dobla codos, rodillas, cadera, cuello y dedos. Renderiza cada prueba y
   mírala. Corrige lo que colapse o atraviese la ropa.
5. Renderiza a 640 x 480 sin suavizar, de cuerpo entero y de cerca. Escribe
   tres defectos reales que veas y corrígelos.
6. Di con franqueza qué quedó flojo y qué no pudiste comprobar.
```
