import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/cliente.dart';
import '../models/producto.dart';
import '../models/item_carrito.dart';
import 'pantalla_resumen_venta.dart';
import '../models/usuario.dart';

class PantallaVentas extends StatefulWidget {
  const PantallaVentas({super.key});

  @override
  State<PantallaVentas> createState() => _PantallaVentasState();
}

class _PantallaVentasState extends State<PantallaVentas> {
  final ApiService _apiService = ApiService();
  
  bool _cargando = true;
  List<Cliente> _clientes = [];
  List<Producto> _productos = [];
  
  Cliente? _clienteSeleccionado;
  Producto? _productoSeleccionado;
  
  final List<ItemCarrito> _carrito = [];

  @override
  void initState() {
    super.initState();
    _cargarDatosMaestros();
  }

  // Traemos clientes y productos al mismo tiempo para armar los selectores
  Future<void> _cargarDatosMaestros() async {
    try {
      final clientes = await _apiService.getClientes();
      final productos = await _apiService.getProductos();
      // Filtramos solo los productos que tengan stock > 0
      final productosConStock = productos.where((p) => p.stockActual > 0).toList();

      setState(() {
        _clientes = clientes;
        _productos = productosConStock;
        _cargando = false;
      });
    } catch (e) {
      // Le preguntamos a Flutter si la pantalla sigue existiendo. Si no, cortamos acá.
      if (!mounted) return; 
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar datos: $e'))
      );
    }
  }

  void _agregarAlCarrito() {
    if (_productoSeleccionado == null) return;

    setState(() {
      // Eliminamos la lógica de agrupar. 
      // Ahora SIEMPRE agregamos una fila nueva como independiente.
      _carrito.add(ItemCarrito(
        producto: _productoSeleccionado!,
        cantidad: 1,
        precioFinal: _productoSeleccionado!.precioVenta,
      ));
      
      _productoSeleccionado = null; // Limpiamos el selector
    });
  }

  double get _totalVenta {
    return _carrito.fold(0, (suma, item) => suma + item.subtotal);
  }

  void _editarCantidadManual(BuildContext context, int index, ItemCarrito item) {
    // Iniciamos el controlador con la cantidad actual que tiene el producto
    final controlador = TextEditingController(text: item.cantidad.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ingresar cantidad'),
        content: TextField(
          controller: controlador,
          keyboardType: TextInputType.number, // Abre el teclado numérico automáticamente
          autofocus: true, // Pone el cursor directo para empezar a escribir
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx), 
            child: const Text('CANCELAR', style: TextStyle(color: Colors.grey))
          ),
          ElevatedButton(
            onPressed: () {
              // Convertimos el texto a número. Si escriben letras o nada, devolvemos null
              final nuevaCantidad = int.tryParse(controlador.text);
              
              if (nuevaCantidad != null && nuevaCantidad > 0) {
                setState(() {
                  item.cantidad = nuevaCantidad; // Actualizamos el carrito
                });
              } else if (nuevaCantidad == 0) {
                // Opcional: si escriben 0, lo borramos del carrito
                setState(() => _carrito.removeAt(index));
              }
              Navigator.pop(ctx); // Cerramos el cartelito
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, foregroundColor: Colors.white),
            child: const Text('ACEPTAR'),
          )
        ],
      ),
    );
  }

  Future<void> _confirmarVenta() async {
    // 1. Validamos que no esté vacío
    if (_clienteSeleccionado == null || _carrito.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seleccione un cliente y agregue productos'))
      );
      return;
    }

    // 2. Armamos un usuario temporal con el ID de tu admin que estabas usando.
    // (Si en un futuro le pasás el usuario logueado dinámicamente, usás ese).
    final usuarioActual = Usuario(
      id: '550e8400-e29b-41d4-a716-446655440000', 
      username: 'admin_salta', 
      rol: 'ADMIN'
    );

    // 3. Navegamos a la nueva Pantalla de Resumen
    final ventaRealizada = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PantallaResumenVenta(
          cliente: _clienteSeleccionado!,
          usuario: usuarioActual,
          carritoOriginal: _carrito,
        ),
      ),
    );

    // 4. Si la venta se concretó allá y vuelve con un "true", vaciamos este carrito
    if (ventaRealizada == true) {
      setState(() {
        _carrito.clear();
        _clienteSeleccionado = null;
      });
      // Opcional: Recargamos los datos para actualizar el stock visualmente
      _cargarDatosMaestros(); 
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Selector de Cliente
            DropdownButtonFormField<Cliente>(
              decoration: const InputDecoration(labelText: 'Seleccionar Cliente', border: OutlineInputBorder()),
              value: _clienteSeleccionado,
              items: _clientes.map((c) => DropdownMenuItem(value: c, child: Text(c.nombreCompleto))).toList(),
              onChanged: (val) => setState(() => _clienteSeleccionado = val),
            ),
            const SizedBox(height: 15),

            // 2. Selector de Producto y Botón Agregar
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<Producto>(
                    decoration: const InputDecoration(labelText: 'Agregar Producto', border: OutlineInputBorder()),
                    value: _productoSeleccionado,
                    isExpanded: true,
                    items: _productos.map((p) => DropdownMenuItem(value: p, child: Text('${p.nombre} (\$${p.precioVenta})'))).toList(),
                    onChanged: (val) => setState(() => _productoSeleccionado = val),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  icon: const Icon(Icons.add_shopping_cart),
                  onPressed: _agregarAlCarrito,
                  color: Colors.white,
                  style: IconButton.styleFrom(backgroundColor: Colors.blueAccent, padding: const EdgeInsets.all(16)),
                )
              ],
            ),
            const Divider(height: 30, thickness: 2),

            // 3. El Carrito (Lista de items)
            const Text('Detalle del Carrito:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Expanded(
              child: _carrito.isEmpty 
                ? const Center(child: Text('El carrito está vacío', style: TextStyle(color: Colors.grey)))
                : ListView.builder(
                    itemCount: _carrito.length,
                    itemBuilder: (context, index) {
                      final item = _carrito[index];
                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Fila 1: Nombre del producto con espacio de sobra
                              Text(
                                item.producto.nombre, 
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
                              ),
                              const SizedBox(height: 12),
                              // Fila 2: Controles a la izquierda, Totales a la derecha
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  // Controles + y -
                                  Row(
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                                        onPressed: () => setState(() {
                                          if (item.cantidad > 1) {
                                            item.cantidad--;
                                          } else {
                                            _carrito.removeAt(index);
                                          }
                                        }),
                                      ),
                                      // Tu recuadro numérico interactivo
                                      InkWell(
                                        onTap: () => _editarCantidadManual(context, index, item),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                          decoration: BoxDecoration(
                                            border: Border.all(color: Colors.teal.shade200),
                                            borderRadius: BorderRadius.circular(8),
                                            color: Colors.teal.shade50,
                                          ),
                                          child: Text('${item.cantidad}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.teal)),
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.add_circle_outline, color: Colors.green),
                                        onPressed: () => setState(() {
                                          // Validamos que no se pase del stock físico
                                          if (item.cantidad < item.producto.stockActual) {
                                            item.cantidad++;
                                          } else {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text('Stock máximo alcanzado (${item.producto.stockActual} disponibles)'), backgroundColor: Colors.orange)
                                            );
                                          }
                                        }),
                                      ),
                                    ],
                                  ),
                                  // Subtotal ordenado
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text('${item.cantidad} x \$${item.producto.precioVenta}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                      Text('\$${item.subtotal}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.teal)),
                                    ],
                                  )
                                ],
                              )
                            ],
                          ),
                        ),
                      );
                    },
                  ),
            ),

            // 4. Pie de página: Total y Confirmar
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.teal.shade50, borderRadius: BorderRadius.circular(10)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Envolvemos el texto en Expanded y le agregamos un salto de línea (\n)
                  Expanded(
                    child: Text(
                      'Total:\n\$${_totalVenta.toStringAsFixed(2)}', 
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal)
                    ),
                  ),
                  ElevatedButton(
                    onPressed: _confirmarVenta,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                    child: const Text('CONFIRMAR VENTA'),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}