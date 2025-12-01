import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../BackendSettings/chat_service.dart';


class AnalysisPopup extends StatelessWidget {
  final ChatStats stats;

  const AnalysisPopup({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85, 
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E2C), 
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Resultados del Análisis", 
                  style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                )
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [

                Row(
                  children: [
                    _buildStatCard("Mensajes", "${stats.totalMensajes}", Icons.message, Colors.blue),
                    _buildStatCard("Días", "${stats.dias}", Icons.calendar_today, Colors.orange),
                  ],
                ),
                Row(
                  children: [
                    _buildStatCard("Participantes", "${stats.participantesCount}", Icons.people, Colors.purple),
                    _buildStatCard("Promedio/Día", stats.promedioDiario.toStringAsFixed(1), Icons.show_chart, Colors.green),
                  ],
                ),

                const SizedBox(height: 30),
                const Text("Actividad por Hora", style: TextStyle(color: Colors.white, fontSize: 18)),
                const SizedBox(height: 20),

                SizedBox(
                  height: 200,
                  child: BarChart(
                    BarChartData(
                      barGroups: _getBarGroups(),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {

                              if (value % 4 == 0) {
                                return Text("${value.toInt()}h", style: const TextStyle(color: Colors.white, fontSize: 10));
                              }
                              return const SizedBox();
                            },
                          ),
                        ),
                      ),
                      gridData: const FlGridData(show: false),
                    ),
                  ),
                ),

                const SizedBox(height: 30),
                const Text("Top Participantes", style: TextStyle(color: Colors.white, fontSize: 18)),
                const SizedBox(height: 20),

                SizedBox(
                  height: 200,
                  child: PieChart(
                    PieChartData(
                      sections: _getPieSections(),
                      centerSpaceRadius: 40,
                      sectionsSpace: 2,
                    ),
                  ),
                ),
                
                Column(
                  children: stats.mensajesPorParticipante.entries.take(5).map((e) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Container(width: 12, height: 12, color: Colors.primaries[e.key.hashCode % Colors.primaries.length]),
                          const SizedBox(width: 8),
                          Expanded(child: Text("${e.key} (${e.value})", style: const TextStyle(color: Colors.white70))),
                        ],
                      ),
                    );
                  }).toList(),
                ),

                 const SizedBox(height: 30),
                 _buildMediaStats(),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(5),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: color.withOpacity(0.2),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 10),
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            Text(title, style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaStats() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _mediaItem(Icons.image, "${stats.fotos}", "Fotos"),
          _mediaItem(Icons.videocam, "${stats.videos}", "Videos"),
          _mediaItem(Icons.audiotrack, "${stats.audios}", "Audios"),
        ],
      ),
    );
  }

  Widget _mediaItem(IconData icon, String val, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70),
        const SizedBox(height: 5),
        Text(val, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 10)),
      ],
    );
  }


  List<BarChartGroupData> _getBarGroups() {
    List<BarChartGroupData> list = [];
    for (int i = 0; i < 24; i++) {
      double qty = (stats.mensajesPorHora[i] ?? 0).toDouble();
      list.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(toY: qty, color: Colors.blueAccent, width: 8, borderRadius: BorderRadius.circular(2))
          ],
        ),
      );
    }
    return list;
  }

  List<PieChartSectionData> _getPieSections() {
    var sortedEntries = stats.mensajesPorParticipante.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value)); 
    
    var topEntries = sortedEntries.take(5).toList();
    
    return topEntries.map((e) {
      final isLarge = e.value == topEntries.first.value; 
      return PieChartSectionData(
        color: Colors.primaries[e.key.hashCode % Colors.primaries.length],
        value: e.value.toDouble(),
        title: '${(e.value / stats.totalMensajes * 100).toStringAsFixed(0)}%',
        radius: isLarge ? 60 : 50,
        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();
  }
}