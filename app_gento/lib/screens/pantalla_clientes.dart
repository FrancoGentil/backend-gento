import 'package:flutter/material.dart';
import '../models/cliente.dart';
import '../services/api_service.dart';
import 'pantalla_crear_cliente.dart';

class PantallaClientes extends StatefulWidget {
  const PantallaClientes({super.key});

  @override
  State<PantallaClientes> createState() => _PantallaClientesState();
}

class _PantallaClientesState extends State<PantallaClientes> {
  final ApiService _apiService = ApiService();
  late Future<List<Cliente>> _futureClientes;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  void _cargarDatos() {
    setState(() {
      _futureClientes = _apiService.getClientes();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<Cliente>>(
        future: _futureClientes,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No hay clientes registrados.'));
          }

          final clientes = snapshot.data!;

          return ListView.builder(
            itemCount: clientes.length,
            itemBuilder: (context, index) {
              final c = clientes[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.indigoAccent,
                    child: Icon(Icons.business, color: Colors.white), // Ícono de empresa
                  ),
                  title: Text(c.nombreCompleto, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Doc: ${c.documento}\nDir: ${c.direccion}'),
                  isThreeLine: true, // Le decimos que el subtítulo ocupa más espacio
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Saldo', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      Text(
                        '\$${c.saldoActual}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          // Si el saldo es mayor a 0 (deuda), en rojo. Si no, verde.
                          color: c.saldoActual > 0 ? Colors.redAccent : Colors.green,
                        ),
                      ),
                    ],
                  ),
                  onTap: () async {
                    final resultado = await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => PantallaCrearCliente(clienteEditar: c)),
                    );
                    if (resultado == true) _cargarDatos();
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final resultado = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const PantallaCrearCliente()),
          );
          if (resultado == true) _cargarDatos();
        },
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        child: const Icon(Icons.person_add),
      ),
    );
  }
}