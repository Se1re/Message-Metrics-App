import 'package:intl/intl.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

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
  });
}

class ChatService {

  static final RegExp _patronInicio = RegExp(
    r'^\[?(\d{1,2}[./-]\d{1,2}[./-]\d{2,4})[\s,]*(\d{1,2}:\d{2}(?::\d{2})?(?:\s*[AaPp]\.?\s*[Mm]\.?)?)\]?[\s\u202f\u00a0]*[-–—]?[\s\u202f\u00a0]*'
  );


  static final RegExp _patronUrl = RegExp(r'https?://\S+');

  static final RegExp _patronImg = RegExp(r'\.(jpg|jpeg|png|gif|webp|heic)', caseSensitive: false);
  static final RegExp _patronVid = RegExp(r'\.(mp4|mov|avi|mkv)', caseSensitive: false);
  static final RegExp _patronAud = RegExp(r'\.(mp3|wav|ogg|opus|m4a|aac)', caseSensitive: false);
  static final RegExp _patronOmitido = RegExp(r'(<Multimedia omitido>|imagen omitida|video omitido|audio omitido)', caseSensitive: false);

  static final RegExp _patronEmoji = RegExp(
    r'[\u{1F300}-\u{1F5FF}\u{1F600}-\u{1F64F}\u{1F680}-\u{1F6FF}\u{1F700}-\u{1F77F}\u{1F780}-\u{1F7FF}\u{1F800}-\u{1F8FF}\u{1F900}-\u{1F9FF}\u{1FA00}-\u{1FA6F}\u{2600}-\u26FF\u2700-\u27BF]',
    unicode: true,
  );

  ChatStats analizarChat(String contenidoArchivo) {
    Map<String, int> remitentes = {};
    Map<String, int> emojis = {};
    Map<int, int> porHora = {};
    Map<int, int> porDiaSemana = {};
    Set<String> diasUnicos = {}; 
    List<String> textosParaIA = [];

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
        
        const palabrasSistema = [
          'cambió', 'change', 
          'creó', 'create', 
          'añadió', 'added', 
          'eliminó', 'remove', 
          'salió', 'left', 
          'seguridad', 'security', 
          'cifrado', 'encryption',
          'admin', 'administrador'
        ];
        
        bool contienePalabraSistema = palabrasSistema.any(
          (w) => posibleRemitente.toLowerCase().contains(w)
        );

        if (!esMuyLargo && !contienePalabraSistema) {
          remitente = posibleRemitente;
          
          remitente = remitente.replaceAll(RegExp(r'[\u200E\u200F]'), ''); 
          
          mensajeTexto = partes.sublist(1).join(': ');
          
          remitentes[remitente] = (remitentes[remitente] ?? 0) + 1;
        } else {
        }
      }

      textosParaIA.add(mensajeTexto); 
      
      if (_patronImg.hasMatch(mensajeTexto) || mensajeTexto.contains("imagen omitida")) conteoFotos++;
      if (_patronVid.hasMatch(mensajeTexto) || mensajeTexto.contains("video omitido")) conteoVideos++;
      if (_patronAud.hasMatch(mensajeTexto) || mensajeTexto.contains("audio omitido")) conteoAudios++;
      
      conteoEnlaces += _patronUrl.allMatches(mensajeTexto).length;

      _patronEmoji.allMatches(mensajeTexto).forEach((m) {
        String emoji = m.group(0)!;
        emojis[emoji] = (emojis[emoji] ?? 0) + 1;
      });
    }

    for (String linea in lineas) {
      linea = linea.trim();
      if (linea.isEmpty) continue;

      if (_patronInicio.hasMatch(linea)) {
        if (bufferMensaje != null) procesarBloque(bufferMensaje);
        bufferMensaje = linea;
      } else {
        if (bufferMensaje != null) bufferMensaje = "$bufferMensaje\n$linea";
      }
    }

    if (bufferMensaje != null) procesarBloque(bufferMensaje);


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
    );
  }



  DateTime? _intentarParsearFecha(String fecha, String hora) {

    fecha = fecha.replaceAll(RegExp(r'[\u202f\u00a0]'), ' ').trim();
    hora = hora.replaceAll(RegExp(r'[\u202f\u00a0]'), ' ').trim();
    
    hora = hora.replaceAllMapped(RegExp(r'([ap])\.?\s*m\.?', caseSensitive: false), (match) {
      return "${match.group(1)!.toUpperCase()}M"; 
    });

    String candidato = "$fecha $hora";

    List<String> formatos = [
      "d/M/yyyy h:mm a", "d/M/yyyy HH:mm",
      "d/M/yy h:mm a",   "d/M/yy HH:mm",
      "M/d/yyyy h:mm a", "M/d/yyyy HH:mm",
    ];

    for (var fmt in formatos) {
      try {
        return DateFormat(fmt).parse(candidato);
      } catch (e) {
        continue;
      }
    }
    return null;
  }

  
  Future<List<String>> obtenerTemasConIA(List<String> textos, String apiKey) async {
    if (textos.isEmpty) return ["No hay suficientes datos"];

    int muestraMax = 300; 
    String textoUnido = textos.take(muestraMax).join("\n").replaceAll(_patronUrl, "[Link]");

    final model = GenerativeModel(model: 'gemini-1.5-flash', apiKey: apiKey);

    final prompt = """
    Analiza el siguiente chat de WhatsApp y extrae 5 temas principales de conversación.
    Devuelve SOLO una lista simple, un tema por línea. Ejemplo:
    - Planificación de viaje
    - Tareas de la universidad
    
    Chat:
    $textoUnido
    """;

    try {
      final response = await model.generateContent([Content.text(prompt)]);
      String respuesta = response.text ?? "";
      

      List<String> temas = respuesta.split('\n')
          .map((l) => l.replaceAll(RegExp(r'^[-*•\d\). ]+'), '').trim()) 
          .where((l) => l.isNotEmpty)
          .toList();
          
      return temas;
    } catch (e) {
      return ["Error consultando IA: $e"];
    }
  }
}