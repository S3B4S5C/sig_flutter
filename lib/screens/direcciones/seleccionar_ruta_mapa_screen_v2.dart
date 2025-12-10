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

  List<RutaPlanificada> _rutasDisponibles = [];
  int? _rutaSeleccionadaIndex;
  bool _loadingRuta = false;
  String? _error;

  Polyline? _dottedLinePolyline;
  
  // Mapa para guardar polylines de caminata por cada ruta
  Map<int, Polyline> _walkFromInicioPolylines = {};
  Map<int, Polyline> _walkToFinPolylines = {};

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

      // Limpiar rutas anteriores
      _rutasDisponibles = [];
      _rutaSeleccionadaIndex = null;
      _walkFromInicioPolylines = {};
      _walkToFinPolylines = {};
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
      _rutasDisponibles = [];
      _rutaSeleccionadaIndex = null;
      _walkFromInicioPolylines = {};
      _walkToFinPolylines = {};
      _dottedLinePolyline = null; // Ocultar línea punteada
    });

    try {
      final rutas = await _api.planificarRuta(
        inicioLat: inicio.latitude,
        inicioLon: inicio.longitude,
        finLat: fin.latitude,
        finLon: fin.longitude,
      );
      
      if (rutas.isEmpty) {
        setState(() {
          _error = 'No se encontraron rutas';
        });
        return;
      }

      // Guardar todas las rutas y construir polylines para cada una
      setState(() {
        _rutasDisponibles = rutas;
        _rutaSeleccionadaIndex = 0; // Seleccionar la primera por defecto
      });

      // Construir polylines de caminata para todas las rutas
      for (int i = 0; i < rutas.length; i++) {
        await _buildWalkingPolylinesForRuta(rutas[i], i);
      }

      if (rutas.first.puntos.isNotEmpty) {
        final first = rutas.first.puntos.first;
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

  Future<RutaPlanificada?> _mostrarOpcionesRutas(
    BuildContext context,
    List<RutaPlanificada> rutas,
  ) async {
    return showModalBottomSheet<RutaPlanificada>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '${rutas.length} ${rutas.length == 1 ? 'ruta disponible' : 'rutas disponibles'}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Selecciona la ruta que prefieras',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: rutas.length,
                    itemBuilder: (context, index) {
                      final ruta = rutas[index];
                      final esRapida = index == 0;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: esRapida
                              ? BorderSide(
                                  color: AppColors.slateBlue,
                                  width: 2,
                                )
                              : BorderSide.none,
                        ),
                        child: InkWell(
                          onTap: () => Navigator.pop(context, ruta),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (esRapida) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.slateBlue,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: const Text(
                                          'MÁS RÁPIDA',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    Expanded(
                                      child: Text(
                                        'Opción ${index + 1}',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.access_time,
                                      size: 20,
                                      color: AppColors.slateBlue,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${ruta.tiempoTotal.toStringAsFixed(0)} min',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    Icon(
                                      Icons.straighten,
                                      size: 20,
                                      color: Colors.green,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${ruta.distanciaTotal.toStringAsFixed(2)} km',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                if (ruta.lineas.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: ruta.lineas.map((linea) {
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.softYellow,
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.directions_bus,
                                              size: 16,
                                              color: AppColors.darkGrey,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              linea.codigo,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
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
    // Método legacy, ya no se usa
  }

  Future<void> _buildWalkingPolylinesForRuta(RutaPlanificada ruta, int rutaIndex) async {
    final inicio = _inicio;
    final fin = _fin;
    if (inicio == null || fin == null) return;

    final puntos = ruta.puntos;
    if (puntos.length < 2) return;

    if (ruta.lineas.isEmpty) {
      final routePoints = await _fetchWalkingRoute(inicio, fin);
      setState(() {
        _walkFromInicioPolylines[rutaIndex] = Polyline(
          points: routePoints ?? [inicio, fin],
          strokeWidth: 4,
          color: Colors.green.withOpacity(0.8),
        );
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
      _walkFromInicioPolylines[rutaIndex] = Polyline(
        points: startRoute ?? [inicio, firstBusLatLng],
        strokeWidth: 4,
        color: Colors.green.withOpacity(0.8),
      );

      _walkToFinPolylines[rutaIndex] = Polyline(
        points: endRoute ?? [lastBusLatLng, fin],
        strokeWidth: 4,
        color: Colors.green.withOpacity(0.8),
      );
    });
  }

  Color _getColorForRutaIndex(int index) {
    final colors = [
      Colors.blue,
      Colors.purple,
      Colors.orange,
    ];
    return colors[index % colors.length];
  }

  Color _getColorForLinea(String codigoLinea) {
    // Paleta de colores para diferentes líneas de bus
    final colors = [
      Colors.blue,
      Colors.red,
      Colors.purple,
      Colors.orange,
      Colors.teal,
      Colors.pink,
      Colors.indigo,
      Colors.amber,
      Colors.cyan,
      Colors.deepOrange,
    ];
    // Usar hash del código para asignar color consistente
    final hash = codigoLinea.hashCode.abs();
    return colors[hash % colors.length];
  }

  List<Polyline> _buildRoutePolylines(RutaPlanificada ruta) {
    // Método legacy, ya no se usa
    return [];
  }

  List<Polyline> _buildRoutePolylinesForRuta(RutaPlanificada ruta, int rutaIndex, bool esSeleccionada) {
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

    final opacity = esSeleccionada ? 1.0 : 0.4;
    final strokeWidth = esSeleccionada ? 6.0 : 4.0;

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
          // Usar color específico para cada línea
          final lineColor = _getColorForLinea(currentLineCode);
          polylines.add(
            Polyline(
              points: List.of(currentSegment),
              strokeWidth: strokeWidth,
              color: lineColor.withOpacity(opacity),
            ),
          );
        }

        currentLineCode = transferTo;
        currentSegment = [
          LatLng(prev.latitud, prev.longitud),
        ];
      }

      currentSegment.add(LatLng(curr.latitud, curr.longitud));
    }

    if (currentSegment.length > 1) {
      // Usar color específico para la última línea
      final lineColor = _getColorForLinea(currentLineCode);
      polylines.add(
        Polyline(
          points: List.of(currentSegment),
          strokeWidth: strokeWidth,
          color: lineColor.withOpacity(opacity),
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

  Marker _buildTransferMarker(LatLng point, String lineCode) {
    return Marker(
      point: point,
      width: 40,
      height: 40,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.orange,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 6,
              offset: Offset(0, 2),
            )
          ],
        ),
        child: const Center(
          child: Icon(
            Icons.swap_horiz,
            color: Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }

  List<Marker> _buildTransferMarkersForRuta(RutaPlanificada ruta) {
    final markers = <Marker>[];
    final puntos = ruta.puntos;

    int startIndex = 0;
    int endIndex = puntos.length - 1;

    if (puntos.first.descripcion == 'Origen') {
      startIndex = 1;
    }
    if (puntos.last.descripcion == 'Destino') {
      endIndex = puntos.length - 2;
    }

    if (endIndex - startIndex < 1) return markers;

    final busPoints = puntos.sublist(startIndex, endIndex + 1);

    for (var i = 0; i < busPoints.length; i++) {
      final punto = busPoints[i];
      if (punto.lineaTrasbordo != null && punto.lineaTrasbordo!.isNotEmpty) {
        markers.add(_buildTransferMarker(
          LatLng(punto.latitud, punto.longitud),
          punto.lineaTrasbordo!,
        ));
      }
    }

    return markers;
  }

  @override
  Widget build(BuildContext context) {
    final inicio = _inicio;
    final fin = _fin;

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

    // Línea punteada solo si no hay rutas calculadas
    if (_dottedLinePolyline != null && _rutasDisponibles.isEmpty) {
      polylines.add(_dottedLinePolyline!);
    }

    // Dibujar solo la ruta seleccionada
    if (_rutaSeleccionadaIndex != null && _rutasDisponibles.isNotEmpty) {
      final i = _rutaSeleccionadaIndex!;
      final ruta = _rutasDisponibles[i];
      
      // Polylines de la ruta seleccionada (siempre con opacidad completa)
      polylines.addAll(_buildRoutePolylinesForRuta(ruta, i, true));

      // Marcadores de transbordo
      markers.addAll(_buildTransferMarkersForRuta(ruta));

      // Polylines de caminata
      if (_walkFromInicioPolylines[i] != null) {
        polylines.add(_walkFromInicioPolylines[i]!);
      }
      if (_walkToFinPolylines[i] != null) {
        polylines.add(_walkToFinPolylines[i]!);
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
          if (inicio != null && fin != null && _rutasDisponibles.isEmpty && !_loadingRuta)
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

          // Selector de rutas disponibles
          if (_rutasDisponibles.isNotEmpty)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildRutasSelectorCard(context),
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

  Widget _buildRutasSelectorCard(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(
        maxHeight: 350, // Altura máxima para que el botón sea visible
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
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
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_rutasDisponibles.length} ${_rutasDisponibles.length == 1 ? 'ruta disponible' : 'rutas disponibles'}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 140,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _rutasDisponibles.length,
                    itemBuilder: (context, index) {
                      final ruta = _rutasDisponibles[index];
                      final esSeleccionada = _rutaSeleccionadaIndex == index;
                      final esRapida = index == 0;
                      final colorRuta = _getColorForRutaIndex(index);
                      
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _rutaSeleccionadaIndex = index;
                          });
                        },
                        child: Container(
                          width: 160,
                          margin: const EdgeInsets.only(right: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: esSeleccionada 
                                ? colorRuta.withOpacity(0.1)
                                : Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: esSeleccionada 
                                  ? colorRuta
                                  : Colors.grey[300]!,
                              width: esSeleccionada ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (esRapida)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.green,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'RÁPIDA',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  const Spacer(),
                                  Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: colorRuta,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Ruta ${index + 1}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.access_time, size: 14, color: Colors.grey[600]),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${ruta.tiempoTotal.toStringAsFixed(0)} min',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.directions_bus, size: 14, color: Colors.grey[600]),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${ruta.lineas.length} ${ruta.lineas.length == 1 ? 'línea' : 'líneas'}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                if (_rutaSeleccionadaIndex != null)
                  ElevatedButton(
                    onPressed: () {
                      final ruta = _rutasDisponibles[_rutaSeleccionadaIndex!];
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DetalleRutaScreen(ruta: ruta),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.slateBlue,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'VER DETALLES',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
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
