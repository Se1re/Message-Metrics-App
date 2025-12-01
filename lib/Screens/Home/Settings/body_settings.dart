import 'package:flutter/material.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:ms_metricsapp/Themes/main_theme.dart';
import 'package:ms_metricsapp/Screens/Home/analysis_popup.dart';
import 'package:ms_metricsapp/BackendSettings/chat_service.dart';

int listResentFile = 0;
int historyFile = 10;
int graphFiles = 8;

class HomeBody extends StatefulWidget {
  const HomeBody({
    super.key,
  });

  @override
  State<HomeBody> createState() => _HomeBodyState();
}

class _HomeBodyState extends State<HomeBody> {
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: ListViewWidget(),
      ),
    );
  }
}

class ListViewWidget extends StatefulWidget {
  const ListViewWidget({
    super.key,
  });

  @override
  State<ListViewWidget> createState() => _ListViewWidgetState();
}

class _ListViewWidgetState extends State<ListViewWidget> {
  final ChatService _chatService = ChatService(); 
  bool _isLoading = false; 
  
  // 2. NUEVA VARIABLE: Para guardar los datos del último análisis en la pantalla principal
  ChatStats? _latestStats; 

  Future<void> _pickAndAnalyzeFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt'],
      );

      if (result != null) {
        setState(() => _isLoading = true); 

        File file = File(result.files.single.path!);
        String content = await file.readAsString();

        ChatStats stats = _chatService.analizarChat(content);

        List<String> temasDetectados = await _chatService.obtenerTemasConIA(stats.textosLimpios);

        setState(() {
          _isLoading = false; 
          listResentFile += 1;
          _latestStats = stats; 
        });

        if (mounted) {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) => AnalysisPopup(
              stats: stats, 
              temasIA: temasDetectados, 
            ),
          );
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      print("Error: $e");
    }
  }

  // 4. FUNCIÓN AUXILIAR: Genera las barras para la gráfica pequeña del Home
  List<BarChartGroupData> _generarBarrasResumen() {
    if (_latestStats == null) return [];
    
    List<BarChartGroupData> list = [];
    int dias = _latestStats!.dias > 0 ? _latestStats!.dias : 1;
    double maxPromedio = 0;

    // Calcular máximo para el fondo
    for (int i = 0; i < 24; i++) {
       double val = (_latestStats!.mensajesPorHora[i] ?? 0) / dias;
       if (val > maxPromedio) maxPromedio = val;
    }

    for (int i = 0; i < 24; i++) {
      int totalEnEsaHora = _latestStats!.mensajesPorHora[i] ?? 0;
      double promedio = totalEnEsaHora / dias;

      list.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: promedio, 
              color: Colors.white, // Color blanco para resaltar sobre el fondo morado
              width: 6, // Un poco más delgadas para el resumen
              borderRadius: BorderRadius.circular(2),
              backDrawRodData: BackgroundBarChartRodData(
                show: true,
                toY: maxPromedio == 0 ? 1 : maxPromedio * 1.1,
                color: Colors.white10,
              )
            )
          ],
        ),
      );
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {

    return ListView.builder(
      itemCount: 1,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.all(10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- PRIMER ELEMENTO (HEADER) ---
              Container(                                         
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color.fromARGB(255, 80, 45, 140),
                      const Color.fromARGB(255, 10, 44, 71)
                    ]
                  ),
                borderRadius: BorderRadius.circular(20)
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.all(8.0),
                      decoration: BoxDecoration(
                        color: setColors[1],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.file_copy, color: Colors.white),
                    ),
                    SizedBox(height: 10),
                    Text('Analiza Tus Chats', style: TextStyle(fontSize: 30, color: Color(0xffffffff))),
                    SizedBox(height: 10),
                    Text('Sube un archivo .txt con tus conversaciones y obtén información estadística instantánea con atractivas visualizaciones.', style: TextStyle(fontSize: 17, color: Color(0xffffffff))),
                    SizedBox(height: 20),
                    Container(
                      alignment: Alignment.center,
                      child: FilledButton(
                        onPressed: _isLoading ? null : _pickAndAnalyzeFile,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _isLoading 
                                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Icon(Icons.upload_file),
                            const SizedBox(width: 10),
                            Text(_isLoading ? 'Procesando...' : 'Ingresa el archivo a analizar')],
                        ),
                      ),
                    )
                  ],
                ),
              ),

              SizedBox(height: 10),

              // --- SEGUNDO ELEMENTO (CUADRITOS DE ESTADÍSTICAS) ---
              Container(                                  
              padding: EdgeInsets.all(10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                    // Cuadro 1
                    _buildSmallInfoCard(Icons.document_scanner, Colors.blueAccent, 'Archivos', '$listResentFile'),
                    // Cuadro 2
                    _buildSmallInfoCard(Icons.history, const Color.fromARGB(255, 229, 4, 245), 'Historial', '$historyFile'),
                    // Cuadro 3
                    _buildSmallInfoCard(Icons.pie_chart, const Color.fromARGB(255, 245, 114, 14), 'Gráficas', '$graphFiles'),
                  ],
                ),
              ),

              // --- TEXTO: ¿QUE QUIERES OBTENER? ---
              Container(padding: EdgeInsets.all(10), child: Text('¿Que quieres obtener?', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold))),

              // --- CUARTO Y QUINTO ELEMENTO (TARJETAS GRANDES) ---
              // (He simplificado esto visualmente en el código pero es lo mismo que tenías)
              _buildFeatureRow(
                Icons.chat, 'Análisis Mensajes', 'Total de mensajes, recuento de palabras y estadísticas de caracteres.',
                Icons.people, 'Info. Participantes', 'Quién envía más mensajes y patrones de respuesta.'
              ),
              _buildFeatureRow(
                Icons.punch_clock, 'Patrones temporales', 'Horas pico de mensajería y tendencias diarias.',
                Icons.analytics, 'Panel estadísticas', 'Métricas completas y visualización de datos.'
              ),

              // --- SEXTO ELEMENTO (TÍTULO RESUMEN) ---
              Container(
                padding: EdgeInsets.all(10),
                child: Text('Resumen Último Análisis', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
              ),

              // --- SÉPTIMO ELEMENTO (AQUÍ ESTÁ EL CAMBIO PRINCIPAL) ---
              Container(                    
                padding: EdgeInsets.all(10),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(                                     
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          const Color.fromARGB(255, 80, 45, 140),
                          const Color.fromARGB(255, 10, 44, 71)
                        ]
                      ),
                    borderRadius: BorderRadius.circular(20)
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.bar_chart, color: Colors.white),
                            SizedBox(width: 10,),
                            Text('Promedio último análisis:', style: TextStyle(fontSize: 20, color: Color(0xffffffff), fontWeight: FontWeight.bold))
                          ],
                        ),
                        SizedBox(height: 20),
                        
                        // 5. REEMPLAZO DE IMAGEN POR GRÁFICA REAL
                        Container(
                          height: 180, // Altura fija para la gráfica
                          child: _latestStats == null 
                            // Opción A: No hay datos todavía
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.analytics_outlined, size: 50, color: Colors.white24),
                                    SizedBox(height: 10),
                                    Text("Sube un archivo para ver el resumen", style: TextStyle(color: Colors.white54))
                                  ],
                                ),
                              )
                            // Opción B: Ya hay datos, mostramos la gráfica
                            : BarChart(
                                BarChartData(
                                  barTouchData: BarTouchData(
                                  enabled: true,
                                    touchTooltipData: BarTouchTooltipData(
                                      getTooltipColor: (group) => Colors.blueGrey, // Color de fondo del cartelito
                                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                        // 1. Convertimos la hora a texto simple (ej: "14h")
                                        String hora = "${group.x.toInt()}h";
                                        return BarTooltipItem(
                                          '$hora\n',
                                          const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                          children: <TextSpan>[
                                            TextSpan(
                                              // 2. TRUCO: .toStringAsFixed(1) corta los decimales a uno solo
                                              text: '${rod.toY.toStringAsFixed(1)} Mensajes', 
                                              style: const TextStyle(
                                                color: Colors.amberAccent, // Color amarillo para resaltar
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                  barGroups: _generarBarrasResumen(),
                                  borderData: FlBorderData(show: false),
                                  gridData: FlGridData(show: false),
                                  titlesData: FlTitlesData(
                                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: (value, meta) {
                                          // Mostrar horas simplificadas: 0, 6, 12, 18
                                          if (value % 6 == 0) {
                                            return Text(
                                              "${value.toInt()}h", 
                                              style: TextStyle(color: Colors.white70, fontSize: 10)
                                            );
                                          }
                                          return SizedBox();
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                        ),                   
                      ],
                    ),
                  ),
                ]
                ),
              ),

              // --- OCTAVO ELEMENTO (RESUMEN NÚMEROS) ---
              // Actualizamos estos números también con la data real
              Container(                             
                padding: EdgeInsets.all(10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildBottomStatCard(
                      Icons.message_outlined, 
                      const Color.fromARGB(255, 236, 112, 245), 
                      'Total Mensajes', 
                      _latestStats == null ? '---' : '${_latestStats!.totalMensajes}' // Dato Real
                    ),
                    _buildBottomStatCard(
                      Icons.people, 
                      const Color.fromARGB(255, 69, 196, 238), 
                      'Participantes', 
                      _latestStats == null ? '---' : '${_latestStats!.participantesCount}' // Dato Real
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- Widgets Auxiliares para limpiar el código ---

  Widget _buildSmallInfoCard(IconData icon, Color color, String title, String value) {
    return Container(
      width: 100, height: 150,
      decoration: BoxDecoration(color: Color.fromARGB(87, 81, 4, 107), borderRadius: BorderRadius.circular(20)),
      padding: EdgeInsets.all(5),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Container(
              padding: EdgeInsets.all(7),
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
              child: Icon(icon, color: Colors.white),
            ),
            Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text(value)
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureRow(IconData i1, String t1, String s1, IconData i2, String t2, String s2) {
    return Container(
      padding: EdgeInsets.all(10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildFeatureCard(i1, t1, s1),
          _buildFeatureCard(i2, t2, s2),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(IconData icon, String title, String subtitle) {
    return Container(
      width: 150, height: 150,
      decoration: BoxDecoration(color: Color.fromARGB(87, 81, 4, 107), borderRadius: BorderRadius.circular(20)),
      padding: EdgeInsets.all(5),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Container(padding: EdgeInsets.all(7), child: Icon(icon, color: Colors.white)),
            Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text(subtitle, style: TextStyle(fontSize: 10))
          ],
        ),
      ),
    );
  }

  Widget _buildBottomStatCard(IconData icon, Color iconColor, String title, String value) {
    return Container(
      width: 150, height: 110,
      decoration: BoxDecoration(color: Color.fromARGB(87, 81, 4, 107), borderRadius: BorderRadius.circular(20)),
      padding: EdgeInsets.all(5),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Container(padding: EdgeInsets.all(7), child: Icon(icon, color: iconColor)),
            Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text(value, style: TextStyle(fontSize: 15))
          ],
        ),
      ),
    );
  }
}