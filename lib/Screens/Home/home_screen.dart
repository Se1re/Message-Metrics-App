import 'package:flutter/material.dart';
import 'package:ms_metricsapp/Screens/Home/Settings/body_settings.dart';

class Homescreen extends StatelessWidget {
  const Homescreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 100,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Text('Proyecto Introducción CC ', style: TextStyle(color: Color(0xffffffff),fontSize: 15)),
          Text('MessageMetrics', style: TextStyle(color: Color(0xffffffff))),
          ],
        ) ,
        actions: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: CircleAvatar(
              backgroundImage: NetworkImage('https://media.newyorker.com/photos/5ba177da9eb2f7420aadeb98/1:1/w_1003,h_1003,c_limit/Cohen-Linus-Torvalds.jpg'),
            ),
          )
        ],
      ),
      body: HomeBody()
    );
  }
}