/// Pembaca nilai JSON yang toleran terhadap variasi tipe numerik dari API.
library;

String asString(dynamic value) => value?.toString() ?? '';

int asInt(dynamic value) => value == null ? 0 : (value as num).toInt();

double asDouble(dynamic value) => value == null ? 0 : (value as num).toDouble();

bool asBool(dynamic value) => value == true;

DateTime asDate(dynamic value) => DateTime.parse(value as String);

DateTime? asDateOrNull(dynamic value) =>
    value == null ? null : DateTime.parse(value as String);

List<int> asIntList(dynamic value) {
  if (value is! List) return <int>[];
  return value.map((e) => (e as num).toInt()).toList();
}
