import 'package:cloud_firestore/cloud_firestore.dart';

class PaqueteInternet {
  const PaqueteInternet({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.bajadaMbps,
    required this.subidaMbps,
    required this.precioMensualCentavos,
    required this.costoInstalacionCentavos,
  });

  final String id;
  final String nombre;
  final String descripcion;
  final int bajadaMbps;
  final int subidaMbps;
  final int precioMensualCentavos;
  final int costoInstalacionCentavos;

  static int? entero(Object? valor) {
    if (valor is int) return valor;
    if (valor is double &&
        valor.isFinite &&
        valor == valor.truncateToDouble()) {
      return valor.toInt();
    }
    return null;
  }

  static PaqueteInternet? desdeFirestore(
    String id,
    Map<String, dynamic> datos,
  ) {
    final nombre = datos['nombre'];
    final descripcion = datos['descripcion'];
    final bajada = entero(datos['bajadaMbps']);
    final subida = entero(datos['subidaMbps']);
    final mensualidad = entero(datos['precioMensualCentavos']);
    final instalacion = entero(datos['costoInstalacionCentavos']);
    if (nombre is! String ||
        nombre.trim().isEmpty ||
        descripcion is! String ||
        bajada == null ||
        bajada <= 0 ||
        subida == null ||
        subida <= 0 ||
        mensualidad == null ||
        mensualidad < 0 ||
        instalacion == null ||
        instalacion < 0) {
      return null;
    }
    return PaqueteInternet(
      id: id,
      nombre: nombre,
      descripcion: descripcion,
      bajadaMbps: bajada,
      subidaMbps: subida,
      precioMensualCentavos: mensualidad,
      costoInstalacionCentavos: instalacion,
    );
  }
}

enum EstadoInstalacion {
  solicitada('Solicitada'),
  programada('Programada'),
  completada('Completada'),
  cancelada('Cancelada');

  const EstadoInstalacion(this.etiqueta);

  final String etiqueta;

  bool get puedeProgramarse => this == solicitada || this == programada;
}

class Instalacion {
  const Instalacion({
    required this.id,
    required this.paquete,
    required this.domicilio,
    required this.telefono,
    required this.estado,
    this.creadaEn,
    this.programadaPara,
    this.actualizadaEn,
  });

  final String id;
  final String paquete;
  final String domicilio;
  final String telefono;
  final EstadoInstalacion? estado;
  final DateTime? creadaEn;
  final DateTime? programadaPara;
  final Timestamp? actualizadaEn;

  String get etiquetaEstado => estado?.etiqueta ?? 'Estado por confirmar';

  factory Instalacion.desdeDocumento(
    QueryDocumentSnapshot<Map<String, dynamic>> documento,
  ) {
    final datos = documento.data();
    return Instalacion(
      id: documento.id,
      paquete: datos['paqueteNombre'] as String,
      domicilio: datos['domicilio'] as String? ?? 'Domicilio por confirmar',
      telefono: datos['telefono'] as String? ?? 'Teléfono por confirmar',
      estado: EstadoInstalacion.values
          .where((estado) => estado.name == datos['estado'])
          .firstOrNull,
      creadaEn: (datos['creadaEn'] as Timestamp?)?.toDate(),
      programadaPara: (datos['programadaPara'] as Timestamp?)?.toDate(),
      actualizadaEn: datos['actualizadaEn'] as Timestamp?,
    );
  }
}

class ServiciosRepository {
  ServiciosRepository(FirebaseFirestore firestore, this.uid)
    : _firestore = firestore,
      _paquetes = firestore.collection('paquetes_internet'),
      _instalaciones = firestore.collection('instalaciones');

  final FirebaseFirestore _firestore;
  final String uid;
  final CollectionReference<Map<String, dynamic>> _paquetes;
  final CollectionReference<Map<String, dynamic>> _instalaciones;

  Stream<List<PaqueteInternet>> observarPaquetes() {
    return observarCatalogo(_paquetes);
  }

  static Stream<List<PaqueteInternet>> observarCatalogo(
    CollectionReference<Map<String, dynamic>> paquetes,
  ) {
    return paquetes.where('activo', isEqualTo: true).snapshots().map((query) {
      final paquetes = query.docs
          .map((doc) => PaqueteInternet.desdeFirestore(doc.id, doc.data()))
          .whereType<PaqueteInternet>()
          .toList();
      paquetes.sort(
        (a, b) => a.precioMensualCentavos.compareTo(b.precioMensualCentavos),
      );
      return paquetes;
    });
  }

  Stream<List<Instalacion>> observarInstalaciones() {
    return _observarSolicitudes(
      _instalaciones.where('usuarioUid', isEqualTo: uid),
    );
  }

  Stream<List<Instalacion>> observarBandeja() =>
      _observarSolicitudes(_instalaciones);

  Stream<List<Instalacion>> _observarSolicitudes(
    Query<Map<String, dynamic>> consulta,
  ) {
    return consulta.snapshots().map((resultado) {
      final solicitudes = resultado.docs
          .map(Instalacion.desdeDocumento)
          .toList();
      solicitudes.sort(
        (a, b) => (b.creadaEn?.millisecondsSinceEpoch ?? 0).compareTo(
          a.creadaEn?.millisecondsSinceEpoch ?? 0,
        ),
      );
      return solicitudes;
    });
  }

  Future<void> atender(
    Instalacion solicitud,
    EstadoInstalacion estado, {
    DateTime? programadaPara,
  }) {
    final documento = _instalaciones.doc(solicitud.id);
    return _firestore.runTransaction((transaccion) async {
      final datos = (await transaccion.get(documento)).data();
      if (datos == null ||
          datos['estado'] != solicitud.estado?.name ||
          datos['actualizadaEn'] != solicitud.actualizadaEn) {
        throw StateError(
          'La solicitud cambió. Revisa su estado e inténtalo de nuevo.',
        );
      }
      transaccion.update(documento, {
        'estado': estado.name,
        if (programadaPara != null)
          'programadaPara': Timestamp.fromDate(programadaPara),
        'gestionadaPorUid': uid,
        'actualizadaEn': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> solicitar(
    PaqueteInternet paquete,
    String domicilio,
    String telefono,
  ) async {
    await _instalaciones.add({
      'usuarioUid': uid,
      'paqueteId': paquete.id,
      'paqueteNombre': paquete.nombre,
      'domicilio': domicilio,
      'telefono': telefono,
      'estado': 'solicitada',
      'creadaEn': FieldValue.serverTimestamp(),
    });
  }
}
