import 'package:flutter/material.dart';
import '../../models/ruta_planificada.dart';
import '../../theme.dart';

class DetalleRutaScreen extends StatelessWidget {
  final RutaPlanificada ruta;

  const DetalleRutaScreen({super.key, required this.ruta});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de Ruta'), centerTitle: true),
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(child: _buildStepsList(context)),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Resumen del Viaje',
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.darkGrey,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildInfoCard(
                  icon: Icons.access_time,
                  label: 'Tiempo Total',
                  value: '${ruta.tiempoTotal.toStringAsFixed(0)} min',
                  color: AppColors.slateBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoCard(
                  icon: Icons.straighten,
                  label: 'Distancia',
                  value: '${ruta.distanciaTotal.toStringAsFixed(2)} m',
                  color: Colors.green,
                ),
              ),
            ],
          ),
          if (ruta.lineas.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.softYellow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.directions_bus,
                    size: 20,
                    color: AppColors.darkGrey,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Líneas: ${ruta.lineas.map((l) => l.codigo).join(' → ')}',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 24, color: color),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.darkGrey.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepsList(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final steps = _generateSteps();

    if (steps.isEmpty) {
      return const Center(child: Text('No hay pasos para mostrar'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: steps.length,
      itemBuilder: (context, index) {
        final step = steps[index];
        final isLast = index == steps.length - 1;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Columna de iconos y línea conectora
            Column(
              children: [
                _buildStepIcon(step.type, step.lineCode),
                if (!isLast)
                  Container(
                    width: 3,
                    height: 70,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.lightGrey.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 16),
            // Información del paso
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.darkGrey,
                      ),
                    ),
                    if (step.subtitle != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            _getIconForStepType(step.type),
                            size: 14,
                            color: AppColors.darkGrey.withValues(alpha: 0.6),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              step.subtitle!,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.darkGrey.withValues(
                                  alpha: 0.8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (step.detail != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        step.detail!,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.darkGrey.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  IconData _getIconForStepType(StepType type) {
    switch (type) {
      case StepType.walk:
        return Icons.directions_walk;
      case StepType.bus:
        return Icons.access_time;
      case StepType.transfer:
        return Icons.swap_horiz;
      case StepType.destination:
        return Icons.location_on;
    }
  }

  Widget _buildStepIcon(StepType type, String? lineCode) {
    Color bgColor;
    Widget iconWidget;

    switch (type) {
      case StepType.walk:
        bgColor = const Color(0xFF607D8B); // Blue Grey
        // Usar Image.asset sin ColorFiltered - dejar la imagen tal cual
        iconWidget = Image.asset(
          'assets/images/Personacaminando.png',
          width: 28,
          height: 28,
          fit: BoxFit.contain,
          color: Colors.white,
          colorBlendMode: BlendMode.srcIn,
        );
        break;
      case StepType.bus:
        bgColor = AppColors.slateBlue;
        iconWidget = Image.asset(
          'assets/images/bus.png',
          width: 28,
          height: 28,
          fit: BoxFit.contain,
          color: Colors.white,
          colorBlendMode: BlendMode.srcIn,
        );
        break;
      case StepType.transfer:
        bgColor = Colors.orange;
        iconWidget = Image.asset(
          'assets/images/transbordo.png',
          width: 28,
          height: 28,
          fit: BoxFit.contain,
          color: Colors.white,
          colorBlendMode: BlendMode.srcIn,
        );
        break;
      case StepType.destination:
        bgColor = Colors.green;
        iconWidget = const Icon(Icons.place, color: Colors.white, size: 28);
        break;
    }

    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: bgColor.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Center(child: iconWidget),
          // Badge con código de línea para buses
          if (type == StepType.bus && lineCode != null)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: bgColor, width: 1.5),
                ),
                child: Text(
                  lineCode,
                  style: TextStyle(
                    color: bgColor,
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<RouteStep> _generateSteps() {
    final steps = <RouteStep>[];
    final puntos = ruta.puntos;

    if (puntos.isEmpty) return steps;

    // Si no hay líneas de bus, es solo caminata
    if (ruta.lineas.isEmpty) {
      steps.add(
        RouteStep(
          type: StepType.walk,
          title: 'Caminar hasta el destino',
          subtitle:
              '${ruta.tiempoTotal.toStringAsFixed(0)} min (${ruta.distanciaTotal.toStringAsFixed(2)} km)',
          detail: 'Ruta caminando',
        ),
      );
      steps.add(
        RouteStep(
          type: StepType.destination,
          title: 'Has llegado a tu destino',
        ),
      );
      return steps;
    }

    // Encontrar puntos de inicio y fin
    int firstBusIndex = -1;
    int lastBusIndex = -1;

    for (var i = 0; i < puntos.length; i++) {
      final desc = puntos[i].descripcion;
      if (desc != 'Origen' && desc != 'Destino') {
        if (firstBusIndex == -1) firstBusIndex = i;
        lastBusIndex = i;
      }
    }

    // Paso 1: Caminata inicial (si existe)
    if (firstBusIndex > 0) {
      final walkTime = puntos[firstBusIndex].tiempoAcumulado;
      final walkDist = puntos[firstBusIndex].distanciaAcumulada;
      steps.add(
        RouteStep(
          type: StepType.walk,
          title: 'Caminar hasta la primera parada',
          subtitle:
              '${walkTime.toStringAsFixed(0)} min (${walkDist.toStringAsFixed(2)} km)',
          detail: 'Desde: ${puntos[0].descripcion}',
        ),
      );
    }

    // Paso 2: Agregar líneas de bus
    for (var i = 0; i < ruta.lineas.length; i++) {
      final linea = ruta.lineas[i];

      // Si hay más de una línea y el código es diferente al anterior, es un trasbordo real
      if (i > 0) {
        final lineaAnterior = ruta.lineas[i - 1];
        // Solo es transbordo si cambia el código de línea (no solo el sentido)
        if (lineaAnterior.codigo != linea.codigo) {
          steps.add(
            RouteStep(
              type: StepType.transfer,
              title: 'Trasbordo',
              subtitle: 'Cambiar a Micro Línea ${linea.codigo}',
              detail: 'Sentido: ${linea.sentido == 1 ? 'Ida' : 'Vuelta'}',
            ),
          );
        }
      }

      // Calcular tiempo de la línea (simplificado)
      final busTime = ruta.tiempoTotal / ruta.lineas.length;

      steps.add(
        RouteStep(
          type: StepType.bus,
          title: 'Tomar Micro Línea ${linea.codigo}',
          subtitle: '${busTime.toStringAsFixed(0)} min de viaje',
          detail: 'Sentido: ${linea.sentido == 1 ? 'Ida' : 'Vuelta'}',
          lineCode: linea.codigo,
        ),
      );
    }

    // Paso 3: Caminata final (si existe)
    if (lastBusIndex < puntos.length - 1 && lastBusIndex >= 0) {
      final lastPoint = puntos[lastBusIndex];
      final destPoint = puntos[puntos.length - 1];

      final walkTime = destPoint.tiempoAcumulado - lastPoint.tiempoAcumulado;
      final walkDist =
          destPoint.distanciaAcumulada - lastPoint.distanciaAcumulada;

      if (walkTime > 0) {
        steps.add(
          RouteStep(
            type: StepType.walk,
            title: 'Caminar hasta el destino',
            subtitle:
                '${walkTime.toStringAsFixed(0)} min (${walkDist.toStringAsFixed(2)} km)',
            detail: 'Hasta: ${destPoint.descripcion}',
          ),
        );
      }
    }

    // Paso 4: Destino
    steps.add(
      RouteStep(
        type: StepType.destination,
        title: 'Has llegado a tu destino',
        subtitle: puntos.last.descripcion,
      ),
    );

    return steps;
  }
}

enum StepType { walk, bus, transfer, destination }

class RouteStep {
  final StepType type;
  final String title;
  final String? subtitle;
  final String? detail;
  final String? lineCode;

  RouteStep({
    required this.type,
    required this.title,
    this.subtitle,
    this.detail,
    this.lineCode,
  });
}
