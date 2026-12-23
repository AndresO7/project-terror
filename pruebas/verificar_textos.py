"""Compara los textos del guion con datos/dialogos.json, letra por letra.
Uso: python3 pruebas/verificar_textos.py     (sale con 1 si falta o cambia algo)"""
import json, os, re, sys

raiz = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
guion = open(os.path.join(raiz, "docs", "02-guion-demo.md"), encoding="utf-8").read()
datos = json.load(open(os.path.join(raiz, "datos", "dialogos.json"), encoding="utf-8"))
guion = guion.split("## Storyboard")[0]
segunda = open(os.path.join(raiz, "docs", "07-guion-segunda-parte.md"), encoding="utf-8").read()
guion += segunda.split("## Storyboard")[0].split("## Escena 9", 1)[-1]      # de la escena 9 en adelante


def cadenas(x):
    if isinstance(x, str):
        yield x
    elif isinstance(x, dict):
        for k, v in x.items():
            if k not in ("ui", "controles", "imagenes", "noches", "sustos", "calidades"):      # menús
                yield from cadenas(v)
    elif isinstance(x, list):
        for v in x:
            yield from cadenas(v)


juego = [c for c in cadenas(datos) if c]
menus = list(cadenas(list(datos["ui"].values())))      # los avisos de acción viven aquí
plantillas = [re.compile(re.escape(c).replace("%s", ".+") + "$") for c in juego if "%s" in c]
faltan, sobran = [], []
# 1. lo que dicen los personajes y las opciones del jugador
dichos = []
for l in guion.splitlines():
    m = re.match(r">\s*\**([A-ZÁÉÍÓÚÑ]+)[^:]*:\**\s*(.*)", l)
    if m:
        dichos += re.findall(r"«([^»]+)»", m.group(2))
    dichos += re.findall(r"\[([^\]]{3,})\](?!\()", l)
for d in dichos:
    if d not in juego and d not in menus and not any(p.match(d) for p in plantillas):
        faltan.append(d)
# 2. lo que el juego muestra y no está en el guion
plano = re.sub(r"\s+", " ", guion.replace("**", "").replace("> ", ""))
for j in juego:
    if len(j) > 6 and " " in j and "%s" not in j and j not in plano:
        sobran.append(j)
print(f"{len(dichos)} textos en el guion, {len(juego)} en el juego")
for f in faltan:
    print("FALTA en el juego:", f)
for s in sobran:
    print("No está en el guion:", s)
feos = [j for j in juego if '"' in j or re.search(r"(^|\s)[?!]", j) or ("?" in j and "¿" not in j) or ("!" in j and "¡" not in j)]
for f in feos:
    print("Sin signo de apertura:", f)
sys.exit(1 if faltan or feos else 0)
