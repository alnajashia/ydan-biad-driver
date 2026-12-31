import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/driver_trip.dart';

/// «طرود الشحنة» dropdown (Ahmed, 2027-01-01): each shipment
/// expands to its parcels — type, item count and weight per
/// parcel — reusing the parcel rows the backend already embeds
/// in the trip. Collapsed it shows the parcel count only.
class ShipmentParcelsDropdown extends StatelessWidget {
  const ShipmentParcelsDropdown({super.key, required this.shipment});

  final TripShipment shipment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final parcels = shipment.parcels ?? const <TripParcel>[];
    final countText = shipment.parcelsText;
    if (parcels.isEmpty) {
      if (countText == null) return const SizedBox.shrink();
      return Text('الطرود: $countText', style: theme.textTheme.bodyMedium);
    }
    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: AppSpacing.xs),
        dense: true,
        title: Text(
          'الطرود: ${countText ?? Formatters.parcels(parcels.length)}',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        children: [
          for (var i = 0; i < parcels.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الطرد ${i + 1}: ${parcels[i].typeLabel}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          [
                            if (parcels[i].itemCount != null)
                              'عدد العناصر: ${parcels[i].itemCount}',
                            'الوزن: ${parcels[i].weightText}',
                            if ((parcels[i].description ?? '')
                                .trim()
                                .isNotEmpty)
                              parcels[i].description!.trim(),
                          ].join(' • '),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
