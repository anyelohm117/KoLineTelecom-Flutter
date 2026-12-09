import 'package:flutter_test/flutter_test.dart';
import 'package:koline_telecom/features/servicios/servicios_repository.dart';

void main() {
  test('El catálogo omite un paquete con costo de instalación faltante', () {
    final datos = <String, dynamic>{
      'nombre': 'Familiar',
      'descripcion': 'Fibra',
      'bajadaMbps': 60,
      'subidaMbps': 60,
      'precioMensualCentavos': 30000.0,
      'costoInstalacionCentavos': null,
    };

    expect(PaqueteInternet.desdeFirestore('familiar', datos), isNull);

    datos['costoInstalacionCentavos'] = 0;
    final paquete = PaqueteInternet.desdeFirestore('familiar', datos);
    expect(paquete?.precioMensualCentavos, 30000);
    expect(paquete?.costoInstalacionCentavos, 0);
  });
}
