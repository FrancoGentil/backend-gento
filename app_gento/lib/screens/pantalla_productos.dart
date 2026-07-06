import 'package:flutter/material.dart';
import '../models/producto.dart';
import '../services/api_service.dart';
import 'pantalla_crear_producto.dart';

class PantallaProductos extends StatefulWidget {
  const PantallaProductos({super.key});

  @override
  State<PantallaProductos> createState() => _PantallaProductosState();
}

class _PantallaProductosState extends State<PantallaProductos> {
  final ApiService _apiService = ApiService();
  late Future<List<Producto>> _futureProductos;

  String _textoBusqueda = '';

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  void _cargarDatos() {
    setState(() {
      _futureProductos = _apiService.getProductos();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<Producto>>(
        future: _futureProductos,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No hay productos en el inventario.'));
          }

          final productos = snapshot.data!;

          // Mantenemos el cálculo del total sobre el inventario completo
          double totalValorStock = productos.fold(0, (suma, p) => suma + (p.precioVenta * p.stockActual));

          // LÓGICA DEL BUSCADOR: Filtramos la lista según lo que haya en _textoBusqueda
          final productosFiltrados = productos.where((p) {
            final nombreCoincide = p.nombre.toLowerCase().contains(_textoBusqueda.toLowerCase());
            final skuCoincide = p.codigoSku.toLowerCase().contains(_textoBusqueda.toLowerCase());
            return nombreCoincide || skuCoincide;
          }).toList();

          return Column(
            children: [
              // --- NUEVO WIDGET: BARRA DE BÚSQUEDA ---
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: TextField(
                  onChanged: (valor) {
                    // Cada vez que se presiona una tecla, actualizamos la pantalla
                    setState(() {
                      _textoBusqueda = valor;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Buscar por nombre o SKU...',
                    prefixIcon: const Icon(Icons.search, color: Colors.blueAccent),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide(color: Colors.blueAccent.shade200),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide(color: Colors.blueAccent.shade200),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: const BorderSide(color: Colors.blueAccent, width: 2),
                    ),
                  ),
                ),
              ),

              // --- LISTA DE PRODUCTOS ---
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    _cargarDatos();
                  },
                  color: Colors.blueAccent,
                  child: ListView.builder(
                    // ¡IMPORTANTE! Ahora usamos productosFiltrados en lugar de productos
                    itemCount: productosFiltrados.length, 
                    itemBuilder: (context, index) {
                      final p = productosFiltrados[index]; // Obtenemos el producto filtrado
                      
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        child: ListTile(
                          leading: const CircleAvatar(backgroundColor: Colors.blueGrey, child: Icon(Icons.inventory, color: Colors.white)),
                          title: Text(p.nombre, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('SKU: ${p.codigoSku} | Stock: ${p.stockActual}'),
                          trailing: Text(
                            '\$${p.precioVenta}',
                            style: const TextStyle(fontSize: 16, color: Colors.green, fontWeight: FontWeight.bold)
                          ),
                          onTap: () async {
                            final resultado = await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => PantallaCrearProducto(productoEditar: p)),
                            );
                            if (resultado == true) _cargarDatos();
                          },
                        ),
                      );
                    },
                  ),
                ),
              ),
              
              // --- PANEL INFERIOR CON EL TOTAL ---
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blueGrey.shade50,
                  border: Border(top: BorderSide(color: Colors.blueGrey.shade200, width: 1)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Valor Total del Stock', style: TextStyle(fontSize: 14, color: Colors.grey, fontWeight: FontWeight.bold)),
                        Text('(Precio de Venta)', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      ],
                    ),
                    Text(
                      '\$${totalValorStock.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blueAccent),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      // ... fin de tu FutureBuilder ...
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 70.0), // <-- Esto empuja el botón hacia arriba
        child: FloatingActionButton(
          onPressed: () async {
            final resultado = await Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const PantallaCrearProducto()),
            );
            if (resultado == true) _cargarDatos();
          },
          backgroundColor: Colors.white, // O el color que le hayas puesto
          child: const Icon(Icons.add),
        ),
      ),
    ); 
  }
}