# Prompts para Claude Code en la nube

Repositorio `project-terror`, entorno **Nube**, sin configuración especial. Se pega uno por sesión.

## 1. Primera sesión

```text
Construye la demo jugable de «Todavía son las cuatro», un juego de terror en primera persona con Godot 4.8 y modelos hechos en Blender por script. Ya está todo escrito en este repo: historia, guion, storyboard, diseño técnico, arte y plan.

Antes de escribir código, lee CLAUDE.md, docs/ESTADO.md y los documentos de docs/ del 01 al 05, completos.

Usa Blender para todos los modelos. Esta máquina no lo trae instalado: empieza con `bash herramientas/instalar-nube.sh`, que instala Blender como módulo de Python (bpy) y Godot. Ese script nunca se ha probado, así que si falla, arréglalo y súbelo. Si un dominio está bloqueado, busca otra fuente permitida, y si no existe, dime exactamente qué dominio tengo que habilitar.

Trabaja los hitos de docs/05-plan.md en orden y no te detengas entre uno y otro a pedirme permiso. El hito 1 va primero porque es el riesgo más grande: que un contorno de hongos se lea como una persona acostada, con la rodilla doblada, la mano bajo la mejilla y el meñique separado.

Tres cosas que me importan:
1. Mira tus propias capturas. Genera cada plano, ábrelo, compáralo con el storyboard y corrígelo hasta que se entienda. No des por bueno algo solo porque compila.
2. Haz commit y sube la rama al terminar cada parte útil, y mantén docs/ESTADO.md al día, para que otra sesión pueda seguir si esta se corta.
3. Sé franco en ESTADO.md: qué comprobaste, cómo, y qué quedó flojo.

Terminas cuando el autopiloto completa las ocho escenas sin errores, los doce planos están en capturas/ y revisados, y el flujo de GitHub Actions deja descargable la versión para Windows. Entonces abre un pull request con las capturas principales y los pasos para jugarla en mi PC. Si no alcanzas todo, deja funcionando lo que haya, en el orden de recorte del plan, y dime qué falta.

Respóndeme en español.
```

## 2. Para seguir en otra sesión

```text
Sigue con la demo de «Todavía son las cuatro». Lee CLAUDE.md y docs/ESTADO.md, busca la rama con el trabajo más reciente y continúa en el hito que quedó pendiente, con las mismas reglas. Respóndeme en español.
```

## 3. Después de jugarla

```text
Jugué la demo. Estas son mis notas:
- (lo que no se entendió)
- (lo que aburrió)
- (lo que dio risa o miedo)
- (errores)

Lee CLAUDE.md, docs/ESTADO.md y docs/02-guion-demo.md. Corrige primero los errores y lo que impida entender la regla de los hongos; después, el ritmo. Vuelve a capturar los planos que cambien y míralos. Respóndeme en español.
```

## Si quieres que las sesiones arranquen más rápido (opcional)

En el selector **Nube**, edita el entorno y pega el contenido de `herramientas/instalar-nube.sh` en **Setup script**. Conviene hacerlo solo después de que la primera sesión confirme que el script funciona.
