class Linea {
  final int id;
  final String codigo;
  final String nombre;
  final String colorHex;

  Linea({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.colorHex,
  });

  factory Linea.fromJson(Map<String, dynamic> json) {
    return Linea(
      id: json['id'] as int,
      codigo: json['codigo'] as String,
      nombre: (json['nombre'] ?? '') as String,
      colorHex: (json['color'] ?? '#4A4A4A') as String,
    );
  }
}
