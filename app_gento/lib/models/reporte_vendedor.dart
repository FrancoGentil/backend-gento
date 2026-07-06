class ReporteVendedor {
  final String usuarioId;
  final String username;
  final int cantidadVentas;
  final double totalRecaudado;

  ReporteVendedor({
    required this.usuarioId,
    required this.username,
    required this.cantidadVentas,
    required this.totalRecaudado,
  });

  factory ReporteVendedor.fromJson(Map<String, dynamic> json) {
    return ReporteVendedor(
      usuarioId: json['usuario_id'],
      username: json['username'],
      cantidadVentas: json['cantidad_ventas'] ?? 0,
      // Manejamos el double por si Python manda un entero como '0'
      totalRecaudado: double.parse(json['total_recaudado'].toString()), 
    );
  }
}