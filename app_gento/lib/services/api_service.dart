import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/producto.dart'; 
import '../models/cliente.dart';
import '../models/item_carrito.dart';
import '../models/usuario.dart';
import '../models/venta_historial.dart';
import '../models/reporte_vendedor.dart';

class ApiService {
  // La IP mágica para el emulador
  static const String baseUrl = 'http://10.0.2.2:8000';

  // Función que va a Python, busca los productos y los devuelve como una lista de objetos
  Future<List<Producto>> getProductos() async {
    final url = Uri.parse('$baseUrl/productos/');
    
    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        // Decodificamos el JSON
        List<dynamic> jsonResponse = json.decode(response.body);
        // Transformamos cada pedacito de JSON en un objeto Producto
        return jsonResponse.map((item) => Producto.fromJson(item)).toList();
      } else {
        throw Exception('Error al cargar los productos. Código: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de conexión con el servidor: $e');
    }
  }

  // Función para enviar un producto nuevo a Python
  Future<void> crearProducto(String nombre, String sku, double precioCosto, double precioVenta, int stock) async {
    final url = Uri.parse('$baseUrl/productos/'); // Usamos la misma ruta
    
    try {
      final response = await http.post(
        url,
        // Le avisamos a Python que le mandamos un JSON
        headers: {'Content-Type': 'application/json'}, 
        body: json.encode({
          'nombre': nombre,
          'codigo_sku': sku,
          'precio_costo': precioCosto,
          'precio_venta': precioVenta,
          'stock_actual': stock,
          'activo': true // Por defecto lo creamos activo
        }),
      );

      // 200 (OK) o 201 (Created) significan éxito
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Falló el servidor al crear. Código: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de red al intentar crear el producto: $e');
    }
  }

  // Función para modificar un producto existente (PUT)
  Future<void> actualizarProducto(String id, String nombre, String sku, double precioCosto, double precioVenta, int stock) async {
    final url = Uri.parse('$baseUrl/productos/$id');
    try {
      final response = await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'nombre': nombre,
          'codigo_sku': sku,
          'precio_costo': precioCosto,
          'precio_venta': precioVenta,
          'stock_actual': stock,
          'activo': true
        }),
      );
      if (response.statusCode != 200) throw Exception('Error al actualizar: ${response.statusCode}');
    } catch (e) {
      throw Exception('Error de red: $e');
    }
  }

  // Función para eliminar un producto (DELETE)
  Future<void> eliminarProducto(String id) async {
    final url = Uri.parse('$baseUrl/productos/$id');
    try {
      final response = await http.delete(url);
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Error al eliminar: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de red: $e');
    }
  }

  // --- MÓDULO DE CLIENTES ---
  
  Future<List<Cliente>> getClientes() async {
    final url = Uri.parse('$baseUrl/clientes/'); // Apuntamos a la ruta de clientes
    
    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        List<dynamic> jsonResponse = json.decode(response.body);
        return jsonResponse.map((item) => Cliente.fromJson(item)).toList();
      } else {
        throw Exception('Error al cargar clientes. Código: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de conexión: $e');
    }
  }

  // Función para crear cliente (POST)
  Future<void> crearCliente(String nombre, String documento, String direccion, double saldo) async {
    final url = Uri.parse('$baseUrl/clientes/');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'nombre_completo': nombre,
          'documento': documento,
          'direccion': direccion,
          'saldo_actual': saldo,
        }),
      );
      if (response.statusCode != 200 && response.statusCode != 201) throw Exception('Error al crear: ${response.statusCode}');
    } catch (e) {
      throw Exception('Error de red: $e');
    }
  }

  // Función para actualizar cliente (PUT)
  Future<void> actualizarCliente(String id, String nombre, String documento, String direccion, double saldo) async {
    final url = Uri.parse('$baseUrl/clientes/$id');
    try {
      final response = await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'nombre_completo': nombre,
          'documento': documento,
          'direccion': direccion,
          'saldo_actual': saldo,
        }),
      );
      if (response.statusCode != 200) throw Exception('Error al actualizar: ${response.statusCode}');
    } catch (e) {
      throw Exception('Error de red: $e');
    }
  }

  // Función para eliminar cliente (DELETE)
  Future<void> eliminarCliente(String id) async {
    final url = Uri.parse('$baseUrl/clientes/$id');
    try {
      final response = await http.delete(url);
      if (response.statusCode != 200 && response.statusCode != 204) throw Exception('Error al eliminar: ${response.statusCode}');
    } catch (e) {
      throw Exception('Error de red: $e');
    }
  }

  // --- MÓDULO DE VENTAS ---
  
  // Devuelve un String que va a ser el ID de la venta generada (para pedir el PDF después)
Future<String> registrarVenta(String clienteId, String usuarioId, List<ItemCarrito> carrito, String? observacion) async {
  final url = Uri.parse('$baseUrl/ventas/');

  // 1. Transformamos nuestra lista de objetos Dart al formato que espera Python
  final listaItemsJson = carrito.map((item) => {
    'producto_id': item.producto.id,
    'cantidad': item.cantidad,
    'precio_unitario': item.precioFinal, // <-- NUEVO: Enviamos el precio negociado
  }).toList();

  try {
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      // 2. Armamos el paquete maestro
      body: json.encode({
        'cliente_id': clienteId,
        'usuario_id': usuarioId,
        'detalles': listaItemsJson, // <-- OJO: Cambiamos 'items' por 'detalles' para coincidir con Python
        'observacion': observacion, // <-- NUEVO: Enviamos la nota logística
      }),
    );

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Si todo salió bien, Python nos devuelve la venta creada. 
        // Extraemos el ID y lo devolvemos.
        final jsonResponse = json.decode(response.body);
        return jsonResponse['id']; 
      } else {
        throw Exception('Falló la venta. Código: ${response.statusCode} | Detalle: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error de red al registrar venta: $e');
    }
  }

  // --- MÓDULO DE SEGURIDAD / LOGIN ---
  
  Future<Usuario> login(String username, String password) async {
    final url = Uri.parse('$baseUrl/login');
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'username': username,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        // Si las credenciales son correctas, convertimos la respuesta en nuestro objeto Usuario
        final jsonResponse = json.decode(response.body);
        return Usuario.fromJson(jsonResponse);
      } else if (response.statusCode == 401 || response.statusCode == 404) {
        throw Exception('Usuario o contraseña incorrectos');
      } else if (response.statusCode == 403) {
        throw Exception('El usuario está desactivado');
      } else {
        throw Exception('Error en el servidor: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de red al intentar iniciar sesión: $e');
    }
  }

  // --- HISTORIAL DE VENTAS POR CLIENTE ---
  Future<List<VentaHistorial>> getVentasCliente(String clienteId) async {
    final url = Uri.parse('$baseUrl/clientes/$clienteId/ventas');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List<dynamic> datos = json.decode(response.body);
        return datos.map((json) => VentaHistorial.fromJson(json)).toList();
      } else {
        throw Exception('Error al cargar historial: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de red: $e');
    }
  }

  // --- REPORTES (ADMIN) ---
  Future<List<ReporteVendedor>> getReportesVendedores() async {
    final url = Uri.parse('$baseUrl/reportes/vendedores');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List<dynamic> datos = json.decode(response.body);
        return datos.map((json) => ReporteVendedor.fromJson(json)).toList();
      } else {
        throw Exception('Error al cargar reportes: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error de red: $e');
    }
  }
}