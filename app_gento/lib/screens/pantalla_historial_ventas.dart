import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/cliente.dart';
import '../models/venta_historial.dart';
import '../services/api_service.dart';

class PantallaHistorialVentas extends StatefulWidget {
  final Cliente cliente;

  const PantallaHistorialVentas({super.key, required this.cliente});

  @override
  State<PantallaHistorialVentas> createState() =>
      _PantallaHistorialVentasState();
}

class _PantallaHistorialVentasState extends State<PantallaHistorialVentas> {
  final ApiService _apiService = ApiService();
  late Future<List<VentaHistorial>> _futureVentas;

  @override
  void initState() {
    super.initState();
    _futureVentas = _apiService.getVentasCliente(widget.cliente.id);
  }

  Future<void> _abrirPDF(String idVenta) async {
    final url = Uri.parse('http://10.0.2.2:8000/ventas/$idVenta/pdf');
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Error al abrir el PDF')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Historial: ${widget.cliente.nombreCompleto}'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<VentaHistorial>>(
        future: _futureVentas,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text('Este cliente aún no tiene compras.'),
            );
          }

          final ventas = snapshot.data!;

          return ListView.builder(
            itemCount: ventas.length,
            itemBuilder: (context, index) {
              final v = ventas[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.indigo.shade100,
                    child: Text(
                      '#${v.numeroComprobante}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo,
                      ),
                    ),
                  ),
                  title: Text('Estado: ${v.estado}'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total: \$${v.total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      // Si la observación no es nula y no está vacía, la mostramos
                      if (v.observacion != null &&
                          v.observacion!.trim().isNotEmpty) ...[
                        const SizedBox(height: 4), // Un pequeño espacio
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.edit_note,
                              size: 16,
                              color: Colors.blueGrey,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Nota: ${v.observacion}',
                                style: const TextStyle(
                                  color: Colors.blueGrey,
                                  fontStyle: FontStyle.italic,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(
                      Icons.picture_as_pdf,
                      color: Colors.redAccent,
                    ),
                    onPressed: () => _abrirPDF(v.id),
                    tooltip: 'Descargar Factura',
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
