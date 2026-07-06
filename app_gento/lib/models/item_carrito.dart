import 'producto.dart'; // Importamos tu modelo de producto

class ItemCarrito {
  final Producto producto;
  int cantidad;
  double precioFinal; // Ahora el precio es variable

  ItemCarrito({required this.producto, required this.cantidad, required this.precioFinal});

  double get subtotal => cantidad * precioFinal;
}