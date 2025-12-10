// lib/api/api_client.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/linea.dart';
import '../models/ruta.dart';
import '../models/ruta_planificada.dart'; // 👈 NUEVO

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  // static const String baseUrl = 'http://localhost:8000/api'; // para web/PC
  static const String baseUrl =
      'http://192.168.100.11:8000/api'; // para celular físico

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<List<Linea>> getLineas() async {
    final res = await _client.get(_uri('/lineas/'));
    if (res.statusCode != 200) {
      throw Exception('Error al obtener líneas: ${res.statusCode}');
    }
    final data = jsonDecode(res.body) as List<dynamic>;
    return data.map((e) => Linea.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<RutaConPuntos> getRutaDeLinea({
    required String codigoLinea,
    required int sentido, // 1=ida, 2=vuelta
  }) async {
    final res = await _client.get(
      _uri('/lineas/$codigoLinea/rutas/$sentido/puntos/'),
    );
    if (res.statusCode != 200) {
      throw Exception(
        'Error al obtener ruta de línea $codigoLinea sentido $sentido: '
        '${res.statusCode}',
      );
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return RutaConPuntos.fromJson(data);
  }

  Future<List<RutaPlanificada>> planificarRuta({
    required double inicioLat,
    required double inicioLon,
    required double finLat,
    required double finLon,
  }) async {
    final res = await _client.post(
      _uri('/rutas/planificar/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'inicio': {'lat': inicioLat, 'lon': inicioLon},
        'fin': {'lat': finLat, 'lon': finLon},
      }),
    );
    if (res.statusCode != 200) {
      throw Exception('Error al planificar ruta: ${res.statusCode}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final rutasJson = data['rutas'] as List<dynamic>;
    return rutasJson
        .map((e) => RutaPlanificada.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
