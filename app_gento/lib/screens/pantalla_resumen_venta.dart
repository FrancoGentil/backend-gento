import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/cliente.dart';
import '../models/usuario.dart';
import '../models/item_carrito.dart';
import '../services/api_service.dart';

class PantallaResumenVenta extends StatefulWidget {
  final Cliente cliente;
  final Usuario usuario;
  final List<ItemCarrito> carritoOriginal;

  const PantallaResumenVenta({
    super.key,
    required this.cliente,
    required this.usuario,
    required this.carritoOriginal,
  });

  @override
  State<PantallaResumenVenta> createState() => _PantallaResumenVentaState();
}

class _PantallaResumenVentaState extends State<PantallaResumenVenta> {
  late List<ItemCarrito> _carrito;
  final _observacionCtrl = TextEditingController();
  final _apiService = ApiService();
  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    _carrito = List.from(widget.carritoOriginal);
  }

  double get _totalVenta => _carrito.fold(0, (suma, item) => suma + item.subtotal);

  // Función para editar el precio de un producto específico
  void _editarPrecioManual(BuildContext context, ItemCarrito item) {
    final ctrl = TextEditingController(text: item.precioFinal.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Modificar precio:\n${item.producto.nombre}'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(prefixText: '\$'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('CANCELAR')),
          ElevatedButton(
            onPressed: () {
              final nuevoPrecio = double.tryParse(ctrl.text);
              if (nuevoPrecio != null && nuevoPrecio >= 0) {
                setState(() => item.precioFinal = nuevoPrecio);
              }
              Navigator.pop(ctx);
            },
            child: const Text('APLICAR'),
          )
        ],
      ),
    );
  }

  void _confirmarVentaFinal() async {
    setState(() => _procesando = true);
    try {
      final String observacion = _observacionCtrl.text.trim().isNotEmpty ? _observacionCtrl.text.trim() : "";
      
      final idVentaGenerada = await _apiService.registrarVenta(
        widget.cliente.id,
        widget.usuario.id,
        _carrito,
        observacion,
      );

      if (!mounted) return;
      _mostrarDialogoExito(idVentaGenerada);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      setState(() => _procesando = false);
    }
  }

  void _mostrarDialogoExito(String idVenta) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('¡Venta Exitosa! ✅'),
        content: const Text('La orden y la observación fueron registradas.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx); // Cierra el diálogo
              Navigator.pop(context, true); // Vuelve a la pantalla de ventas limpiando el carrito
            },
            child: const Text('NUEVA VENTA'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('VER PDF'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () async {
              final url = Uri.parse('http://10.0.2.2:8000/ventas/$idVenta/pdf');
              await launchUrl(url, mode: LaunchMode.externalApplication);
            },
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Resumen de Venta'),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Info del Cliente y Observación
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.teal.shade50,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cliente: ${widget.cliente.nombreCompleto}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                TextField(
                  controller: _observacionCtrl,
                  decoration: InputDecoration(
                    labelText: 'Observaciones / Notas de entrega (Interno)',
                    filled: true,
                    fillColor: Colors.white,
                    prefixIcon: const Icon(Icons.note_alt_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),
          
          // Lista de Productos (Con precio editable)
          Expanded(
            child: ListView.builder(
              itemCount: _carrito.length,
              itemBuilder: (context, index) {
                final item = _carrito[index];
                return ListTile(
                  title: Text(item.producto.nombre),
                  subtitle: Text('Cantidad: ${item.cantidad}'),
                  trailing: InkWell(
                    onTap: () => _editarPrecioManual(context, item),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        border: Border.all(color: Colors.orange),
                        borderRadius: BorderRadius.circular(8)
                      ),
                      child: Text('\$${item.precioFinal}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                    ),
                  ),
                );
              },
            ),
          ),

          // Total y Botón Final
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey, width: 0.5)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total:\n\$${_totalVenta.toStringAsFixed(2)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal)),
                _procesando
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15)),
                      onPressed: _confirmarVentaFinal,
                      child: const Text('REGISTRAR VENTA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    )
              ],
            ),
          )
        ],
      ),
    );
  }
}