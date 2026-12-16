import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/models/enums.dart';
import 'package:schemon/models/inputs.dart';

void main() {
  group('EntryInput', () {
    test('serializes dates and values accepted by the create endpoint', () {
      final input = EntryInput(
        typeId: 'type-1',
        name: 'Internet rumah',
        dueDate: DateTime(2026, 12, 31),
        mode: EntryMode.fixed,
        currency: Currency.idr,
        amount: 350000,
        exec: Exec.manual,
        repeat: true,
        unit: ScheduleUnit.month,
        every: 1,
        rem: [3, 1, 0],
        notes: 'Paket keluarga',
      );

      expect(input.toJson(), {
        'typeId': 'type-1',
        'name': 'Internet rumah',
        'dueDate': '2026-12-31',
        'mode': 'fixed',
        'currency': 'IDR',
        'amount': 350000,
        'exec': 'manual',
        'repeat': true,
        'unit': 'month',
        'every': 1,
        'rem': [3, 1, 0],
        'notes': 'Paket keluarga',
      });
    });

    test('omits optional values when server defaults should apply', () {
      expect(
        EntryInput(
          typeId: 'type-1',
          name: 'Gaji',
          dueDate: DateTime(2026, 12, 25),
        ).toJson(),
        {'typeId': 'type-1', 'name': 'Gaji', 'dueDate': '2026-12-25'},
      );
    });
  });

  test('TypeInput emits the chosen editor settings', () {
    final input = TypeInput(
      name: 'Gaji',
      icon: 'wallet',
      color: TypeColor.emerald,
      direction: Direction.income,
      mode: EntryMode.fixed,
      exec: Exec.auto,
      repeat: true,
      unit: ScheduleUnit.month,
      every: 1,
      tenorOn: false,
      tenor: 12,
      rem: [1, 0],
      hint: 'Gaji bulanan',
    );

    expect(input.toJson(), {
      'name': 'Gaji',
      'icon': 'wallet',
      'color': 'emerald',
      'direction': 'in',
      'mode': 'fixed',
      'exec': 'auto',
      'repeat': true,
      'unit': 'month',
      'every': 1,
      'tenorOn': false,
      'tenor': 12,
      'rem': [1, 0],
      'hint': 'Gaji bulanan',
    });
  });

  test('EntryUpdate mengirim tenorTotal null saat clearTenorTotal', () {
    const update = EntryUpdate(name: 'Cicilan', clearTenorTotal: true);
    expect(update.toJson(), {'name': 'Cicilan', 'tenorTotal': null});
  });

  test('EntryUpdate menyembunyikan tenorTotal bila tidak diisi', () {
    const update = EntryUpdate(name: 'Cicilan');
    expect(update.toJson().containsKey('tenorTotal'), isFalse);

    const withTenor = EntryUpdate(tenorTotal: 12);
    expect(withTenor.toJson(), {'tenorTotal': 12});
  });
}
