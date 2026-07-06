class Producto {
  final String id;
  final String codigoSku;
  final String nombre;
  final double precioVenta;
  final int stockActual;

  Producto({
    required this.id,
    required this.codigoSku,
    required this.nombre,
    required this.precioVenta,
    required this.stockActual,
  });

  // Esta "fábrica" agarra el JSON de Python y lo transforma en un objeto Producto de Flutter
  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      id: json['id'],
      codigoSku: json['codigo_sku'],
      nombre: json['nombre'],
      // Lo forzamos a double por si Python nos manda un número entero (ej: 45000)
      precioVenta: double.parse(json['precio_venta'].toString()),
      stockActual: json['stock_actual'],
    );
  }
}