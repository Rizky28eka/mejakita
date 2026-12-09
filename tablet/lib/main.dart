import 'package:flutter/material.dart';

void main() => runApp(const MejaKitaApp());

class MejaKitaApp extends StatelessWidget {
  const MejaKitaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MejaKita',
      theme: ThemeData(colorSchemeSeed: Colors.deepPurple, useMaterial3: true),
      home: const Scaffold(body: Center(child: Text('MejaKita'))),
    );
  }
}
