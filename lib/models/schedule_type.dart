/// Tipe jadwal (kategori beserta pengaturan bawaannya).
library;

import '../utils/json_helper.dart';
import 'enums.dart';

class ScheduleType {
  const ScheduleType({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.direction,
    required this.mode,
    required this.repeat,
    required this.unit,
    required this.every,
    required this.tenorOn,
    required this.tenor,
    required this.rem,
    required this.exec,
    required this.active,
    required this.hint,
    required this.sortOrder,
    required this.usageCount,
  });

  final String id;
  final String name;

  /// Nama icon lucide, mis. `receipt-text`.
  final String icon;
  final TypeColor color;
  final Direction direction;
  final EntryMode mode;
  final bool repeat;
  final ScheduleUnit unit;
  final int every;
  final bool tenorOn;
  final int tenor;

  /// Pengingat dalam hari sebelum jatuh tempo, mis. `[3, 1, 0]`.
  final List<int> rem;
  final Exec exec;
  final bool active;
  final String? hint;
  final int sortOrder;
  final int usageCount;

  factory ScheduleType.fromJson(Map<String, dynamic> json) {
    return ScheduleType(
      id: asString(json['id']),
      name: asString(json['name']),
      icon: asString(json['icon']),
      color: TypeColor.fromWire(json['color'] as String?),
      direction: Direction.fromWire(json['direction'] as String?),
      mode: EntryMode.fromWire(json['mode'] as String?),
      repeat: asBool(json['repeat']),
      unit: ScheduleUnit.fromWire(json['unit'] as String?),
      every: asInt(json['every']),
      tenorOn: asBool(json['tenorOn']),
      tenor: asInt(json['tenor']),
      rem: asIntList(json['rem']),
      exec: Exec.fromWire(json['exec'] as String?),
      active: asBool(json['active']),
      hint: json['hint'] as String?,
      sortOrder: asInt(json['sortOrder']),
      usageCount: asInt(json['usageCount']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'color': color.wire,
    'direction': direction.wire,
    'mode': mode.wire,
    'repeat': repeat,
    'unit': unit.wire,
    'every': every,
    'tenorOn': tenorOn,
    'tenor': tenor,
    'rem': rem,
    'exec': exec.wire,
    'active': active,
    'hint': hint,
    'sortOrder': sortOrder,
    'usageCount': usageCount,
  };
}

/// Ringkasan tipe yang disematkan di setiap jadwal.
class TypeSummary {
  const TypeSummary({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.direction,
  });

  final String id;
  final String name;
  final String icon;

  /// Nama warna wire (mis. `teal`), tanpa konversi ke Color.
  final String color;
  final Direction direction;

  factory TypeSummary.fromJson(Map<String, dynamic> json) {
    return TypeSummary(
      id: asString(json['id']),
      name: asString(json['name']),
      icon: asString(json['icon']),
      color: asString(json['color']),
      direction: Direction.fromWire(json['direction'] as String?),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'color': color,
    'direction': direction.wire,
  };
}
