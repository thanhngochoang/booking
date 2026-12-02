import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore values as plain JSON-like values (#53): every [Timestamp], at any
/// depth, becomes a UTC [DateTime], so the payment models parse documents and
/// API bodies with one Firestore-free parser.
Object? firestorePlain(Object? v) => switch (v) {
  Timestamp t => t.toDate().toUtc(),
  Map m => {for (final e in m.entries) e.key as String: firestorePlain(e.value)},
  List l => [for (final x in l) firestorePlain(x)],
  _ => v,
};

/// [firestorePlain] of a document's data (null stays null).
Map<String, dynamic>? firestorePlainMap(Map<String, dynamic>? data) =>
    data == null ? null : firestorePlain(data) as Map<String, dynamic>;
