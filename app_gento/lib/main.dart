import 'package:flutter/material.dart';
import 'screens/pantalla_login.dart'; 

void main() {
  runApp(const GentoApp());
}

class GentoApp extends StatelessWidget {
  const GentoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gento SRL',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
        useMaterial3: true,
      ),
      home: const PantallaLogin(), 
    );
  }
}