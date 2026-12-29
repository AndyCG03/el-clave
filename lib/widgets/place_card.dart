import 'package:flutter/material.dart';
import '../models/place.dart';
import '../theme/app_theme.dart';
import 'availability_badge.dart';
import 'condition_chip.dart';

class PlaceCard extends StatelessWidget {
  final Place place;
  final VoidCallback? onTap;
  final double width;

  const PlaceCard({
    super.key,
    required this.place,
    this.onTap,
    this.width = 224,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Placeholder de imagen
            Container(
              height: 88,
              decoration: BoxDecoration(
                color: place.placeholderColor,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              alignment: Alignment.center,
              child: Icon(Icons.storefront_rounded,
                  color: AppColors.electricPurple.withValues(alpha: 0.5),
                  size: 32),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          place.name,
                          style: Theme.of(context).textTheme.titleMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SizedBox(width: double.infinity, child: AvailabilityBadge(availability: place.availability, compact: true)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.place_outlined,
                          size: 13, color: AppColors.gray),
                      const SizedBox(width: 3),
                      Text(place.distanceLabel,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.gray)),
                      const Spacer(),
                      const Icon(Icons.star_rounded,
                          size: 14, color: AppColors.limeGreen),
                      const SizedBox(width: 2),
                      Text(place.rating.toStringAsFixed(1),
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (place.hasWifi)
                        const ConditionChip(icon: Icons.wifi_rounded, label: 'Wi-Fi'),
                      if (place.hasPower)
                        const ConditionChip(icon: Icons.power_rounded, label: 'Corriente'),
                      if (place.hasAc)
                        const ConditionChip(icon: Icons.ac_unit_rounded, label: 'Aire'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
