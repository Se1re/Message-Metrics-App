import re, csv, sys, argparse
from pathlib import Path
from collections import Counter
from datetime import datetime
from google import genai

GEMINI_API_KEY = "AIzaSyCsHpKp2QUqVDdHRSk-7f1k3AHPulNbmrc"

try:
    sys.stdout.reconfigure(encoding="utf-8", errors="ignore")
except:
    pass

patron_inicio = re.compile(
    r'^\[?\s*'
    r'(\d{1,2}[/-]\d{1,2}[/-]\d{2,4})'
    r'[\s,.\u202f\u00a0]*'
    r'(\d{1,2}:\d{2}(?::\d{2})?'
    r'(?:\s*[AaPp]\.?\s*[\u202f\u00a0]*[Mm]\.?)?)'
    r'\s*\]?\s*[-–—]\s*'
)

patron_prefijo_ampm = re.compile(r'^(?:a|p)\.?[\s\u202f]*m\.?\s*[-–—]\s*', re.IGNORECASE)
patron_emoji = re.compile(
    "[" +
    "\U0001F300-\U0001F5FF" +
    "\U0001F600-\U0001F64F" +
    "\U0001F680-\U0001F6FF" +
    "\U0001F700-\U0001F77F" +
    "\U0001F780-\U0001F7FF" +
    "\U0001F800-\U0001F8FF" +
    "\U0001F900-\U0001F9FF" +
    "\U0001FA00-\U0001FA6F" +
    "\U0001FA70-\U0001FAFF" +
    "\u2700-\u27BF" +
    "\u2600-\u26FF" +
    "\u2B00-\u2BFF" +
    "\u2300-\u23FF" +
    "]+"
)

patron_url = re.compile(r'https?://\S+')
patron_img_ext = re.compile(r'\.(?:jpg|jpeg|png|gif|webp|heic|heif|bmp)\b', re.IGNORECASE)
patron_vid_ext = re.compile(r'\.(?:mp4|mov|avi|mkv|3gp|m4v)\b', re.IGNORECASE)
patron_aud_ext = re.compile(r'\.(?:mp3|wav|ogg|opus|m4a|amr|aac)\b', re.IGNORECASE)
patron_doc_ext = re.compile(r'\.(?:pdf|docx?|xlsx?|pptx?|zip|rar|7z|vcf)\b', re.IGNORECASE)
patron_img_omitida = re.compile(r'(?:<imagen omitida>|<foto omitida>|\(imagen adjunta\)|\(foto adjunta\))', re.IGNORECASE)
patron_vid_omitido = re.compile(r'(?:<video omitido>|\(video adjunto\))', re.IGNORECASE)
patron_aud_omitido = re.compile(r'(?:<audio omitido>|nota de voz|mensaje de voz|\(audio adjunto\))', re.IGNORECASE)

def es_inicio(s):
    return bool(patron_inicio.match(s.strip()))

def leer_fecha_hora(s):
    m = patron_inicio.match(s.strip())
    if not m:
        return None
    d = m.group(1)
    h = m.group(2)
    d = d.replace("\u202f"," ").replace("\u00a0"," ").strip()
    h = h.replace("\u202f"," ").replace("\u00a0"," ").strip()
    h = re.sub(r'\b([Aa])\.\s*[Mm]\.', 'AM', h)
    h = re.sub(r'\b([Pp])\.\s*[Mm]\.', 'PM', h)
    candidato = f"{d} {h}".strip()
    formatos = (
        "%d/%m/%Y %I:%M %p","%d/%m/%Y %H:%M","%d/%m/%y %I:%M %p","%d/%m/%y %H:%M",
        "%d-%m-%Y %I:%M %p","%d-%m-%Y %H:%M","%d-%m-%y %I:%M %p","%d-%m-%y %H:%M",
        "%m/%d/%Y %I:%M %p","%m/%d/%Y %H:%M","%m/%d/%y %I:%M %p","%m/%d/%y %H:%M",
        "%m-%d-%Y %I:%M %p","%m-%d-%Y %H:%M","%m-%d-%y %I:%M %p","%m-%d-%y %H:%M"
    )
    for f in formatos:
        try:
            return datetime.strptime(candidato, f)
        except:
            pass
    return None

def unir_lineas(p):
    bloques = []
    actual = []
    with Path(p).open("r", encoding="utf-8", errors="ignore") as f:
        for cruda in f:
            s = cruda.rstrip("\n")
            if es_inicio(s):
                if actual:
                    bloques.append("\n".join(actual))
                actual = [s]
            else:
                if actual:
                    actual.append(s)
        if actual:
            bloques.append("\n".join(actual))
    return bloques

def separar_mensaje(b):
    primera = b.split("\n",1)[0]
    ts = leer_fecha_hora(primera)
    cuerpo = patron_inicio.sub("", b, count=1) if es_inicio(primera) else b
    partes = cuerpo.split(": ",1)
    if len(partes)==2:
        remitente = partes[0].strip()
        texto = partes[1]
    else:
        remitente = None
        texto = cuerpo
    remitente = patron_prefijo_ampm.sub("", remitente) if remitente else None
    return remitente, texto, ts

def contar_emojis(txt, conteo):
    for frag in patron_emoji.findall(txt):
        for ch in frag:
            conteo[ch] += 1

def resumen_chat(ruta, top_emojis=20):
    bloques = unir_lineas(ruta)
    remitentes = Counter()
    por_dia = Counter()
    por_hora = Counter({h:0 for h in range(24)})
    por_dia_semana = Counter({i:0 for i in range(7)})
    emojis = Counter()
    adjuntos = 0
    omitidos = 0
    borrados = 0
    editados = 0
    enlaces = 0
    fotos = 0
    videos = 0
    audios = 0
    tiempos = []
    textos = []
    for b in bloques:
        remitente, texto, ts = separar_mensaje(b)
        if ts:
            por_dia[ts.date()] += 1
            por_hora[ts.hour] += 1
            por_dia_semana[ts.weekday()] += 1
            tiempos.append(ts)
        if remitente:
            remitentes[remitente] += 1
            textos.append(texto)
        if patron_img_ext.search(texto) or patron_img_omitida.search(texto):
            fotos += 1
        if patron_vid_ext.search(texto) or patron_vid_omitido.search(texto):
            videos += 1
        if patron_aud_ext.search(texto) or patron_aud_omitido.search(texto):
            audios += 1
        if patron_img_ext.search(texto) or patron_vid_ext.search(texto) or patron_aud_ext.search(texto) or patron_doc_ext.search(texto):
            adjuntos += 1
        if "<Multimedia omitido>" in texto:
            omitidos += 1
        if "Se eliminó este mensaje" in texto:
            borrados += 1
        if "<Se editó este mensaje.>" in texto:
            editados += 1
        enlaces += len(patron_url.findall(texto))
        contar_emojis(texto, emojis)
    total = sum(por_dia.values())
    if tiempos:
        fi = min(tiempos).date()
        ff = max(tiempos).date()
        dias = (ff - fi).days + 1
        prom = total/dias if dias>0 else total
    else:
        fi = None
        ff = None
        dias = 0
        prom = 0.0
    return {
        "participantes": len(remitentes),
        "fecha_inicio": fi,
        "fecha_fin": ff,
        "dias": dias,
        "mensajes": total,
        "promedio": prom,
        "adjuntos": adjuntos,
        "omitidos": omitidos,
        "borrados": borrados,
        "editados": editados,
        "enlaces": enlaces,
        "fotos": fotos,
        "videos": videos,
        "audios": audios,
        "top_emojis": emojis.most_common(top_emojis),
        "por_remitente": remitentes,
        "por_dia": por_dia,
        "por_hora": por_hora,
        "por_dia_semana": por_dia_semana,
        "textos": textos
    }

def imprimir_resumen(r):
    print("=== RESUMEN ===")
    print(f"Participantes: {r['participantes']}")
    print(f"Fechas: {r['fecha_inicio']} -> {r['fecha_fin']}  (días: {r['dias']})")
    print(f"Mensajes: {r['mensajes']}")
    print(f"Promedio por día: {r['promedio']:.2f}")
    print(f"Adjuntos: {r['adjuntos']}  (omitidos: {r['omitidos']})")
    print(f"Fotos: {r['fotos']}, Videos: {r['videos']}, Audios: {r['audios']}")
    print(f"Eliminados: {r['borrados']}  Editados: {r['editados']}")
    print(f"Links: {r['enlaces']}")
    print("\nTop emojis:")
    for e,n in r["top_emojis"]:
        print(f" {e} -> {n}")
    print("\nMensajes por participante:")
    for s,n in r["por_remitente"].most_common():
        print(f" {s}: {n}")
    print("\nTop horas (5):")
    for h,n in sorted(r["por_hora"].items(), key=lambda x: x[1], reverse=True)[:5]:
        print(f" {h:02d}:00 -> {n}")
    print("\nMensajes por día de semana (0=Lunes, 6=Domingo):")
    for d,n in sorted(r["por_dia_semana"].items()):
        print(f" {d} -> {n}")

def escribir_csv(r, carpeta):
    carpeta.mkdir(parents=True, exist_ok=True)
    with (carpeta/"resumen_general.csv").open("w",encoding="utf-8",newline="") as f:
        w = csv.writer(f)
        w.writerow(["Participantes","Desde","Hasta","Días","Mensajes","Promedio","Adjuntos","Omitidos","Fotos","Videos","Audios","Eliminados","Editados","Links"])
        w.writerow([r["participantes"],r["fecha_inicio"],r["fecha_fin"],r["dias"],r["mensajes"],f"{r['promedio']:.2f}",r["adjuntos"],r["omitidos"],r["fotos"],r["videos"],r["audios"],r["borrados"],r["editados"],r["enlaces"]])
    with (carpeta/"mensajes_por_participante.csv").open("w",encoding="utf-8",newline="") as f:
        w = csv.writer(f)
        w.writerow(["Participante","Mensajes"])
        for s,n in r["por_remitente"].most_common():
            w.writerow([s,n])
    with (carpeta/"top_emojis.csv").open("w",encoding="utf-8",newline="") as f:
        w = csv.writer(f)
        w.writerow(["Emoji","Frecuencia"])
        for e,n in r["top_emojis"]:
            w.writerow([e,n])
    with (carpeta/"mensajes_por_dia.csv").open("w",encoding="utf-8",newline="") as f:
        w = csv.writer(f)
        w.writerow(["Fecha","Mensajes"])
        for d,n in sorted(r["por_dia"].items()):
            w.writerow([d.isoformat(),n])
    with (carpeta/"mensajes_por_hora.csv").open("w",encoding="utf-8",newline="") as f:
        w = csv.writer(f)
        w.writerow(["Hora","Mensajes"])
        for h in range(24):
            w.writerow([h, r["por_hora"][h]])
    with (carpeta/"mensajes_por_dia_semana.csv").open("w",encoding="utf-8",newline="") as f:
        w = csv.writer(f)
        w.writerow(["DiaSemana_0_Lunes","Mensajes"])
        for d in range(7):
            w.writerow([d, r["por_dia_semana"][d]])

def limpiar_texto(t):
    t = patron_url.sub(" ", t)
    t = t.replace("<Multimedia omitido>", " ")
    t = t.replace("Se eliminó este mensaje", " ")
    t = t.replace("<Se editó este mensaje.>", " ")
    t = re.sub(r'[^a-zA-Záéíóúñü0-9\s]', ' ', t)
    t = re.sub(r'\s+', ' ', t).strip()
    return t

def analizar_temas(textos, n, max_m=200):
    if n <= 0 or not textos:
        return []
    muestra = textos[:max_m]
    texto = "\n".join(limpiar_texto(x) for x in muestra)
    prompt = f"Identifica {n} temas principales del siguiente chat. Devuélvelos como lista de frases cortas en español, un tema por línea, sin enumerar ni explicar:\n\n{texto}"
    try:
        client = genai.Client(api_key=GEMINI_API_KEY)
        resp = client.models.generate_content(model="gemini-2.5-flash", contents=prompt)
        salida = resp.text or ""
    except:
        return []
    lineas = [l.strip(" -•\t") for l in salida.split("\n") if l.strip()]
    temas = []
    for l in lineas:
        l = re.sub(r'^\d+[\).\s-]+', "", l)
        temas.append(l)
        if len(temas) >= n:
            break
    return temas

def imprimir_temas(lista):
    if not lista:
        print("\nNo se pudieron obtener temas del chat.")
        return
    print("\n=== TEMAS DEL CHAT ===")
    for x in lista:
        print(f"- {x}")

def escribir_temas(lista, carpeta):
    carpeta.mkdir(parents=True, exist_ok=True)
    with (carpeta/"temas.txt").open("w",encoding="utf-8") as f:
        for t in lista:
            f.write(f"- {t}\n")
    with (carpeta/"temas.csv").open("w",encoding="utf-8",newline="") as f:
        w = csv.writer(f)
        w.writerow(["Indice","Tema"])
        for i,t in enumerate(lista, start=1):
            w.writerow([i,t])

def main(argv=None):
    p = argparse.ArgumentParser()
    p.add_argument("archivo")
    p.add_argument("--temas-ia", type=int, default=10)
    p.add_argument("--max-mensajes-ia", type=int, default=200)
    p.add_argument("--csv", type=str, default="salida")
    args = p.parse_args(argv)
    ruta = Path(args.archivo)
    if not ruta.exists():
        print("Archivo no encontrado.")
        return 1
    r = resumen_chat(ruta)
    imprimir_resumen(r)
    carpeta = Path(args.csv)
    escribir_csv(r, carpeta)
    temas = analizar_temas(r["textos"], args.temas_ia, args.max_mensajes_ia)
    imprimir_temas(temas)
    if temas:
        escribir_temas(temas, carpeta)

if __name__ == "__main__":
    main()