class LineaTrayecto {
  final String codigo;
  final String nombre;
  final int sentido;

  LineaTrayecto({
    required this.codigo,
    required this.nombre,
    required this.sentido,
  });

  factory LineaTrayecto.fromJson(Map<String, dynamic> json) {
    return LineaTrayecto(
      codigo: json['codigo'] as String,
      nombre: (json['nombre'] ?? '') as String,
      sentido: json['sentido'] as int,
    );
  }
}

class PuntoRutaPlanificada {
  final int orden;
  final double latitud;
  final double longitud;
  final String descripcion;
  final double distanciaTramo;
  final double distanciaAcumulada;
  final double tiempoTramo;
  final double tiempoAcumulado;
  final String? lineaTrasbordo; // código de la línea a la que se transborda o null

  PuntoRutaPlanificada({
    required this.orden,
    required this.latitud,
    required this.longitud,
    required this.descripcion,
    required this.distanciaTramo,
    required this.distanciaAcumulada,
    required this.tiempoTramo,
    required this.tiempoAcumulado,
    required this.lineaTrasbordo,
  });

  factory PuntoRutaPlanificada.fromJson(Map<String, dynamic> json) {
    double _parseDouble(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0;
    }

    return PuntoRutaPlanificada(
      orden: json['orden'] as int,
      latitud: _parseDouble(json['latitud']),
      longitud: _parseDouble(json['longitud']),
      descripcion: (json['descripcion'] ?? '') as String,
      distanciaTramo: _parseDouble(json['distancia_tramo']),
      distanciaAcumulada: _parseDouble(json['distancia_acumulada']),
      tiempoTramo: _parseDouble(json['tiempo_tramo']),
      tiempoAcumulado: _parseDouble(json['tiempo_acumulado']),
      lineaTrasbordo: json['linea_trasbordo'] as String?,
    );
  }
}

class RutaPlanificada {
  final List<LineaTrayecto> lineas;
  final String descripcionRuta;
  final double distanciaTotal;
  final double tiempoTotal;
  final List<PuntoRutaPlanificada> puntos;

  RutaPlanificada({
    required this.lineas,
    required this.descripcionRuta,
    required this.distanciaTotal,
    required this.tiempoTotal,
    required this.puntos,
  });

  factory RutaPlanificada.fromJson(Map<String, dynamic> json) {
    double _parseDouble(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0;
    }

    final lineasJson = (json['lineas'] as List<dynamic>? ?? []);
    final puntosJson = (json['puntos'] as List<dynamic>? ?? []);

    return RutaPlanificada(
      lineas: lineasJson
          .map((e) => LineaTrayecto.fromJson(e as Map<String, dynamic>))
          .toList(),
      descripcionRuta: json['descripcion_ruta'] ?? '',
      distanciaTotal: _parseDouble(json['distancia_total']),
      tiempoTotal: _parseDouble(json['tiempo_total']),
      puntos: puntosJson
          .map(
              (e) => PuntoRutaPlanificada.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
