import 'package:flutter/material.dart';
import '../models/usuario.dart';
import 'pantalla_productos.dart';
import 'pantalla_clientes.dart';
import 'pantalla_ventas.dart';
import 'pantalla_reportes.dart';
import 'pantalla_login.dart'; // Importamos el login para poder retornar ahí

class PantallaPrincipal extends StatefulWidget {
  final Usuario usuarioLogueado;

  const PantallaPrincipal({super.key, required this.usuarioLogueado});

  @override
  State<PantallaPrincipal> createState() => _PantallaPrincipalState();
}

class _PantallaPrincipalState extends State<PantallaPrincipal> {
  int _indiceActual = 0;
  
  late List<Widget> _pantallas;
  late List<BottomNavigationBarItem> _botonesMenu;

  @override
  void initState() {
    super.initState();
    _configurarPermisos();
  }

  void _configurarPermisos() {
    if (widget.usuarioLogueado.rol == 'ADMIN') {
      _pantallas = [
        const PantallaProductos(),
        const PantallaClientes(),
        const PantallaVentas(),
        const PantallaReportes(),
      ];
      _botonesMenu = const [
        BottomNavigationBarItem(icon: Icon(Icons.inventory), label: 'Inventario'),
        BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Clientes'),
        BottomNavigationBarItem(icon: Icon(Icons.point_of_sale), label: 'Ventas'),
        BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Reportes'),
      ];
    } else {
      _pantallas = [
        const PantallaProductos(),
        const PantallaVentas(),
      ];
      _botonesMenu = const [
        BottomNavigationBarItem(icon: Icon(Icons.inventory), label: 'Inventario'),
        BottomNavigationBarItem(icon: Icon(Icons.point_of_sale), label: 'Ventas'),
      ];
    }
  }

  // LÓGICA DE SEGURIDAD: Diálogo para confirmar el cierre de sesión
  void _mostrarDialogoCerrarSesion(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar Sesión'),
        content: Text('¿Seguro que querés salir, ${widget.usuarioLogueado.username}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCELAR', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx); // Cerramos el cartel
              
              // CRUCIAL PARA SEGURIDAD: Volvemos al Login borrando TODAS las pantallas previas
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const PantallaLogin()),
                (route) => false, // Al devolver false, destruye la pila de navegación
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            child: const Text('CERRAR SESIÓN'),
          ),
        ],
      ),
    );
  }

  // Función auxiliar para mantener los colores originales que te gustaban de cada sección
  Color _obtenerColorDinamico() {
    if (widget.usuarioLogueado.rol == 'ADMIN') {
      final colores = [Colors.blueAccent, Colors.blueAccent, Colors.blueAccent, Colors.blueAccent];
      return colores[_indiceActual];
    } else {
      final colores = [Colors.blueAccent, Colors.blueAccent];
      return colores[_indiceActual];
    }
  }

  // Función auxiliar para mantener los títulos ordenados según la pestaña activa
  String _obtenerTituloDinamico() {
    if (widget.usuarioLogueado.rol == 'ADMIN') {
      final titulos = ['Stock Gento SRL', 'Clientes', 'Punto de Venta', 'Reportes'];
      return titulos[_indiceActual];
    } else {
      final titulos = ['Stock Gento SRL', 'Punto de Venta'];
      return titulos[_indiceActual];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Creamos el AppBar maestro aquí arriba
      appBar: AppBar(
        title: Text(_obtenerTituloDinamico()),
        backgroundColor: _obtenerColorDinamico(),
        foregroundColor: Colors.white,
        actions: [
          // Mostramos el nombre del usuario al lado del botón por estética
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Chip(
              label: Text(widget.usuarioLogueado.username, style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold)),
              backgroundColor: Colors.white,
              padding: EdgeInsets.zero,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar Sesión',
            onPressed: () => _mostrarDialogoCerrarSesion(context),
          ),
        ],
      ),
      body: _pantallas[_indiceActual],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _indiceActual,
        onTap: (index) {
          setState(() {
            _indiceActual = index;
          });
        },
        items: _botonesMenu,
        selectedItemColor: Colors.blueAccent,
        unselectedItemColor: Colors.grey,
      ),
    );
  }
}