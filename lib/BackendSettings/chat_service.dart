import 'package:intl/intl.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:ms_metricsapp/api_key.dart';

final String _apiKey = globalApiKey;

class ChatStats {
  final int totalMensajes;
  final int participantesCount;
  final int dias;
  final double promedioDiario;
  final Map<String, int> topEmojis;
  final Map<String, int> mensajesPorParticipante;
  final Map<int, int> mensajesPorHora;     
  final Map<int, int> mensajesPorDiaSemana; 
  final int fotos;
  final int videos;
  final int audios;
  final int enlaces;
  
  final List<String> textosLimpios; 
  final List<DateTime> todosLosTiempos; 

  ChatStats({
    required this.totalMensajes,
    required this.participantesCount,
    required this.dias,
    required this.promedioDiario,
    required this.topEmojis,
    required this.mensajesPorParticipante,
    required this.mensajesPorHora,
    required this.mensajesPorDiaSemana,
    required this.fotos,
    required this.videos,
    required this.audios,
    required this.enlaces,
    required this.textosLimpios,
    required this.todosLosTiempos,
  });
}

class ChatService {
  // Expresiones Regulares
  static final RegExp _patronInicio = RegExp(r'^\[?(\d{1,2}[./-]\d{1,2}[./-]\d{2,4})[\s,]*(\d{1,2}:\d{2}(?::\d{2})?(?:\s*[AaPp]\.?\s*[Mm]\.?)?)\]?[\s\u202f\u00a0]*[-–—]?[\s\u202f\u00a0]*');
  static final RegExp _patronUrl = RegExp(r'https?://\S+');
  static final RegExp _patronImg = RegExp(r'\.(jpg|jpeg|png|gif|webp|heic)', caseSensitive: false);
  static final RegExp _patronVid = RegExp(r'\.(mp4|mov|avi|mkv)', caseSensitive: false);
  static final RegExp _patronAud = RegExp(r'\.(mp3|wav|ogg|opus|m4a|aac)', caseSensitive: false);
  static final RegExp _patronEmoji = RegExp(r'[\u{1F300}-\u{1F5FF}\u{1F600}-\u{1F64F}\u{1F680}-\u{1F6FF}\u{1F700}-\u{1F77F}\u{1F780}-\u{1F7FF}\u{1F800}-\u{1F8FF}\u{1F900}-\u{1F9FF}\u{1FA00}-\u{1FA6F}\u{2600}-\u26FF\u2700-\u27BF]', unicode: true);

  ChatStats analizarChat(String contenidoArchivo) {
    return _logicaMatematica(contenidoArchivo); 
  }
  
  ChatStats _logicaMatematica(String contenidoArchivo) {
      Map<String, int> remitentes = {};
      Map<String, int> emojis = {};
      Map<int, int> porHora = {};
      Map<int, int> porDiaSemana = {};
      Set<String> diasUnicos = {}; 
      List<String> textosParaIA = [];
      List<DateTime> listaTiempos = [];

      int conteoFotos = 0;
      int conteoVideos = 0;
      int conteoAudios = 0;
      int conteoEnlaces = 0;

      List<String> lineas = contenidoArchivo.split('\n');
      String? bufferMensaje;
      
      void procesarBloque(String bloque) {
        final match = _patronInicio.firstMatch(bloque);
        if (match == null) return;

        String fechaRaw = match.group(1)!;
        String horaRaw = match.group(2)!;
        DateTime? fecha = _intentarParsearFecha(fechaRaw, horaRaw);

        if (fecha != null) {
          listaTiempos.add(fecha); 
          diasUnicos.add("${fecha.year}-${fecha.month}-${fecha.day}");
          porHora[fecha.hour] = (porHora[fecha.hour] ?? 0) + 1;
          porDiaSemana[fecha.weekday - 1] = (porDiaSemana[fecha.weekday - 1] ?? 0) + 1; 
        }

        String resto = bloque.substring(match.end).trim();
        String? remitente;
        String mensajeTexto = resto;

        if (resto.contains(': ')) {
          final partes = resto.split(': ');
          String posibleRemitente = partes[0];
          bool esMuyLargo = posibleRemitente.length > 25;
          const palabrasSistema = ['cambió', 'change', 'creó', 'create', 'añadió', 'added', 'eliminó', 'remove', 'salió', 'left', 'seguridad', 'security', 'cifrado', 'encryption', 'admin'];
          bool contienePalabraSistema = palabrasSistema.any((w) => posibleRemitente.toLowerCase().contains(w));

          if (!esMuyLargo && !contienePalabraSistema) {
            remitente = posibleRemitente.replaceAll(RegExp(r'[\u200E\u200F]'), ''); 
            mensajeTexto = partes.sublist(1).join(': ');
            remitentes[remitente] = (remitentes[remitente] ?? 0) + 1;
          } 
        }
        textosParaIA.add(mensajeTexto); 
        if (_patronImg.hasMatch(mensajeTexto) || mensajeTexto.contains("imagen omitida")) conteoFotos++;
        if (_patronVid.hasMatch(mensajeTexto) || mensajeTexto.contains("video omitido")) conteoVideos++;
        if (_patronAud.hasMatch(mensajeTexto) || mensajeTexto.contains("audio omitido")) conteoAudios++;
        conteoEnlaces += _patronUrl.allMatches(mensajeTexto).length;
        _patronEmoji.allMatches(mensajeTexto).forEach((m) => emojis[m.group(0)!] = (emojis[m.group(0)!] ?? 0) + 1);
      }

      for (String linea in lineas) {
        linea = linea.trim();
        if (linea.isEmpty) continue;
        if (_patronInicio.hasMatch(linea)) {
          if (bufferMensaje != null) procesarBloque(bufferMensaje!);
          bufferMensaje = linea;
        } else {
          if (bufferMensaje != null) bufferMensaje = "$bufferMensaje\n$linea";
        }
      }
      if (bufferMensaje != null) procesarBloque(bufferMensaje!);

      int total = remitentes.values.fold(0, (sum, val) => sum + val);
      double promedio = diasUnicos.isEmpty ? 0 : total / diasUnicos.length;

      return ChatStats(
        totalMensajes: total,
        participantesCount: remitentes.length,
        dias: diasUnicos.length,
        promedioDiario: promedio,
        topEmojis: emojis,
        mensajesPorParticipante: remitentes,
        mensajesPorHora: porHora,
        mensajesPorDiaSemana: porDiaSemana,
        fotos: conteoFotos,
        videos: conteoVideos,
        audios: conteoAudios,
        enlaces: conteoEnlaces,
        textosLimpios: textosParaIA,
        todosLosTiempos: listaTiempos, 
      );
  }

  Future<List<String>> obtenerTemasConIA(List<String> textos) async {
    if (textos.isEmpty) return ["No hay suficientes datos"];
    
    List<String> muestra = textos
        .where((t) => t.length > 5) 
        .take(1000)
        .toList();

    String textoUnido = muestra.join("\n").replaceAll(_patronUrl, "[Link]");
    
    final model = GenerativeModel(model: 'gemini-3-pro-preview', apiKey: _apiKey);

    final prompt = """
    Actúa como un analista de datos experto. Analiza la siguiente conversación de WhatsApp y extrae 
    EXACTAMENTE 10 temas principales o recurrentes de los que hablan las personas.
    
    Reglas OBLIGATORIAS:
    1. Devuelve SOLO la lista de temas.
    2. Un tema por línea.
    3. No uses numeración (1., 2.), ni viñetas (*, -), ni texto introductorio.
    4. Los temas deben ser cortos (máximo 6 palabras).
    
    Conversación:
    $textoUnido
    """;

    try {
      final response = await model.generateContent([Content.text(prompt)]);
      
      if (response.text == null) return ["La IA no devolvió texto."];

      // 4. Limpieza agresiva de la respuesta
      List<String> temas = response.text!
          .split('\n')
          // Quitamos números, guiones, asteriscos del inicio de cada línea
          .map((l) => l.replaceAll(RegExp(r'^[-*•\d\). ]+'), '').trim())
          .where((l) => l.isNotEmpty)
          .take(10) 
          .toList();
          
      if (temas.isEmpty) return ["No se pudieron identificar temas."];
      
      return temas;
      
    } catch (e) {
      print("ERROR GEMINI: $e"); //Para ver error en consola
      return ["Error de conexión: Verifica tu API Key"];
    }
  }

  DateTime? _intentarParsearFecha(String fecha, String hora) {
    fecha = fecha.replaceAll(RegExp(r'[\u202f\u00a0]'), ' ').trim();
    hora = hora.replaceAll(RegExp(r'[\u202f\u00a0]'), ' ').trim();
    hora = hora.replaceAllMapped(RegExp(r'([ap])\.?\s*m\.?', caseSensitive: false), (match) => match.group(1)!.toUpperCase() + "M");
    String candidato = "$fecha $hora";
    List<String> formatos = [
      "d/M/yyyy h:mm a", "d/M/yyyy HH:mm", "d/M/yy h:mm a", "d/M/yy HH:mm",
      "M/d/yyyy h:mm a", "M/d/yyyy HH:mm", "dd/MM/yyyy HH:mm", "dd/MM/yy HH:mm", "yyyy-MM-dd HH:mm",
    ];
    for (var fmt in formatos) {
      try { return DateFormat(fmt).parse(candidato); } catch (e) { continue; }
    }
    return null;
  }
}