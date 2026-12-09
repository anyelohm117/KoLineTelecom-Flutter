import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'servicios_repository.dart';

class CuadriculaPaquetes extends StatelessWidget {
  const CuadriculaPaquetes({super.key, required this.tarjetas});

  final List<Widget> tarjetas;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: LayoutBuilder(
          builder: (context, constraints) {
            const espacio = 16.0;
            final ancho = constraints.maxWidth;
            final columnas = ((ancho + espacio) / (285 + espacio))
                .floor()
                .clamp(1, 3);
            final anchoTarjeta = ((ancho - espacio * (columnas - 1)) / columnas)
                .floorToDouble();
            return Wrap(
              spacing: espacio,
              runSpacing: espacio,
              children: [
                for (final tarjeta in tarjetas)
                  SizedBox(width: anchoTarjeta, child: tarjeta),
              ],
            );
          },
        ),
      ),
    );
  }
}

class TarjetaPaquete extends StatelessWidget {
  const TarjetaPaquete({
    super.key,
    required this.nombre,
    required this.paquete,
    this.estado,
    this.accion,
  });

  final String nombre;
  final PaqueteInternet? paquete;
  final String? estado;
  final Widget? accion;

  static String _precio(int centavos) =>
      '\$${(centavos / 100).toStringAsFixed(2)} MXN';

  @override
  Widget build(BuildContext context) {
    final detalles = paquete;
    final etiqueta = estado;
    final tema = Theme.of(context).textTheme;
    final imagen = switch (detalles?.id) {
      'koline-esencial-30' => 'assets/paquetes/koline-esencial-30.webp',
      'koline-conecta-75' => 'assets/paquetes/koline-conecta-75.webp',
      'koline-plus-150' => 'assets/paquetes/koline-plus-150.webp',
      'koline-ultra-300' => 'assets/paquetes/koline-ultra-300.webp',
      _ =>
        nombre.toLowerCase().contains('familiar')
            ? 'assets/paquetes/familiar.webp'
            : 'assets/paquetes/router.webp',
    };
    final colorEstado = switch (etiqueta) {
      'Activo' => cyan,
      'Requiere revisión' => Colors.amberAccent,
      _ => Colors.white70,
    };

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Colors.white24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 2.05,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  imagen,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (context, error, stackTrace) =>
                      const ColoredBox(
                        color: field,
                        child: Icon(
                          Icons.router_outlined,
                          color: cyan,
                          size: 42,
                        ),
                      ),
                ),
                if (etiqueta != null)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: navy,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: colorEstado.withValues(alpha: .55),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Text(
                          etiqueta,
                          style: TextStyle(color: colorEstado),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nombre, style: tema.titleLarge),
                const SizedBox(height: 8),
                if (detalles == null)
                  const Text(
                    'Revisa los precios, las velocidades y la descripción.',
                    style: TextStyle(color: Colors.white70),
                  )
                else ...[
                  if (detalles.descripcion.trim().isNotEmpty) ...[
                    Text(
                      detalles.descripcion,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Wrap(
                    spacing: 14,
                    runSpacing: 8,
                    children: [
                      _Velocidad(
                        icono: Icons.arrow_downward,
                        etiqueta: 'Bajada',
                        mbps: detalles.bajadaMbps,
                      ),
                      _Velocidad(
                        icono: Icons.arrow_upward,
                        etiqueta: 'Subida',
                        mbps: detalles.subidaMbps,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${_precio(detalles.precioMensualCentavos)} al mes',
                    style: tema.titleMedium?.copyWith(
                      color: cyan,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Instalación · ${_precio(detalles.costoInstalacionCentavos)}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
                if (accion case final boton?) ...[
                  const SizedBox(height: 16),
                  SizedBox(width: double.infinity, child: boton),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Velocidad extends StatelessWidget {
  const _Velocidad({
    required this.icono,
    required this.etiqueta,
    required this.mbps,
  });

  final IconData icono;
  final String etiqueta;
  final int mbps;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 16, color: cyan),
        const SizedBox(width: 4),
        Flexible(child: Text('$etiqueta · $mbps Mbps')),
      ],
    );
  }
}
