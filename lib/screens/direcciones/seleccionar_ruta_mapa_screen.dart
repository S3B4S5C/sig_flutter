import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../api/api_client.dart';
import '../../models/ruta_planificada.dart';
import '../../theme.dart';

class SeleccionarRutaMapaScreen extends StatefulWidget {
  const SeleccionarRutaMapaScreen({super.key});

  @override
  State<SeleccionarRutaMapaScreen> createState() =>
      _SeleccionarRutaMapaScreenState();
}

class _SeleccionarRutaMapaScreenState extends State<SeleccionarRutaMapaScreen> {
  final ApiClient _api = ApiClient();
  final MapController _mapController = MapController();

  final TextEditingController _inicioController = TextEditingController();
  final TextEditingController _finController = TextEditingController();

  LatLng? _inicio;
  LatLng? _fin;
  bool _selectingInicio = true;

  RutaPlanificada? _ruta;
  bool _loadingRuta = false;
  String? _error;

  Polyline? _walkFromInicioPolyline;
  Polyline? _walkToFinPolyline;

  @override
  void dispose() {
    _inicioController.dispose();
    _finController.dispose();
    super.dispose();
  }

  LatLng? _tryParseLatLon(String input) {
    final parts = input.split(',');
    if (parts.length < 2) return null;
    final lat = double.tryParse(parts[0].trim());
    final lon = double.tryParse(parts[1].trim());
    if (lat == null || lon == null) return null;
    return LatLng(lat, lon);
  }

  void _onInicioChanged(String value) {
    final coord = _tryParseLatLon(value);
    if (coord != null) {
      setState(() {
        _inicio = coord;
      });
    }
  }

  void _onFinChanged(String value) {
    final coord = _tryParseLatLon(value);
    if (coord != null) {
      setState(() {
        _fin = coord;
      });
    }
  }

  void _onMapTap(TapPosition tapPosition, LatLng latLng) {
    setState(() {
      if (_selectingInicio) {
        _inicio = latLng;
        _inicioController.text =
            '${latLng.latitude.toStringAsFixed(6)}, ${latLng.longitude.toStringAsFixed(6)}';
        _selectingInicio = false; // ahora pasamos a seleccionar fin
      } else {
        _fin = latLng;
        _finController.text =
            '${latLng.latitude.toStringAsFixed(6)}, ${latLng.longitude.toStringAsFixed(6)}';
      }
    });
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
      AppColors.darkGrey,
      Colors.teal,
      Colors.deepOrange,
      Colors.purple,
      Colors.brown,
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
              strokeWidth: 5,
              color: _colorForLine(currentLineCode, lineColors, palette)
                  .withOpacity(0.9),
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
          strokeWidth: 5,
          color: _colorForLine(currentLineCode, lineColors, palette)
              .withOpacity(0.9),
        ),
      );
    }

    return polylines;
  }

  Marker _buildColoredMarker(LatLng point, Color color, IconData icon) {
    return Marker(
      point: point,
      width: 40,
      height: 40,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 4,
              offset: Offset(0, 2),
            )
          ],
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: 20,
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
        _buildColoredMarker(inicio, Colors.red, Icons.play_arrow),
      );
    }
    if (fin != null) {
      markers.add(
        _buildColoredMarker(fin, Colors.green, Icons.flag),
      );
    }

    final polylines = <Polyline>[];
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
        inicio ?? fin ?? LatLng(-17.783000, -63.182000); // Santa Cruz aprox.

    return Scaffold(
      appBar: AppBar(
        title: const Text('Seleccionar ruta'),
      ),
      body: Column(
        children: [
          _buildTopInputs(context),
          if (_error != null)
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4),
              child: Text(
                _error!,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              child: FlutterMap(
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
                  if (polylines.isNotEmpty)
                    PolylineLayer(polylines: polylines),
                  if (markers.isNotEmpty) MarkerLayer(markers: markers),
                ],
              ),
            ),
          ),
          if (ruta != null) _buildRutaInfoCard(context, ruta),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: (inicio != null && fin != null && !_loadingRuta)
            ? _buscarRuta
            : null,
        icon: _loadingRuta
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.directions),
        label: const Text('Buscar ruta'),
        backgroundColor: AppColors.slateBlue,
      ),
    );
  }

  Widget _buildTopInputs(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.softYellow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Selecciona inicio y fin moviendo el mapa o escribiendo coordenadas.',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.darkGrey.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _inicioController,
                  decoration: InputDecoration(
                    labelText: 'Inicio (lat, lon)',
                    prefixIcon: const Icon(Icons.play_arrow),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: _selectingInicio
                            ? AppColors.slateBlue
                            : Colors.transparent,
                      ),
                    ),
                  ),
                  onTap: () {
                    setState(() {
                      _selectingInicio = true;
                    });
                  },
                  onChanged: _onInicioChanged,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _finController,
                  decoration: InputDecoration(
                    labelText: 'Fin (lat, lon)',
                    prefixIcon: const Icon(Icons.flag),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: !_selectingInicio
                            ? AppColors.slateBlue
                            : Colors.transparent,
                      ),
                    ),
                  ),
                  onTap: () {
                    setState(() {
                      _selectingInicio = false;
                    });
                  },
                  onChanged: _onFinChanged,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRutaInfoCard(BuildContext context, RutaPlanificada ruta) {
    final textTheme = Theme.of(context).textTheme;
    final lineasText = ruta.lineas.map((l) => l.codigo).toList().join(' → ');

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      color: AppColors.softYellow,
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          leading: const Icon(Icons.alt_route),
          title: Text(
            'Ruta sugerida',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                ruta.descripcionRuta,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                'Líneas: $lineasText',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.darkGrey.withOpacity(0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
