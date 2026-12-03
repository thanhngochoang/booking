// lib/data/addons/firestore_addon_mapping.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:photobooking/data/addons/service_addon.dart';

/// Parses an add-on document; null when kind or unit is unknown or a required
/// field is missing. [providerId] comes from the path.
ServiceAddon? serviceAddonFromFirestore(
  String providerId,
  String id,
  Map<String, dynamic>? data,
) {
  if (data == null) return null;
  final kind = AddonKind.fromCode(data['kind']);
  final unit = AddonUnit.fromCode(data['unit']);
  final name = data['name'];
  final price = data['price'];
  if (kind == null || unit == null || name is! String || price is! num) {
    return null;
  }
  DateTime time(Object? v) => v is Timestamp
      ? v.toDate().toUtc()
      : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  final description = data['description'];
  final serviceIds = data['serviceIds'];
  return ServiceAddon(
    id: id,
    providerId: providerId,
    kind: kind,
    name: name,
    description: description is String && description.isNotEmpty
        ? description
        : null,
    price: price.toInt(),
    unit: unit,
    maxQty: (data['maxQty'] as num?)?.toInt() ?? 1,
    serviceIds: serviceIds is List
        ? serviceIds.whereType<String>().toList()
        : const [],
    active: data['active'] == true,
    createdAt: time(data['createdAt']),
    updatedAt: time(data['updatedAt']),
  );
}
