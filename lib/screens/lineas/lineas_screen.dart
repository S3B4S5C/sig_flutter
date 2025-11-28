import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../models/linea.dart';
import 'linea_detail_screen.dart';
import '../../theme.dart';

class LineasScreen extends StatefulWidget {
  const LineasScreen({super.key});

  @override
  State<LineasScreen> createState() => _LineasScreenState();
}

class _LineasScreenState extends State<LineasScreen> {
  final ApiClient _api = ApiClient();
  late Future<List<Linea>> _futureLineas;

  @override
  void initState() {
    super.initState();
    _futureLineas = _api.getLineas();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _futureLineas = _api.getLineas();
          });
        },
        child: FutureBuilder<List<Linea>>(
          future: _futureLineas,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(
                children: [
                  const SizedBox(height: 80),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Text(
                        'Ocurrió un error al cargar las líneas.\n\n${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              );
            }
            final lineas = snapshot.data ?? [];
            if (lineas.isEmpty) {
              return const Center(child: Text('No hay líneas disponibles.'));
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: lineas.length,
              itemBuilder: (context, index) {
                final linea = lineas[index];
                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    leading: _LineaAvatar(linea: linea),
                    title: Text(
                      linea.codigo,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      linea.nombre.isEmpty ? 'Sin nombre' : linea.nombre,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => LineaDetailScreen(linea: linea),
                        ),
                      );
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _LineaAvatar extends StatelessWidget {
  const _LineaAvatar({required this.linea});

  final Linea linea;

  @override
  Widget build(BuildContext context) {
    Color color;
    try {
      final hex = linea.colorHex.replaceFirst('#', '');
      color = Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      color = AppColors.slateBlue;
    }

    return CircleAvatar(
      backgroundColor: color,
      foregroundColor: Colors.white,
      child: Text(
        linea.codigo,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}
