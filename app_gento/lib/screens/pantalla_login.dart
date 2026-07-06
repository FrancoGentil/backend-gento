import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'pantalla_principal.dart';

class PantallaLogin extends StatefulWidget {
  const PantallaLogin({super.key});

  @override
  State<PantallaLogin> createState() => _PantallaLoginState();
}

class _PantallaLoginState extends State<PantallaLogin> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _apiService = ApiService();
  bool _cargando = false;

  void _intentarLogin() async {
    // Validación básica para no mandar campos vacíos al servidor
    if (_userCtrl.text.isEmpty || _passCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Completá todos los campos')));
      return;
    }

    setState(() => _cargando = true);
    
    try {
      // Llamamos a tu backend en Python
      final usuarioLogueado = await _apiService.login(_userCtrl.text, _passCtrl.text);
      
      if (!mounted) return;
      
      // Si el login es exitoso, destruimos la pantalla de login (pushReplacement)
      // y abrimos la Pantalla Principal, pasándole el usuario que acaba de entrar.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => PantallaPrincipal(usuarioLogueado: usuarioLogueado)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.redAccent)
      );
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey.shade50,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.security, size: 80, color: Colors.blueAccent),
              const SizedBox(height: 20),
              const Text('GENTO SRL', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
              const Text('Sistema de Gestión', style: TextStyle(fontSize: 16, color: Colors.grey)),
              const SizedBox(height: 40),
              
              // Caja de Usuario
              TextField(
                controller: _userCtrl, 
                decoration: InputDecoration(
                  labelText: 'Usuario', 
                  prefixIcon: const Icon(Icons.person),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))
                )
              ),
              const SizedBox(height: 20),
              
              // Caja de Contraseña
              TextField(
                controller: _passCtrl, 
                obscureText: true, // Oculta el texto con puntitos
                decoration: InputDecoration(
                  labelText: 'Contraseña', 
                  prefixIcon: const Icon(Icons.lock),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))
                )
              ),
              const SizedBox(height: 30),
              
              // Botón de Ingreso
              _cargando 
                ? const CircularProgressIndicator() 
                : ElevatedButton(
                    onPressed: _intentarLogin,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50), 
                      backgroundColor: Colors.blueAccent, 
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                    ),
                    child: const Text('INGRESAR', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}