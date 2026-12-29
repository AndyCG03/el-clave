import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Representa el estado "sin conexión" de la app, dejando claro que
/// las funciones principales siguen disponibles con datos guardados.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.charcoal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: const Row(
        children: [
          Icon(Icons.wifi_off_rounded, color: AppColors.unavailable, size: 14),
          SizedBox(width: 8),
          Text('Sin conexión',
              style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Estás usando datos guardados.',
              style: TextStyle(color: Color(0xFFCFCFCF), fontSize: 11),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Fila de chips que confirma qué sigue funcionando sin Internet.
class OfflineCapabilities extends StatelessWidget {
  const OfflineCapabilities({super.key});

  static const _items = [
    'Mapa disponible',
    'Lugares guardados',
    'Búsqueda disponible',
    'GPS disponible',
    'Información almacenada',
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _items
          .map((label) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.limeGreen.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_rounded, size: 13, color: Color(0xFF3D6B00)),
                    const SizedBox(width: 4),
                    Text(label,
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF3D6B00))),
                  ],
                ),
              ))
          .toList(),
    );
  }
}
