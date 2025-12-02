import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart'; 
import '../../BackendSettings/chat_service.dart';

class DetailedStatsScreen extends StatefulWidget {
  final ChatStats? stats;
  final List<String>? temas; 

  const DetailedStatsScreen({super.key, required this.stats, this.temas});

  @override
  State<DetailedStatsScreen> createState() => _DetailedStatsScreenState();
}

class _DetailedStatsScreenState extends State<DetailedStatsScreen> {
  List<FlSpot> _puntosMensuales = [];
  double _minX = 0; double _maxX = 0; double _maxY = 0;

  @override
  void initState() {
    super.initState();
    _calcularDatosMensuales();
  }

  void _calcularDatosMensuales() {
     if (widget.stats == null || widget.stats!.todosLosTiempos.isEmpty) return;
     Map<String, int> conteoPorMes = {};
     DateTime? primerFecha;
     DateTime? ultimaFecha;
     int maxConteo = 0;

     for (var fecha in widget.stats!.todosLosTiempos) {
       if (primerFecha == null || fecha.isBefore(primerFecha)) primerFecha = fecha;
       if (ultimaFecha == null || fecha.isAfter(ultimaFecha)) ultimaFecha = fecha;
       String mesKey = "${fecha.year}-${fecha.month.toString().padLeft(2, '0')}";
       conteoPorMes[mesKey] = (conteoPorMes[mesKey] ?? 0) + 1;
       if (conteoPorMes[mesKey]! > maxConteo) maxConteo = conteoPorMes[mesKey]!;
     }
     List<FlSpot> puntosTemp = [];
     conteoPorMes.forEach((key, count) {
       List<String> parts = key.split('-');
       DateTime fechaRepresentativa = DateTime(int.parse(parts[0]), int.parse(parts[1]), 1);
       puntosTemp.add(FlSpot(fechaRepresentativa.millisecondsSinceEpoch.toDouble(), count.toDouble()));
     });
     puntosTemp.sort((a, b) => a.x.compareTo(b.x));
     setState(() {
       _puntosMensuales = puntosTemp;
       if (primerFecha != null && ultimaFecha != null) {
         _minX = DateTime(primerFecha.year, primerFecha.month, 1).subtract(const Duration(days: 15)).millisecondsSinceEpoch.toDouble();
         _maxX = DateTime(ultimaFecha.year, ultimaFecha.month, 1).add(const Duration(days: 15)).millisecondsSinceEpoch.toDouble();
       }
       _maxY = maxConteo.toDouble() * 1.2; 
       if (_maxY == 0) _maxY = 10;
     });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.stats == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.analytics_outlined, size: 80, color: Colors.white24),
            SizedBox(height: 20),
            Text("No hay datos para mostrar", style: TextStyle(color: Colors.white54, fontSize: 18)),
          ],
        ),
      );
    }

    final participantesOrdenados = widget.stats!.mensajesPorParticipante.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
      
    final emojisOrdenados = widget.stats!.topEmojis.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topEmojis = emojisOrdenados.take(12).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          Text("Análisis Profundo", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
          SizedBox(height: 20),

          // --- GRÁFICA MENSUAL ---
          Container(
             padding: EdgeInsets.fromLTRB(20, 20, 20, 10),
             decoration: BoxDecoration(color: Color(0xFF1E1E2C), borderRadius: BorderRadius.circular(20)),
             child: Column(
               crossAxisAlignment: CrossAxisAlignment.start,
               children: [
                 Text("Evolución Mensual", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                 SizedBox(height: 30),
                 SizedBox(
                   height: 250, 
                   child: _puntosMensuales.isEmpty 
                     ? Center(child: Text("No hay suficientes datos", style: TextStyle(color: Colors.white54)))
                     : LineChart(
                        LineChartData(
                          minX: _minX, maxX: _maxX, minY: 0, maxY: _maxY,
                          gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (value) => FlLine(color: Colors.white10, strokeWidth: 1)),
                          titlesData: FlTitlesData(
                            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true, reservedSize: 30, interval: (_maxX - _minX) / 5,
                                getTitlesWidget: (value, meta) {
                                  DateTime date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
                                  return Padding(padding: const EdgeInsets.only(top: 8.0), child: Text(DateFormat('MMM yy', 'es_ES').format(date), style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.bold)));
                                },
                              ),
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (touchedSpot) => Colors.blueGrey,
                          getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
                            return touchedBarSpots.map((barSpot) {
                                // Convertir fecha X a texto legible
                                DateTime date = DateTime.fromMillisecondsSinceEpoch(barSpot.x.toInt());
                                String mesStr = DateFormat('MMMM yyyy', 'es_ES').format(date);
                                
                                return LineTooltipItem(
                                  '$mesStr\n',
                                  const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                  children: [
                                     TextSpan(
                                      text: '${barSpot.y.toInt()} mensajes',
                                      style: const TextStyle(
                                        color: Colors.amberAccent, 
                                        fontWeight: FontWeight.normal, 
                                        fontSize: 12
                                      ),
                                    ),
                                  ]
                                );
                            }).toList();
                          }
                        )
                      ),
                          lineBarsData: [
                            LineChartBarData(
                              spots: _puntosMensuales, isCurved: false, color: Colors.blueAccent, barWidth: 3, isStrokeCapRound: true,
                              dotData: FlDotData(show: true, getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(radius: 4, color: Colors.blueAccent, strokeWidth: 2, strokeColor: Colors.white)),
                              belowBarData: BarAreaData(show: true, color: Colors.blueAccent.withOpacity(0.1)),
                            ),
                          ],
                        ),
                     ),
                 ),
               ],
             ),
          ),

          SizedBox(height: 20),

          // --- TEMAS IA ---
          if (widget.temas != null && widget.temas!.isNotEmpty) ...[
            Text("Temas de Conversación (IA)", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            SizedBox(height: 10),
            Container(
              padding: EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.deepPurple.withOpacity(0.2), 
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.deepPurpleAccent.withOpacity(0.3))
              ),
              child: Column(
                children: widget.temas!.map((tema) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(Icons.auto_awesome, color: Colors.amber, size: 18),
                      SizedBox(width: 12),
                      Expanded(child: Text(tema, style: TextStyle(color: Colors.white, fontSize: 15))),
                    ],
                  ),
                )).toList(),
              ),
            ),
            SizedBox(height: 30),
          ],

          // --- EMOJIS FAVORITOS ---
          Text("Emojis Favoritos", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
          SizedBox(height: 15),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 20, horizontal: 10),
            decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(20)),
            child: topEmojis.isEmpty 
              ? Center(child: Text("No se encontraron emojis", style: TextStyle(color: Colors.white38)))
              : Wrap(
                  spacing: 20, runSpacing: 20, alignment: WrapAlignment.center,
                  children: topEmojis.map((e) {
                    return Column(mainAxisSize: MainAxisSize.min, children: [Text(e.key, style: TextStyle(fontSize: 28)), SizedBox(height: 4), Text("${e.value}", style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold))]);
                  }).toList(),
                ),
          ),
          
          SizedBox(height: 30),

          // --- RANKING COMPLETO ---
          Text("Ranking Completo (${participantesOrdenados.length})", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
          SizedBox(height: 10),
          ...participantesOrdenados.map((e) {
             double porcentaje = (e.value / widget.stats!.totalMensajes);
             return Container(
               margin: EdgeInsets.only(bottom: 10),
               padding: EdgeInsets.all(15),
               decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(15)),
               child: Row(
                 children: [
                   CircleAvatar(backgroundColor: Colors.primaries[e.key.hashCode % Colors.primaries.length], child: Text(e.key.substring(0, 1).toUpperCase(), style: TextStyle(color: Colors.white))),
                   SizedBox(width: 15),
                   Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(e.key, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), SizedBox(height: 5), ClipRRect(borderRadius: BorderRadius.circular(5), child: LinearProgressIndicator(value: porcentaje, backgroundColor: Colors.black26, color: Colors.primaries[e.key.hashCode % Colors.primaries.length], minHeight: 6))])),
                   SizedBox(width: 10),
                   Text("${e.value}", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                 ],
               ),
             );
          }).toList(),
          SizedBox(height: 50),
        ],
      ),
    );
  }
}