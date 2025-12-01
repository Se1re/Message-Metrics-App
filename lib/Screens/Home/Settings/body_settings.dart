import 'package:flutter/material.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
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
              Container(                                         //Primer elemento de la lista.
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
                      child: Icon(
                        Icons.file_copy,
                        color: Colors.white,
                      ),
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


              Container(                                  //Segundo elemento de la lista
              padding: EdgeInsets.all(10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                    Container(                                   //Primer cuadro segundo elemento
                      width: 100,
                      height: 150,
                      decoration: BoxDecoration(
                        color: Color.fromARGB(87, 81, 4, 107),
                        borderRadius: BorderRadius.circular(20)
                      ),
                      padding: EdgeInsets.all(5),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Container(
                              padding: EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: Colors.blueAccent,
                                borderRadius: BorderRadius.circular(20)
                              ),
                              child: Icon(
                                Icons.document_scanner,
                                color: Colors.white,
                              ),
                            ),
                            Text('Archivos recientes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            Text('$listResentFile')
                          ],
                        ),
                      ),
                    ),
                    Container(           //Segundo cuadro segundo elemento
                      width: 100,
                      height: 150,
                      decoration: BoxDecoration(
                        color: Color.fromARGB(87, 81, 4, 107),
                        borderRadius: BorderRadius.circular(20)
                      ),
                      padding: EdgeInsets.all(8),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Container(
                              padding: EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: const Color.fromARGB(255, 229, 4, 245),
                                borderRadius: BorderRadius.circular(20)
                              ),
                              child: Icon(
                                Icons.history,
                                color: Colors.white,
                              ),
                            ),
                            Text('Historial', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            Text('$historyFile')
                          ],
                        ),
                    ),
                    Container(                   //Tercer cuadro segundo elemento
                      width: 100,
                      height: 150,
                      decoration: BoxDecoration(
                        color: Color.fromARGB(87, 81, 4, 107),
                        borderRadius: BorderRadius.circular(20)
                      ),
                      padding: EdgeInsets.all(8),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Container(
                              padding: EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: const Color.fromARGB(255, 245, 114, 14),
                                borderRadius: BorderRadius.circular(20)
                              ),
                              child: Icon(
                                Icons.history,
                                color: Colors.white,
                              ),
                            ),
                            Text('Graficas', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            Text('$graphFiles')
                          ],
                        ),
                    )
                  ],
                ),
              ),


              Container(                     // Tercer elemento de la lista
                padding: EdgeInsets.all(10),
                child: Text('¿Que quieres obtener?', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),),
              ),


              Container(                             //Cuarto elemento de la lista
                padding: EdgeInsets.all(10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Container(                                   //Primer cuadro cuarto elemento
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        color: Color.fromARGB(87, 81, 4, 107),
                        borderRadius: BorderRadius.circular(20)
                      ),
                      padding: EdgeInsets.all(5),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Container(
                              padding: EdgeInsets.all(7),
                              child: Icon(
                                Icons.chat,
                                color: Colors.white,
                              ),
                            ),
                            Text('Análisis Mensajes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            Text('Total de mensajes, recuento de palabras y estadísticas de caracteres.', style: TextStyle(fontSize: 10))
                          ],
                        ),
                      ),
                    ),

                    Container(                                   //Segundo cuadro cuarto elemento
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        color: Color.fromARGB(87, 81, 4, 107),
                        borderRadius: BorderRadius.circular(20)
                      ),
                      padding: EdgeInsets.all(5),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Container(
                              padding: EdgeInsets.all(7),
                              child: Icon(
                                Icons.people,
                                color: Colors.white,
                              ),
                            ),
                            Text('Info. Participantes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            Text('Quién envía más mensajes y patrones de respuesta.', style: TextStyle(fontSize: 10))
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),


              Container(                             //quinto elemento de la lista
                padding: EdgeInsets.all(10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Container(                                   //Primer cuadro quinto elemento
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        color: Color.fromARGB(87, 81, 4, 107),
                        borderRadius: BorderRadius.circular(20)
                      ),
                      padding: EdgeInsets.all(5),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Container(
                              padding: EdgeInsets.all(7),
                              child: Icon(
                                Icons.punch_clock,
                                color: Colors.white,
                              ),
                            ),
                            Text('Patrones temporales', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            Text('Horas pico de mensajería y tendencias diarias.', style: TextStyle(fontSize: 10))
                          ],
                        ),
                      ),
                    ),

                    Container(                                   //Segundo cuadro quinto elemento
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        color: Color.fromARGB(87, 81, 4, 107),
                        borderRadius: BorderRadius.circular(20)
                      ),
                      padding: EdgeInsets.all(5),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Container(
                              padding: EdgeInsets.all(7),
                              child: Icon(
                                Icons.analytics,
                                color: Colors.white,
                              ),
                            ),
                            Text('Panel de estadísticas', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            Text('Métricas completas y visualización de datos.', style: TextStyle(fontSize: 10))
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),


              Container(                     // Sexto elemento de la lista
                padding: EdgeInsets.all(10),
                child: Text('Resumen Último Análisis', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),),
              ),


              Container(                    //Septimo elemento de la lista
                padding: EdgeInsets.all(10),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                        SizedBox(height: 10),
                        Container(
                          padding: EdgeInsets.all(5),
                          child: Row(
                            children: [
                              Icon(Icons.arrow_outward),
                              SizedBox(width: 10,),
                              Text('Frecuencia', style: TextStyle(fontSize: 30, color: Color(0xffffffff)))
                            ],
                          )
                        ),
                        SizedBox(height: 10),
                        Image(image: NetworkImage('https://learn.microsoft.com/es-es/power-bi/consumer/media/end-user-analyze-visuals/power-bi-line-chart.png')),                       
                        SizedBox(height: 20)
                      ],
                    ),
                  ),
                ]
                ),
              ),


              Container(                             //Octavo elemento de la lista
                padding: EdgeInsets.all(10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(                                   //Primer cuadro octavo elemento
                      width: 150,
                      height: 110,
                      decoration: BoxDecoration(
                        color: Color.fromARGB(87, 81, 4, 107),
                        borderRadius: BorderRadius.circular(20)
                      ),
                      padding: EdgeInsets.all(5),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Container(
                              padding: EdgeInsets.all(7),
                              child: Icon(
                                Icons.message_outlined,
                                color: const Color.fromARGB(255, 236, 112, 245),
                              ),
                            ),
                            Text('Total Mensajes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            Text('1,847', style: TextStyle(fontSize: 15))
                          ],
                        ),
                      ),
                    ),

                    Container(                                   //Segundo cuadro octavo elemento
                      width: 150,
                      height: 110,
                      decoration: BoxDecoration(
                        color: Color.fromARGB(87, 81, 4, 107),
                        borderRadius: BorderRadius.circular(20)
                      ),
                      padding: EdgeInsets.all(5),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            Container(
                              padding: EdgeInsets.all(7),
                              child: Icon(
                                Icons.analytics,
                                color: const Color.fromARGB(255, 69, 196, 238),
                              ),
                            ),
                            Text('Participantes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            Text('87', style: TextStyle(fontSize: 15))
                          ],
                        ),
                      ),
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
}
