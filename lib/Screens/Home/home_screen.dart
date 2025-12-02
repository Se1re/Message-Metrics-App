import 'package:flutter/material.dart';
import 'package:ms_metricsapp/Screens/Home/Settings/body_settings.dart';
import 'package:ms_metricsapp/Screens/Home/detailed_stats.dart'; 
import 'package:ms_metricsapp/BackendSettings/chat_service.dart';

class Homescreen extends StatefulWidget {
  const Homescreen({super.key});

  @override
  State<Homescreen> createState() => _HomescreenState();
}

class _HomescreenState extends State<Homescreen> {
  int _selectedIndex = 0; // 0 = Home, 1 = Análisis Completo
  
  ChatStats? _globalStats;
  List<String>? _globalTemas;

  void _actualizarDatos(ChatStats stats, List<String> temas) {
    setState(() {
      _globalStats = stats;
      _globalTemas = temas;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> _pages = [
      HomeBody(
        onAnalysisComplete: _actualizarDatos,
        currentStats: _globalStats,
        currentTemas: _globalTemas, 
      ),
      DetailedStatsScreen(
        stats: _globalStats,
        temas: _globalTemas,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 80,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text('Proyecto Introducción CC', style: TextStyle(color: Colors.white, fontWeight: FontWeight.normal, fontSize: 15)),
            Text('MessageMetrics', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 22)),
            Text(_selectedIndex == 0 ? 'Inicio' : 'Resultados Detallados', style: TextStyle(color: Colors.white70, fontSize: 14)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: CircleAvatar(
              backgroundImage: NetworkImage('https://ciencias.bogota.unal.edu.co/wp-content/uploads/Sarria-Zapata-Humberto.jpg'),
            ),
          )
        ],
      ),
      body: _pages[_selectedIndex],
      
      // --- BARRA INFERIOR DE NAVEGACIÓN ---
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (int index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        backgroundColor: Color(0xFF1E1E2C), 
        indicatorColor: Colors.deepPurpleAccent,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined, color: Colors.white70),
            selectedIcon: Icon(Icons.home, color: Colors.white),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined, color: Colors.white70),
            selectedIcon: Icon(Icons.analytics, color: Colors.white),
            label: 'Análisis Completo',
          ),
        ],
      ),
    );
  }
}