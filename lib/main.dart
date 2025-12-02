import 'package:flutter/material.dart';
import 'package:ms_metricsapp/Screens/Home/home_screen.dart';
import 'package:ms_metricsapp/Themes/main_theme.dart';
import 'package:intl/date_symbol_data_local.dart'; 

void main() async {
  WidgetsFlutterBinding.ensureInitialized(); 
  
  await initializeDateFormatting('es_ES', null);
  
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: Maintheme().themeapp(themeapp: 1),
      title: 'MsMetrics',
      home: Homescreen()
    );
  }
}
