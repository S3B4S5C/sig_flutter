import 'package:flutter/material.dart';

import 'lineas/lineas_screen.dart';
import 'direcciones_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  final _screens = const [
    LineasScreen(),
    DireccionesScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.route),
            label: 'Líneas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.directions),
            label: 'Direcciones',
          ),
        ],
      ),
    );
  }
}
