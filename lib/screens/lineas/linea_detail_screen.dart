import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../api/api_client.dart';
import '../../models/linea.dart';
import '../../models/ruta.dart';
import '../../theme.dart';

class LineaDetailScreen extends StatefulWidget {
  const LineaDetailScreen({super.key, required this.linea});

  final Linea linea;

  @override
  State<LineaDetailScreen> createState() => _LineaDetailScreenState();
}

class _LineaDetailScreenState extends State<LineaDetailScreen> {
  final ApiClient _api = ApiClient();

  late Future<List<RutaConPuntos>> _futureRutas;

  @override
  void initState() {
    super.initState();
    _futureRutas = _loadRutas();
  }

  Future<List<RutaConPuntos>> _loadRutas() async {
    final ida = await _api.getRutaDeLinea(
      codigoLinea: widget.linea.codigo,
      sentido: 1,
    );
    RutaConPuntos? vuelta;
    try {
      vuelta = await _api.getRutaDeLinea(
        codigoLinea: widget.linea.codigo,
        sentido: 2,
      );
    } catch (_) {
      vuelta = null;
    }
    return [ida, if (vuelta != null) vuelta];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Línea ${widget.linea.codigo}'),
      ),
      body: FutureBuilder<List<RutaConPuntos>>(
        future: _futureRutas,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  'Error al cargar las rutas de la línea.\n\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final rutas = snapshot.data ?? [];
          if (rutas.isEmpty || rutas.first.puntos.isEmpty) {
            return const Center(child: Text('No hay puntos para esta línea.'));
          }

          // Tomamos el primer punto de la primera ruta para centrar el mapa
          final firstPunto = rutas.first.puntos.first;
          final initialCenter = LatLng(firstPunto.latitud, firstPunto.longitud);

          final polylines = <Polyline>[];
          final markers = <Marker>[];

          for (var i = 0; i < rutas.length; i++) {
            final ruta = rutas[i];
            final isIda = ruta.sentido == 1;
            final points = ruta.puntos
                .map((p) => LatLng(p.latitud, p.longitud))
                .toList();

            polylines.add(
              Polyline(
                points: points,
                strokeWidth: 4,
                color: isIda
                    ? AppColors.slateBlue.withValues(alpha: 0.9)
                    : AppColors.darkGrey.withValues(alpha: 0.8),
              ),
            );

            // Marcadores discretos (por ahora solo algunos cada N puntos)
            for (var j = 0; j < ruta.puntos.length; j += 6) {
              final p = ruta.puntos[j];
              markers.add(
                Marker(
                  point: LatLng(p.latitud, p.longitud),
                  width: 32,
                  height: 32,
                  child: Container(
                    decoration: BoxDecoration(
                      color: isIda
                          ? AppColors.slateBlue
                          : AppColors.darkGrey,
                      shape: BoxShape.circle,
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        )
                      ],
                    ),
                    child: const Icon(
                      Icons.circle,
                      size: 10,
                      color: Colors.white,
                    ),
                  ),
                ),
              );
            }
          }

          return Column(
            children: [
              // Tarjeta con info de la línea
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
                child: _LineaInfoHeader(linea: widget.linea, rutas: rutas),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: initialCenter,
                      initialZoom: 14,
                      minZoom: 10,
                      maxZoom: 18,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.routes_app',
                      ),
                      PolylineLayer(polylines: polylines),
                      MarkerLayer(markers: markers),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LineaInfoHeader extends StatelessWidget {
  const _LineaInfoHeader({
    required this.linea,
    required this.rutas,
  });

  final Linea linea;
  final List<RutaConPuntos> rutas;

  @override
  Widget build(BuildContext context) {
    final ida = rutas.where((r) => r.sentido == 1).isNotEmpty;
    final vuelta = rutas.where((r) => r.sentido == 2).isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.directions_bus, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Línea ${linea.codigo}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  linea.nombre.isEmpty ? 'Sin nombre' : linea.nombre,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.darkGrey.withValues(alpha: 0.7)),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (ida)
                      _Chip(
                        label: 'Ida',
                        color: AppColors.slateBlue,
                      ),
                    if (vuelta) const SizedBox(width: 8),
                    if (vuelta)
                      const _Chip(
                        label: 'Vuelta',
                        color: AppColors.darkGrey,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
