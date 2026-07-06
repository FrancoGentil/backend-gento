import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/producto.dart';

class PantallaCrearProducto extends StatefulWidget {
  final Producto? productoEditar;

  const PantallaCrearProducto({super.key, this.productoEditar});

  @override
  State<PantallaCrearProducto> createState() => _PantallaCrearProductoState();
}

class _PantallaCrearProductoState extends State<PantallaCrearProducto> {
  final _llaveFormulario = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  bool _estaCargando = false;

  final _nombreCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();
  final _costoCtrl = TextEditingController();
  final _ventaCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.productoEditar != null) {
      final p = widget.productoEditar!;
      _nombreCtrl.text = p.nombre;
      _skuCtrl.text = p.codigoSku;
      _costoCtrl.text = (p.precioVenta * 0.6).toStringAsFixed(2);
      _ventaCtrl.text = p.precioVenta.toString();
      _stockCtrl.text = p.stockActual.toString();
    }
  }

  Future<void> _guardarProducto() async {
    if (!_llaveFormulario.currentState!.validate()) return;
    setState(() => _estaCargando = true);

    try {
      if (widget.productoEditar == null) {
        await _apiService.crearProducto(
          _nombreCtrl.text, _skuCtrl.text, double.parse(_costoCtrl.text),
          double.parse(_ventaCtrl.text), int.parse(_stockCtrl.text),
        );
      } else {
        await _apiService.actualizarProducto(
          widget.productoEditar!.id, _nombreCtrl.text, _skuCtrl.text,
          double.parse(_costoCtrl.text), double.parse(_ventaCtrl.text),
          int.parse(_stockCtrl.text),
        );
      }
      
      // Verificación estricta de seguridad requerida por Flutter
      if (!context.mounted) return; 
      Navigator.pop(context, true);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Error: $e')));
    } finally {
      if (mounted) setState(() => _estaCargando = false);
    }
  }

  void _mostrarDialogoBorrar(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar producto?'),
        content: const Text('Esta acción eliminará el componente del inventario permanentemente.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('CANCELAR')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx); // Cierra el cartelito
              setState(() => _estaCargando = true);
              try {
                await _apiService.eliminarProducto(widget.productoEditar!.id);
                
                if (!context.mounted) return;
                Navigator.pop(context, true); // Cierra la pantalla y vuelve a la lista
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
              } finally {
                if (mounted) setState(() => _estaCargando = false);
              }
            },
            child: const Text('ELIMINAR', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final esEdicion = widget.productoEditar != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(esEdicion ? 'Editar Producto' : 'Nuevo Producto'),
        actions: [
          if (esEdicion)
            IconButton(
              icon: const Icon(Icons.delete),
              color: Colors.redAccent,
              onPressed: () => _mostrarDialogoBorrar(context),
            )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _llaveFormulario,
          child: ListView(
            children: [
              TextFormField(controller: _nombreCtrl, decoration: const InputDecoration(labelText: 'Nombre')),
              TextFormField(controller: _skuCtrl, decoration: const InputDecoration(labelText: 'SKU (Ej: HARD-002)')),
              TextFormField(controller: _costoCtrl, decoration: const InputDecoration(labelText: 'Precio de Costo'), keyboardType: TextInputType.number),
              TextFormField(controller: _ventaCtrl, decoration: const InputDecoration(labelText: 'Precio de Venta'), keyboardType: TextInputType.number),
              TextFormField(controller: _stockCtrl, decoration: const InputDecoration(labelText: 'Stock'), keyboardType: TextInputType.number),
              const SizedBox(height: 30),
              _estaCargando
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _guardarProducto,
                      child: Text(esEdicion ? 'ACTUALIZAR DATOS' : 'GUARDAR EN INVENTARIO'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}