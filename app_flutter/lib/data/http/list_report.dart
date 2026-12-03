// lib/data/http/list_report.dart
import 'package:flutter/foundation.dart';

import 'package:photobooking/data/http/api_client.dart';

/// Reads the rows of a list answer, one bad row at a time: a row [parse]
/// cannot read is left out (it must not blank the whole list) and reported
/// through `debugPrint`, the app's non-fatal log, with the list's name, the
/// row's id (`?` when it has none) and the error code only, never the row.
List<T> listReported<T>(
  Object? items,
  T Function(Object?) parse, {
  required String list,
}) => [
  if (items is List)
    for (final item in items)
      ?(() {
        try {
          return parse(item);
        } on ApiException catch (e) {
          final id = item is Map && item['id'] is String
              ? item['id'] as String
              : null;
          debugPrint('$list: dropped row ${id ?? '?'} (${e.code})');
          return null;
        }
      })(),
];

/// Says that a paged read stopped at its page cap with more rows behind it.
void reportPageCap(String list, int pages) =>
    debugPrint('$list: stopped at the page cap ($pages pages), more rows exist');
