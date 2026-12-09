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
    this.servicioId,
  });

  final String id;
  final String paquete;
  final String domicilio;
  final String telefono;
  final EstadoInstalacion? estado;
  final DateTime? creadaEn;
  final DateTime? programadaPara;
  final Timestamp? actualizadaEn;
  final String? servicioId;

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
      servicioId: datos['servicioId'] as String?,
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
    if (estado == EstadoInstalacion.completada) {
      return _activarServicio(solicitud);
    }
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

  Future<void> regularizar(Instalacion solicitud) async {
    final instalacion = (await _instalaciones.doc(solicitud.id).get()).data();
    if (instalacion == null) throw StateError('La solicitud ya no existe.');
    if (instalacion['servicioId'] != null) return;

    final servicios = _firestore.collection('servicios');
    final candidatos = await servicios
        .where('clienteUid', isEqualTo: instalacion['usuarioUid'])
        .get();
    final coincidencias = candidatos.docs
        .where((doc) => _coincideServicio(doc.data(), instalacion))
        .toList();
    if (coincidencias.length > 1) {
      throw StateError(
        'Hay varios servicios activos para ese cliente, paquete y domicilio. '
        'Revisa cuál corresponde a esta instalación.',
      );
    }
    await _activarServicio(
      solicitud,
      servicioExistente: coincidencias.firstOrNull?.id,
    );
  }

  bool _coincideServicio(
    Map<String, dynamic> servicio,
    Map<String, dynamic> instalacion,
  ) {
    return servicio['estado'] == 'activo' &&
        servicio['instalacionId'] == null &&
        servicio['clienteUid'] == instalacion['usuarioUid'] &&
        servicio['paqueteId'] == instalacion['paqueteId'] &&
        servicio['domicilio'] == instalacion['domicilio'];
  }

  Future<void> _activarServicio(
    Instalacion solicitud, {
    String? servicioExistente,
  }) {
    final instalacionRef = _instalaciones.doc(solicitud.id);
    final servicioRef = _firestore
        .collection('servicios')
        .doc(servicioExistente ?? solicitud.id);
    return _firestore.runTransaction((transaccion) async {
      final datos = (await transaccion.get(instalacionRef)).data();
      if (datos?['estado'] == 'completada' && datos?['servicioId'] != null) {
        return;
      }
      if (datos == null ||
          !['programada', 'completada'].contains(solicitud.estado?.name) ||
          datos['estado'] != solicitud.estado?.name ||
          datos['actualizadaEn'] != solicitud.actualizadaEn) {
        throw StateError('La solicitud cambió. Revisa su estado.');
      }

      if (servicioExistente == null) {
        final clienteUid = datos['usuarioUid'] as String;
        final cliente = (await transaccion.get(
          _firestore.collection('usuarios').doc(clienteUid),
        )).data();
        final nombre = cliente?['nombre'];
        if (cliente?['rol'] != 'cliente' ||
            nombre is! String ||
            nombre.isEmpty) {
          throw StateError('La cuenta del cliente no tiene un perfil válido.');
        }
        transaccion.set(servicioRef, {
          'clienteUid': clienteUid,
          'clienteNombre': nombre,
          'paqueteId': datos['paqueteId'],
          'paqueteNombre': datos['paqueteNombre'],
          'domicilio': datos['domicilio'],
          'estado': 'activo',
          'tecnicosAsignados': <String>[],
          'activadoEn': FieldValue.serverTimestamp(),
          'instalacionId': solicitud.id,
        });
      } else {
        final servicio = (await transaccion.get(servicioRef)).data();
        if (servicio == null || !_coincideServicio(servicio, datos)) {
          throw StateError('El servicio cambió. Revisa la instalación.');
        }
        transaccion.update(servicioRef, {'instalacionId': solicitud.id});
      }
      transaccion.update(instalacionRef, {
        'estado': EstadoInstalacion.completada.name,
        'servicioId': servicioRef.id,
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
