class Usuario {
  final String id;
  final String username;
  final String rol;

  Usuario({
    required this.id,
    required this.username,
    required this.rol,
  });

  // Esta función transforma el JSON de Python en un objeto de Dart
  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: json['id'],
      username: json['username'],
      rol: json['rol'],
    );
  }
}