import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:ms_metricsapp/BackendSettings/chat_service.dart';

class AnalysisPopup extends StatefulWidget {
  final ChatStats stats;
  final List<String> temasIA;

  const AnalysisPopup({super.key, required this.stats, required this.temasIA});

  @override
  State<AnalysisPopup> createState() => _AnalysisPopupState();
}

class _AnalysisPopupState extends State<AnalysisPopup> {
  int? _diaSeleccionado; 
  DateTimeRange? _rangoFechaSeleccionado;
  
  late Map<int, int> _mensajesPorHoraFiltrados;
  late int _diasTotalesFiltrados;

  @override
  void initState() {
    super.initState();
    _recalcularDatos(); 
  }

  void _recalcularDatos() {
    Map<int, int> tempPorHora = {};
    Set<String> diasUnicos = {};

    for (var fecha in widget.stats.todosLosTiempos) {
      // 1. Filtro de Rango de Fecha
      if (_rangoFechaSeleccionado != null) {
        if (fecha.isBefore(_rangoFechaSeleccionado!.start) || 
            fecha.isAfter(_rangoFechaSeleccionado!.end.add(const Duration(days: 1)))) {
          continue;
        }
      }

      // 2. Filtro de Día de la Semana
      if (_diaSeleccionado != null) {
        if (fecha.weekday != _diaSeleccionado) {
          continue;
        }
      }

      // agregamos al conteo
      tempPorHora[fecha.hour] = (tempPorHora[fecha.hour] ?? 0) + 1;
      diasUnicos.add("${fecha.year}-${fecha.month}-${fecha.day}");
    }

    setState(() {
      _mensajesPorHoraFiltrados = tempPorHora;
      _diasTotalesFiltrados = diasUnicos.isEmpty ? 1 : diasUnicos.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Ordenamos participantes (esto no cambia con el filtro de horas, es global)
    final List<MapEntry<String, int>> listaOrdenada = widget.stats.mensajesPorParticipante.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final List<MapEntry<String, int>> top5Participantes = listaOrdenada.take(5).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.90, 
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E2C),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
      ),
      child: Column(
        children: [
          // Cabecera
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
                // Resumen Global
                Row(
                  children: [
                    _buildStatCard("Mensajes", "${widget.stats.totalMensajes}", Icons.message, Colors.blue),
                    _buildStatCard("Días", "${widget.stats.dias}", Icons.calendar_today, Colors.orange),
                  ],
                ),
                Row(
                  children: [
                    _buildStatCard("Participantes", "${widget.stats.participantesCount}", Icons.people, Colors.purple),
                    _buildStatCard("Promedio Total", widget.stats.promedioDiario.toStringAsFixed(1), Icons.show_chart, Colors.green),
                  ],
                ),
                
                const SizedBox(height: 30),
                const Divider(color: Colors.white24),
                const SizedBox(height: 10),

                // --- SECCIÓN DE FILTROS ---
                const Text("Filtrar Actividad por Hora", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      // FILTRO 1: DÍA DE LA SEMANA
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(10)),
                        child: DropdownButton<int?>(
                          value: _diaSeleccionado,
                          dropdownColor: const Color(0xFF2D2D44),
                          underline: const SizedBox(),
                          icon: const Icon(Icons.filter_list, color: Colors.white70),
                          hint: const Text("Todos los días", style: TextStyle(color: Colors.white70)),
                          items: const [
                            DropdownMenuItem(value: null, child: Text("Todos los días", style: TextStyle(color: Colors.white))),
                            DropdownMenuItem(value: 1, child: Text("Lunes", style: TextStyle(color: Colors.white))),
                            DropdownMenuItem(value: 2, child: Text("Martes", style: TextStyle(color: Colors.white))),
                            DropdownMenuItem(value: 3, child: Text("Miércoles", style: TextStyle(color: Colors.white))),
                            DropdownMenuItem(value: 4, child: Text("Jueves", style: TextStyle(color: Colors.white))),
                            DropdownMenuItem(value: 5, child: Text("Viernes", style: TextStyle(color: Colors.white))),
                            DropdownMenuItem(value: 6, child: Text("Sábado", style: TextStyle(color: Colors.white))),
                            DropdownMenuItem(value: 7, child: Text("Domingo", style: TextStyle(color: Colors.white))),
                          ],
                          onChanged: (val) {
                            setState(() => _diaSeleccionado = val);
                            _recalcularDatos();
                          },
                        ),
                      ),
                      
                      const SizedBox(width: 10),

                      // FILTRO 2: RANGO DE FECHAS
                      ElevatedButton.icon(
                        icon: const Icon(Icons.date_range, size: 18),
                        label: Text(_rangoFechaSeleccionado == null 
                          ? "Fechas" 
                          : "${DateFormat('dd/MM').format(_rangoFechaSeleccionado!.start)} - ${DateFormat('dd/MM').format(_rangoFechaSeleccionado!.end)}"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _rangoFechaSeleccionado == null ? Colors.white10 : Colors.blueAccent,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () async {
                          final picked = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(2010),
                            lastDate: DateTime.now(),
                            builder: (context, child) {
                              return Theme(
                                data: ThemeData.dark().copyWith(
                                  colorScheme: const ColorScheme.dark(primary: Colors.blueAccent),
                                ),
                                child: child!,
                              );
                            }
                          );
                          if (picked != null) {
                            setState(() => _rangoFechaSeleccionado = picked);
                            _recalcularDatos();
                          }
                        },
                      ),

                      // BOTÓN LIMPIAR
                      if (_diaSeleccionado != null || _rangoFechaSeleccionado != null)
                        IconButton(
                          icon: const Icon(Icons.refresh, color: Colors.redAccent),
                          onPressed: () {
                            setState(() {
                              _diaSeleccionado = null;
                              _rangoFechaSeleccionado = null;
                            });
                            _recalcularDatos();
                          },
                        )
                    ],
                  ),
                ),

                const SizedBox(height: 20),
                
                // --- GRÁFICA DE BARRAS DINÁMICA ---
                SizedBox(
                  height: 220, 
                  child: BarChart(
                    BarChartData(
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (group) => Colors.blueGrey,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            String hora = "${group.x.toInt().toString().padLeft(2, '0')}:00";
                            return BarTooltipItem(
                              '$hora\n',
                              const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              children: <TextSpan>[
                                TextSpan(
                                  text: '${rod.toY.toStringAsFixed(1)} Mensajes (Prom)',
                                  style: const TextStyle(color: Colors.yellowAccent, fontSize: 12),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      barGroups: _getBarGroupsFiltrados(), // <--- USA LA LISTA FILTRADA
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 30,
                            getTitlesWidget: (value, meta) {
                              if (value % 4 == 0) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(
                                    "${value.toInt().toString().padLeft(2, '0')}:00", 
                                    style: const TextStyle(color: Colors.white54, fontSize: 10)
                                  ),
                                );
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
                const Divider(color: Colors.white24),

                // --- SECCIÓN TOP TEMAS IA ---
                const Text("Temas Principales (IA)", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.withOpacity(0.3), 
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.deepPurpleAccent.withOpacity(0.5))
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: widget.temasIA.map((tema) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.auto_awesome, color: Colors.amberAccent, size: 16),
                          const SizedBox(width: 10),
                          Expanded(child: Text(tema, style: const TextStyle(color: Colors.white, fontSize: 14))),
                        ],
                      ),
                    )).toList(),
                  ),
                ),

                const SizedBox(height: 30),
                
                // Top Participantes
                const SizedBox(height: 20),
                const Text("Top 5 Más Activos (Global)", style: TextStyle(color: Colors.white, fontSize: 18)),
                const SizedBox(height: 20),
                SizedBox(
                  height: 200,
                  child: PieChart(PieChartData(sections: _getPieSections(top5Participantes, widget.stats.totalMensajes))),
                ),
                
                // Leyenda
                Column(
                  children: top5Participantes.map((e) {
                    final porcentaje = (e.value / widget.stats.totalMensajes * 100).toStringAsFixed(1);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Container(width: 12, height: 12, color: Colors.primaries[e.key.hashCode % Colors.primaries.length]),
                          const SizedBox(width: 8),
                          Expanded(child: Text(e.key, style: const TextStyle(color: Colors.white), overflow: TextOverflow.ellipsis)),
                          Text("${e.value} Mensajes (${porcentaje}%)", style: const TextStyle(color: Colors.white70)),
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


  List<BarChartGroupData> _getBarGroupsFiltrados() {
    List<BarChartGroupData> list = [];
    int dias = _diasTotalesFiltrados > 0 ? _diasTotalesFiltrados : 1;
    double maxPromedio = 0;

    for (int i = 0; i < 24; i++) {
       double val = (_mensajesPorHoraFiltrados[i] ?? 0) / dias;
       if (val > maxPromedio) maxPromedio = val;
    }

    for (int i = 0; i < 24; i++) {
      int totalEnEsaHora = _mensajesPorHoraFiltrados[i] ?? 0;
      double promedio = totalEnEsaHora / dias;

      list.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: promedio, 
              color: Colors.blueAccent, 
              width: 8, 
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

  List<PieChartSectionData> _getPieSections(List<MapEntry<String, int>> topData, int total) {
    return topData.map((e) {
      final isLarge = e == topData.first; 
      return PieChartSectionData(
        color: Colors.primaries[e.key.hashCode % Colors.primaries.length],
        value: e.value.toDouble(),
        title: '${(e.value / total * 100).toStringAsFixed(0)}%',
        radius: isLarge ? 60 : 50,
        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();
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
            Text(title, style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaStats() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(15)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _mediaItem(Icons.image, "${widget.stats.fotos}", "Fotos"),
          _mediaItem(Icons.videocam, "${widget.stats.videos}", "Videos"),
          _mediaItem(Icons.audiotrack, "${widget.stats.audios}", "Audios"),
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
}