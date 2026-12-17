/// Enum dengan nilai wire persis seperti kontrak API Schemon.
library;

enum Direction {
  income('in'),
  expense('out');

  final String wire;
  const Direction(this.wire);

  static Direction fromWire(String? value) => values.firstWhere(
    (e) => e.wire == value,
    orElse: () => Direction.expense,
  );
}

enum EntryMode {
  fixed('fixed'),
  estimate('estimate'),
  open('open');

  final String wire;
  const EntryMode(this.wire);

  static EntryMode fromWire(String? value) =>
      values.firstWhere((e) => e.wire == value, orElse: () => EntryMode.fixed);
}

enum ScheduleUnit {
  day('day'),
  week('week'),
  month('month'),
  year('year');

  final String wire;
  const ScheduleUnit(this.wire);

  static ScheduleUnit fromWire(String? value) => values.firstWhere(
    (e) => e.wire == value,
    orElse: () => ScheduleUnit.month,
  );
}

enum Exec {
  manual('manual'),
  auto('auto');

  final String wire;
  const Exec(this.wire);

  static Exec fromWire(String? value) =>
      values.firstWhere((e) => e.wire == value, orElse: () => Exec.manual);
}

enum Currency {
  idr('IDR'),
  usd('USD');

  final String wire;
  const Currency(this.wire);

  static Currency fromWire(String? value) =>
      values.firstWhere((e) => e.wire == value, orElse: () => Currency.idr);
}

enum EntryStatus {
  overdue('overdue'),
  today('today'),
  soon('soon'),
  upcoming('upcoming'),
  done('done');

  final String wire;
  const EntryStatus(this.wire);

  static EntryStatus fromWire(String? value) => values.firstWhere(
    (e) => e.wire == value,
    orElse: () => EntryStatus.upcoming,
  );
}

enum OccurrenceKind {
  paid('paid'),
  overdue('overdue'),
  today('today'),
  soon('soon'),
  upcoming('upcoming');

  final String wire;
  const OccurrenceKind(this.wire);

  static OccurrenceKind fromWire(String? value) => values.firstWhere(
    (e) => e.wire == value,
    orElse: () => OccurrenceKind.upcoming,
  );
}

enum NotificationKind {
  reminder('reminder'),
  autoRecorded('auto_recorded'),
  overdueDigest('overdue_digest');

  final String wire;
  const NotificationKind(this.wire);

  static NotificationKind fromWire(String? value) => values.firstWhere(
    (e) => e.wire == value,
    orElse: () => NotificationKind.reminder,
  );
}

enum ThemePref {
  light('light'),
  dark('dark'),
  system('system');

  final String wire;
  const ThemePref(this.wire);

  static ThemePref fromWire(String? value) =>
      values.firstWhere((e) => e.wire == value, orElse: () => ThemePref.system);
}

enum TypeColor {
  teal('teal'),
  amber('amber'),
  sky('sky'),
  violet('violet'),
  rose('rose'),
  emerald('emerald'),
  orange('orange'),
  slate('slate');

  final String wire;
  const TypeColor(this.wire);

  static TypeColor fromWire(String? value) =>
      values.firstWhere((e) => e.wire == value, orElse: () => TypeColor.teal);
}
