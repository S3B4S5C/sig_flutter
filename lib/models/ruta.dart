class PuntoRuta {
  final int orden;
  final double latitud;
  final double longitud;
  final String descripcion;

  PuntoRuta({
    required this.orden,
    required this.latitud,
    required this.longitud,
    required this.descripcion,
  });

  factory PuntoRuta.fromJson(Map<String, dynamic> json) {
    return PuntoRuta(
      orden: json['orden'] as int,
      latitud: double.parse(json['latitud'].toString()),
      longitud: double.parse(json['longitud'].toString()),
      descripcion: (json['descripcion'] ?? '') as String,
    );
  }
}

class RutaConPuntos {
  final String lineaCodigo;
  final String lineaNombre;
  final int sentido;
  final List<PuntoRuta> puntos;

  RutaConPuntos({
    required this.lineaCodigo,
    required this.lineaNombre,
    required this.sentido,
    required this.puntos,
  });

  factory RutaConPuntos.fromJson(Map<String, dynamic> json) {
    final puntosJson = (json['puntos'] as List<dynamic>? ?? []);
    return RutaConPuntos(
      lineaCodigo: json['linea_codigo'] ?? '',
      lineaNombre: json['linea_nombre'] ?? '',
      sentido: json['sentido'] ?? 0,
      puntos: puntosJson
          .map((p) => PuntoRuta.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }
}
