class VentaHistorial {
  final String id;
  final int numeroComprobante;
  final double total;
  final String estado;
  final String? observacion;

  VentaHistorial({
    required this.id,
    required this.numeroComprobante,
    required this.total,
    required this.estado,
    this.observacion,
  });

  factory VentaHistorial.fromJson(Map<String, dynamic> json) {
    return VentaHistorial(
      id: json['id'],
      numeroComprobante: json['numero_comprobante'] ?? 0,
      total: double.parse(json['total'].toString()),
      estado: json['estado'] ?? 'DESCONOCIDO',
      observacion: json['observacion'],
    );
  }
}