import 'package:flutter/material.dart';

import 'widgets/status_bar.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Design Hub',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFAF8F3),
      ),
      home: const Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: StatusBar(),
        ),
      ),
    );
  }
}
