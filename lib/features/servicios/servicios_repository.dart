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

  factory PaqueteInternet.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> documento,
  ) {
    final datos = documento.data();
    return PaqueteInternet(
      id: documento.id,
      nombre: datos['nombre'] as String,
      descripcion: datos['descripcion'] as String,
      bajadaMbps: datos['bajadaMbps'] as int,
      subidaMbps: datos['subidaMbps'] as int,
      precioMensualCentavos: datos['precioMensualCentavos'] as int,
      costoInstalacionCentavos: datos['costoInstalacionCentavos'] as int,
    );
  }
}

class Instalacion {
  const Instalacion(this.paquete, this.estado, this.creadaEn);

  final String paquete;
  final String estado;
  final DateTime? creadaEn;
}

class ServiciosRepository {
  ServiciosRepository(FirebaseFirestore firestore, this.uid)
    : _paquetes = firestore.collection('paquetes_internet'),
      _instalaciones = firestore.collection('instalaciones');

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
      final paquetes = query.docs.map(PaqueteInternet.fromDocument).toList();
      paquetes.sort(
        (a, b) => a.precioMensualCentavos.compareTo(b.precioMensualCentavos),
      );
      return paquetes;
    });
  }

  Stream<List<Instalacion>> observarInstalaciones() {
    return _instalaciones.where('usuarioUid', isEqualTo: uid).snapshots().map((
      query,
    ) {
      final solicitudes = query.docs.map((documento) {
        final datos = documento.data();
        return Instalacion(
          datos['paqueteNombre'] as String,
          datos['estado'] as String,
          (datos['creadaEn'] as Timestamp?)?.toDate(),
        );
      }).toList();
      solicitudes.sort(
        (a, b) => (b.creadaEn?.millisecondsSinceEpoch ?? 0).compareTo(
          a.creadaEn?.millisecondsSinceEpoch ?? 0,
        ),
      );
      return solicitudes;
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
