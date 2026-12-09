enum RolUsuario {
  admin('Admin'),
  tecnico('Técnico'),
  cliente('Cliente'),
  empleado('Empleado');

  const RolUsuario(this.etiqueta);

  final String etiqueta;

  bool get puedeReportar => this == admin || this == tecnico;
}
