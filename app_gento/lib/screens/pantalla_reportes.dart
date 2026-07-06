import 'package:flutter/material.dart';
import '../models/reporte_vendedor.dart';
import '../services/api_service.dart';

class PantallaReportes extends StatefulWidget {
  const PantallaReportes({super.key});

  @override
  State<PantallaReportes> createState() => _PantallaReportesState();
}

class _PantallaReportesState extends State<PantallaReportes> {
  final ApiService _apiService = ApiService();
  late Future<List<ReporteVendedor>> _futureReportes;

  @override
  void initState() {
    super.initState();
    _futureReportes = _apiService.getReportesVendedores();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<ReporteVendedor>>(
        future: _futureReportes,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No hay datos registrados aún.'));
          }

          final reportes = snapshot.data!;
          // Ordenamos de mayor a menor recaudación
          reportes.sort((a, b) => b.totalRecaudado.compareTo(a.totalRecaudado));

          return ListView.builder(
            itemCount: reportes.length,
            itemBuilder: (context, index) {
              final r = reportes[index];
              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: CircleAvatar(
                    radius: 25,
                    backgroundColor: Colors.deepPurple.shade100,
                    child: const Icon(Icons.person, color: Colors.deepPurple, size: 30),
                  ),
                  title: Text(
                    r.username.toUpperCase(), 
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)
                  ),
                  subtitle: Text('Operaciones cerradas: ${r.cantidadVentas}'),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Total Generado', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      Text(
                        '\$${r.totalRecaudado.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green),
                      ),
                    ],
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