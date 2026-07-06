import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/cliente.dart';
import 'pantalla_historial_ventas.dart';

class PantallaCrearCliente extends StatefulWidget {
  final Cliente? clienteEditar;

  const PantallaCrearCliente({super.key, this.clienteEditar});

  @override
  State<PantallaCrearCliente> createState() => _PantallaCrearClienteState();
}

class _PantallaCrearClienteState extends State<PantallaCrearCliente> {
  final _llaveFormulario = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  bool _estaCargando = false;

  final _nombreCtrl = TextEditingController();
  final _docCtrl = TextEditingController();
  final _dirCtrl = TextEditingController();
  final _saldoCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.clienteEditar != null) {
      final c = widget.clienteEditar!;
      _nombreCtrl.text = c.nombreCompleto;
      _docCtrl.text = c.documento;
      _dirCtrl.text = c.direccion;
      _saldoCtrl.text = c.saldoActual.toString();
    } else {
      _saldoCtrl.text = '0.0'; // Por defecto un cliente nuevo arranca sin deuda
    }
  }

  Future<void> _guardarCliente() async {
    if (!_llaveFormulario.currentState!.validate()) return;
    setState(() => _estaCargando = true);

    try {
      if (widget.clienteEditar == null) {
        await _apiService.crearCliente(
          _nombreCtrl.text, _docCtrl.text, _dirCtrl.text, double.parse(_saldoCtrl.text)
        );
      } else {
        await _apiService.actualizarCliente(
          widget.clienteEditar!.id, _nombreCtrl.text, _docCtrl.text, _dirCtrl.text, double.parse(_saldoCtrl.text)
        );
      }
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
        title: const Text('¿Eliminar cliente?'),
        content: const Text('Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('CANCELAR')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _estaCargando = true);
              try {
                await _apiService.eliminarCliente(widget.clienteEditar!.id);
                if (!context.mounted) return;
                Navigator.pop(context, true);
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
    final esEdicion = widget.clienteEditar != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(esEdicion ? 'Editar Cliente' : 'Nuevo Cliente'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          if (esEdicion) ...[
            IconButton(
              icon: const Icon(Icons.receipt_long),
              tooltip: 'Historial de Ventas',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => PantallaHistorialVentas(cliente: widget.clienteEditar!)),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete), 
              color: Colors.redAccent, 
              onPressed: () => _mostrarDialogoBorrar(context)
            ),
          ]
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _llaveFormulario,
          child: ListView(
            children: [
              TextFormField(controller: _nombreCtrl, decoration: const InputDecoration(labelText: 'Razón Social / Nombre Completo'), validator: (v) => v!.isEmpty ? 'Requerido' : null),
              TextFormField(controller: _docCtrl, decoration: const InputDecoration(labelText: 'CUIT / DNI'), validator: (v) => v!.isEmpty ? 'Requerido' : null),
              TextFormField(controller: _dirCtrl, decoration: const InputDecoration(labelText: 'Dirección (Opcional)')),
              TextFormField(controller: _saldoCtrl, decoration: const InputDecoration(labelText: 'Saldo Inicial'), keyboardType: TextInputType.number),
              const SizedBox(height: 30),
              _estaCargando
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _guardarCliente,
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white),
                      child: Text(esEdicion ? 'ACTUALIZAR DATOS' : 'REGISTRAR CLIENTE'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}