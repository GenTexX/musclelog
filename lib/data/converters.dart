import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:musclelog/core/domain/enums.dart';

/// Stores a list of [MuscleGroup] as a JSON array of enum names.
///
/// Unknown names are dropped rather than throwing: a backup written by a newer
/// build must still import into an older one without taking the whole
/// transaction down.
class MuscleGroupListConverter
    extends TypeConverter<List<MuscleGroup>, String> {
  const MuscleGroupListConverter();

  @override
  List<MuscleGroup> fromSql(String fromDb) {
    if (fromDb.isEmpty) return const [];
    final decoded = jsonDecode(fromDb);
    if (decoded is! List) return const [];
    return decoded
        .whereType<String>()
        .map(MuscleGroup.tryParse)
        .nonNulls
        .toList(growable: false);
  }

  @override
  String toSql(List<MuscleGroup> value) =>
      jsonEncode(value.map((m) => m.name).toList());
}

/// Stores a [DateTime] as UTC epoch milliseconds.
///
/// Drift's built-in datetime handling is configurable per database; this makes
/// the representation explicit and identical to what the export format writes.
class UtcDateTimeConverter extends TypeConverter<DateTime, int> {
  const UtcDateTimeConverter();

  @override
  DateTime fromSql(int fromDb) =>
      DateTime.fromMillisecondsSinceEpoch(fromDb, isUtc: true);

  @override
  int toSql(DateTime value) => value.toUtc().millisecondsSinceEpoch;
}
