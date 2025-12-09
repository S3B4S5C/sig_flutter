import 'package:flutter/material.dart';

import '../theme.dart';
import 'direcciones/seleccionar_ruta_mapa_screen_v2.dart';

class DireccionesScreen extends StatelessWidget {
  const DireccionesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Direcciones',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Busca cómo llegar de un punto a otro usando las líneas disponibles.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.darkGrey.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 24),

            TextField(
              decoration: InputDecoration(
                labelText: 'Buscar dirección (no funcional aún)',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
              ),
              onSubmitted: (_) {
                // TODO: futura búsqueda de direcciones
              },
            ),

            const SizedBox(height: 24),
            Text(
              'Planificar seleccionando en el mapa',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),

            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.slateBlue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.map_outlined,
                    color: AppColors.slateBlue,
                  ),
                ),
                title: const Text('Marcar en el mapa'),
                subtitle: Text(
                  'Elige visualmente el punto de inicio y el de destino.',
                  style: textTheme.bodySmall,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SeleccionarRutaMapaScreenV2(),
                    ),
                  );
                },
              ),
            ),

            const Spacer(),

            Text(
              'Tip: toca “Marcar en el mapa” para elegir inicio y fin moviendo el mapa.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.darkGrey.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
