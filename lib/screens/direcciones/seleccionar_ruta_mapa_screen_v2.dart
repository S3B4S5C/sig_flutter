import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../api/api_client.dart';
import '../../models/ruta_planificada.dart';
import '../../theme.dart';
import 'detalle_ruta_screen.dart';

class SeleccionarRutaMapaScreenV2 extends StatefulWidget {
  const SeleccionarRutaMapaScreenV2({super.key});

  @override
  State<SeleccionarRutaMapaScreenV2> createState() =>
      _SeleccionarRutaMapaScreenV2State();
}

class _SeleccionarRutaMapaScreenV2State
    extends State<SeleccionarRutaMapaScreenV2> {
  final ApiClient _api = ApiClient();
  final MapController _mapController = MapController();

  LatLng? _inicio;
  LatLng? _fin;
  bool _selectingInicio = true;

  RutaPlanificada? _ruta;
  bool _loadingRuta = false;
  String? _error;

  Polyline? _dottedLinePolyline;
  Polyline? _walkFromInicioPolyline;
  Polyline? _walkToFinPolyline;

  void _onMapTap(TapPosition tapPosition, LatLng latLng) {
    setState(() {
      if (_selectingInicio) {
        _inicio = latLng;
        _selectingInicio = false;

        // Añadir línea punteada cuando tengamos inicio y fin
        if (_fin != null) {
          _updateDottedLine();
        }
      } else {
        _fin = latLng;
        _selectingInicio = true;

        // Añadir línea punteada
        if (_inicio != null) {
          _updateDottedLine();
        }
      }

      // Limpiar ruta anterior
      _ruta = null;
      _walkFromInicioPolyline = null;
      _walkToFinPolyline = null;
    });
  }

  void _updateDottedLine() {
    if (_inicio != null && _fin != null) {
      setState(() {
        _dottedLinePolyline = Polyline(
          points: [_inicio!, _fin!],
          strokeWidth: 2,
          color: AppColors.darkGrey.withValues(alpha: 0.5),
          isDotted: true,
        );
      });
    }
  }

  Future<void> _buscarRuta() async {
    final inicio = _inicio;
    final fin = _fin;
    if (inicio == null || fin == null) return;

    setState(() {
      _loadingRuta = true;
      _error = null;
      _ruta = null;
      _walkFromInicioPolyline = null;
      _walkToFinPolyline = null;
      _dottedLinePolyline = null; // Ocultar línea punteada
    });

    try {
      final ruta = await _api.planificarRuta(
        inicioLat: inicio.latitude,
        inicioLon: inicio.longitude,
        finLat: fin.latitude,
        finLon: fin.longitude,
      );
      setState(() {
        _ruta = ruta;
      });

      await _buildWalkingPolylines(ruta);

      if (ruta.puntos.isNotEmpty) {
        final first = ruta.puntos.first;
        _mapController.move(
          LatLng(first.latitud, first.longitud),
          14,
        );
      }
    } catch (e) {
      setState(() {
        _error = 'Error al buscar ruta: $e';
      });
    } finally {
      setState(() {
        _loadingRuta = false;
      });
    }
  }

  Color _colorForLine(
    String codigo,
    Map<String, Color> lineColors,
    List<Color> palette,
  ) {
    if (!lineColors.containsKey(codigo)) {
      final index = lineColors.length % palette.length;
      lineColors[codigo] = palette[index];
    }
    return lineColors[codigo]!;
  }

  Future<List<LatLng>?> _fetchWalkingRoute(LatLng from, LatLng to) async {
    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/foot/'
        '${from.longitude},${from.latitude};'
        '${to.longitude},${to.latitude}'
        '?overview=full&geometries=geojson',
      );

      final resp = await http.get(url);
      if (resp.statusCode != 200) {
        print('OSRM error status: ${resp.statusCode}');
        return null;
      }

      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final routes = data['routes'] as List<dynamic>?;
      if (routes == null || routes.isEmpty) return null;

      final geometry = routes[0]['geometry'] as Map<String, dynamic>;
      final coords = geometry['coordinates'] as List<dynamic>;

      return coords.map<LatLng>((c) {
        final lon = (c[0] as num).toDouble();
        final lat = (c[1] as num).toDouble();
        return LatLng(lat, lon);
      }).toList();
    } catch (e) {
      print('Error al pedir ruta caminando: $e');
      return null;
    }
  }

  Future<void> _buildWalkingPolylines(RutaPlanificada ruta) async {
    final inicio = _inicio;
    final fin = _fin;
    if (inicio == null || fin == null) return;

    final puntos = ruta.puntos;
    if (puntos.length < 2) return;

    if (ruta.lineas.isEmpty) {
      final routePoints = await _fetchWalkingRoute(inicio, fin);
      setState(() {
        _walkFromInicioPolyline = Polyline(
          points: routePoints ?? [inicio, fin],
          strokeWidth: 4,
          color: Colors.green,
        );
        _walkToFinPolyline = null;
      });
      return;
    }

    int startIndex = 0;
    int endIndex = puntos.length - 1;

    if (puntos.first.descripcion == 'Origen') {
      startIndex = 1;
    }
    if (puntos.last.descripcion == 'Destino') {
      endIndex = puntos.length - 2;
    }

    if (startIndex >= endIndex) {
      return;
    }

    final firstBusStop = puntos[startIndex];
    final lastBusStop = puntos[endIndex];

    final firstBusLatLng =
        LatLng(firstBusStop.latitud, firstBusStop.longitud);
    final lastBusLatLng =
        LatLng(lastBusStop.latitud, lastBusStop.longitud);

    final startRoute = await _fetchWalkingRoute(inicio, firstBusLatLng);
    final endRoute = await _fetchWalkingRoute(lastBusLatLng, fin);

    setState(() {
      _walkFromInicioPolyline = Polyline(
        points: startRoute ?? [inicio, firstBusLatLng],
        strokeWidth: 4,
        color: Colors.red,
      );

      _walkToFinPolyline = Polyline(
        points: endRoute ?? [lastBusLatLng, fin],
        strokeWidth: 4,
        color: Colors.green,
      );
    });
  }

  List<Polyline> _buildRoutePolylines(RutaPlanificada ruta) {
    final puntos = ruta.puntos;
    if (puntos.length < 2) return [];

    if (ruta.lineas.isEmpty) {
      return [];
    }

    int startIndex = 0;
    int endIndex = puntos.length - 1;

    if (puntos.first.descripcion == 'Origen') {
      startIndex = 1;
    }
    if (puntos.last.descripcion == 'Destino') {
      endIndex = puntos.length - 2;
    }

    if (endIndex - startIndex < 1) {
      return [];
    }

    final busPoints = puntos.sublist(startIndex, endIndex + 1);
    if (busPoints.length < 2) return [];

    final palette = <Color>[
      AppColors.slateBlue,
      Colors.teal,
      Colors.deepOrange,
      Colors.purple,
    ];

    final Map<String, Color> lineColors = {};

    String currentLineCode =
        ruta.lineas.isNotEmpty ? ruta.lineas.first.codigo : 'RUTA';

    List<LatLng> currentSegment = [
      LatLng(busPoints.first.latitud, busPoints.first.longitud),
    ];

    final polylines = <Polyline>[];

    for (var i = 1; i < busPoints.length; i++) {
      final prev = busPoints[i - 1];
      final curr = busPoints[i];

      final transferTo = prev.lineaTrasbordo;
      final hasTransfer = transferTo != null &&
          transferTo.isNotEmpty &&
          transferTo != currentLineCode;

      if (hasTransfer) {
        if (currentSegment.length > 1) {
          polylines.add(
            Polyline(
              points: List.of(currentSegment),
              strokeWidth: 6,
              color: _colorForLine(currentLineCode, lineColors, palette),
            ),
          );
        }

        currentLineCode = transferTo!;
        currentSegment = [
          LatLng(prev.latitud, prev.longitud),
        ];
      }

      currentSegment.add(LatLng(curr.latitud, curr.longitud));
    }

    if (currentSegment.length > 1) {
      polylines.add(
        Polyline(
          points: List.of(currentSegment),
          strokeWidth: 6,
          color: _colorForLine(currentLineCode, lineColors, palette),
        ),
      );
    }

    return polylines;
  }

  Marker _buildColoredMarker(LatLng point, Color color, String label) {
    return Marker(
      point: point,
      width: 50,
      height: 50,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 8,
              offset: Offset(0, 3),
            )
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inicio = _inicio;
    final fin = _fin;
    final ruta = _ruta;

    final markers = <Marker>[];

    if (inicio != null) {
      markers.add(
        _buildColoredMarker(inicio, Colors.green, 'A'),
      );
    }
    if (fin != null) {
      markers.add(
        _buildColoredMarker(fin, Colors.red, 'B'),
      );
    }

    final polylines = <Polyline>[];

    // Línea punteada solo si no hay ruta calculada
    if (_dottedLinePolyline != null && ruta == null) {
      polylines.add(_dottedLinePolyline!);
    }

    if (ruta != null) {
      polylines.addAll(_buildRoutePolylines(ruta));

      if (_walkFromInicioPolyline != null) {
        polylines.add(_walkFromInicioPolyline!);
      }
      if (_walkToFinPolyline != null) {
        polylines.add(_walkToFinPolyline!);
      }
    }

    final initialCenter =
        inicio ?? fin ?? LatLng(-17.783000, -63.182000);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calcular Ruta'),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: initialCenter,
              initialZoom: 14,
              minZoom: 10,
              maxZoom: 18,
              onTap: _onMapTap,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.routes_app',
              ),
              if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
              if (markers.isNotEmpty) MarkerLayer(markers: markers),
            ],
          ),

          // Instrucciones en la parte superior
          if (inicio == null || fin == null)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.touch_app,
                      color: _selectingInicio ? Colors.green : Colors.red,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _selectingInicio
                            ? 'Toca el mapa para marcar el punto de INICIO (A)'
                            : 'Toca el mapa para marcar el punto de DESTINO (B)',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Botón de calcular ruta (estilo WhatsApp)
          if (inicio != null && fin != null && ruta == null && !_loadingRuta)
            Positioned(
              bottom: 24,
              left: 16,
              right: 16,
              child: ElevatedButton(
                onPressed: _buscarRuta,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 8,
                ),
                child: const Text(
                  'CALCULAR RUTA',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),

          // Loading indicator
          if (_loadingRuta)
            Positioned(
              bottom: 24,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(width: 16),
                    Text('Calculando ruta...'),
                  ],
                ),
              ),
            ),

          // Card de información de ruta
          if (ruta != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildRutaCard(context, ruta),
            ),

          // Error message
          if (_error != null)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRutaCard(BuildContext context, RutaPlanificada ruta) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.slateBlue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Image.asset(
                        'assets/images/bus.png',
                        width: 32,
                        height: 32,
                        fit: BoxFit.contain,
                        color: AppColors.slateBlue,
                        colorBlendMode: BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ruta 1',
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.access_time,
                                size: 16,
                                color: AppColors.darkGrey,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${ruta.tiempoTotal.toStringAsFixed(0)} min',
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 16),
                              const Icon(
                                Icons.straighten,
                                size: 16,
                                color: AppColors.darkGrey,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${ruta.distanciaTotal.toStringAsFixed(2)} km',
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Líneas involucradas
                if (ruta.lineas.isNotEmpty) ...[
                  Text(
                    'Líneas: ${ruta.lineas.map((l) => l.codigo).join(' → ')}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.darkGrey.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Botón para ver detalle
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => DetalleRutaScreen(ruta: ruta),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.slateBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Ver detalles de la ruta',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
