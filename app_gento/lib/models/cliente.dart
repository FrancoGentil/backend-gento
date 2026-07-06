class Cliente {
  final String id;
  final String nombreCompleto;
  final String documento;
  final String direccion;
  final double saldoActual;

  Cliente({
    required this.id,
    required this.nombreCompleto,
    required this.documento,
    required this.direccion,
    required this.saldoActual,
  });

  factory Cliente.fromJson(Map<String, dynamic> json) {
    return Cliente(
      id: json['id'],
      // Usamos los nombres exactos de tu base de datos
      nombreCompleto: json['nombre_completo'] ?? '',
      documento: json['documento'] ?? '',
      direccion: json['direccion'] ?? '',
      // Parseamos el saldo asegurándonos de que si es nulo, arranque en 0.0
      saldoActual: json['saldo_actual'] != null 
          ? double.parse(json['saldo_actual'].toString()) 
          : 0.0,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Cliente && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}