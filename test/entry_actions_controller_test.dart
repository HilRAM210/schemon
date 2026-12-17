import 'package:flutter_test/flutter_test.dart';
import 'package:schemon/controllers/entries_controller.dart';
import 'package:schemon/controllers/entry_actions_controller.dart';
import 'package:schemon/models/action_result.dart';
import 'package:schemon/models/api_error.dart';
import 'package:schemon/models/entry.dart';
import 'package:schemon/models/enums.dart';
import 'package:schemon/models/history_item.dart';
import 'package:schemon/models/paged_result.dart';
import 'package:schemon/models/query_filters.dart';
import 'package:schemon/models/schedule_type.dart';
import 'package:schemon/services/dashboard_service.dart';
import 'package:schemon/services/entries_service.dart';
import 'package:schemon/services/history_service.dart';
import 'package:schemon/services/types_service.dart';
import 'package:schemon/utils/date_helper.dart';

Entry _entry({
  String id = 'e1',
  String name = 'Listrik',
  double amount = 350000,
  String mode = 'fixed',
  String exec = 'manual',
  bool repeat = true,
  int? tenorTotal,
  int paidCount = 0,
  bool completed = false,
  String? stopped,
  String dueDate = '2026-12-20',
  String autoFrom = '2026-12-16',
  String? autoSkip,
}) {
  return Entry.fromJson({
    'id': id,
    'typeId': 't1',
    'name': name,
    'amount': amount,
    'currency': 'IDR',
    'mode': mode,
    'exec': exec,
    'direction': 'out',
    'dueDate': dueDate,
    'repeat': repeat,
    'unit': 'month',
    'every': 1,
    'anchorDay': 20,
    'tenorTotal': tenorTotal,
    'paidCount': paidCount,
    'completed': completed,
    'stopped': stopped,
    'rem': [3, 1, 0],
    'notes': null,
    'autoFrom': autoFrom,
    'autoSkip': autoSkip,
    'status': completed ? 'done' : 'upcoming',
    'openAmount': false,
    'createdAt': '2026-12-16',
    'updatedAt': '2026-12-16',
    'type': {
      'id': 't1',
      'name': 'Tagihan',
      'icon': 'receipt-text',
      'color': 'teal',
      'direction': 'out',
    },
  });
}

HistoryItem _history({
  String? id = 'h1',
  double amount = 350000,
  bool last = true,
}) {
  return HistoryItem.fromJson({
    'id': id,
    'entryId': 'e1',
    'entryName': 'Listrik',
    'typeId': 't1',
    'typeName': 'Tagihan',
    'direction': 'out',
    'date': '2026-12-16',
    'forPeriod': '2026-12-20',
    'amount': amount,
    'currency': 'IDR',
    'idrAmount': amount,
    'auto': false,
    'last': last,
  });
}

ActionResult _action(
  Entry entry, {
  String message = 'Berhasil',
  List<String>? historyIds,
}) {
  return ActionResult(
    entry: entry,
    historyIds: historyIds ?? const [],
    message: message,
    done: entry.completed,
    undone: false,
  );
}

class _StubEntriesService implements EntriesService {
  List<Entry> fetchItems = [];
  ActionResult? payResult;
  ActionResult? multiPayResult;
  ActionResult? skipResult;
  ActionResult? undoSkipResult;
  ActionResult? stopResult;
  ActionResult? resumeResult;
  ActionResult? setAutoResult;
  EntryHistoryResult historyResult = const EntryHistoryResult(
    items: [],
    total: 0,
  );

  String? paidId;
  double? paidAmount;
  String? multiPayId;
  int? multiPayPeriods;
  double? multiPayTotal;
  String? skippedId;
  String? undoneSkipId;
  String? stoppedId;
  bool? stoppedKeepOverdue;
  String? resumedId;
  DateTime? resumedDueDate;
  String? autoId;
  Exec? autoExec;

  @override
  Future<PagedResult<Entry>> fetchAll(EntryFilter filter) async => PagedResult(
    items: fetchItems,
    total: fetchItems.length,
    limit: 20,
    offset: 0,
  );

  @override
  Future<ActionResult> pay(String id, {double? amount}) async {
    paidId = id;
    paidAmount = amount;
    return payResult!;
  }

  @override
  Future<ActionResult> multiPay(
    String id, {
    required int periods,
    required double total,
  }) async {
    multiPayId = id;
    multiPayPeriods = periods;
    multiPayTotal = total;
    return multiPayResult!;
  }

  @override
  Future<ActionResult> skip(String id) async {
    skippedId = id;
    return skipResult!;
  }

  @override
  Future<ActionResult> undoSkip(String id) async {
    undoneSkipId = id;
    return undoSkipResult!;
  }

  @override
  Future<ActionResult> stop(String id, {bool? keepOverdue}) async {
    stoppedId = id;
    stoppedKeepOverdue = keepOverdue;
    return stopResult!;
  }

  @override
  Future<ActionResult> resume(String id, {DateTime? dueDate}) async {
    resumedId = id;
    resumedDueDate = dueDate;
    return resumeResult!;
  }

  @override
  Future<ActionResult> setAuto(String id, Exec exec) async {
    autoId = id;
    autoExec = exec;
    return setAutoResult!;
  }

  @override
  Future<EntryHistoryResult> fetchHistory(String id) async => historyResult;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubHistoryService implements HistoryService {
  final List<String> removedIds = [];
  final List<String> updatedIds = [];
  double? updatedAmount;
  DateTime? updatedDate;
  HistoryActionResult Function(String id)? onRemove;
  HistoryActionResult? updateResult;

  @override
  Future<HistoryActionResult> remove(String id) async {
    removedIds.add(id);
    final handler = onRemove;
    if (handler != null) return handler(id);
    return const HistoryActionResult(
      entry: null,
      message: 'Catatan dihapus',
      undone: false,
    );
  }

  @override
  Future<HistoryActionResult> update(
    String id, {
    double? amount,
    DateTime? date,
  }) async {
    updatedIds.add(id);
    updatedAmount = amount;
    updatedDate = date;
    return updateResult ??
        const HistoryActionResult(
          entry: null,
          message: 'Catatan diperbarui',
          undone: false,
        );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubTypes implements TypesService {
  @override
  Future<List<ScheduleType>> fetchAll() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubDashboard implements DashboardService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  late _StubEntriesService entriesService;
  late _StubHistoryService historyService;
  late EntriesController entriesController;
  late EntryActionsController actions;

  setUp(() {
    entriesService = _StubEntriesService();
    historyService = _StubHistoryService();
    entriesController = EntriesController(
      entriesService,
      _StubTypes(),
      _StubDashboard(),
      historyService,
    );
    actions = EntryActionsController(
      entriesService,
      historyService,
      entriesController,
    );
  });

  test('pay fixed mengirim amount null dan memperbarui daftar lokal', () async {
    final entry = _entry();
    final updated = _entry(paidCount: 1, dueDate: '2027-01-20');
    entriesController.entries.add(entry);
    entriesController.dashboardItems.add(entry);
    entriesService.fetchItems = [updated];
    entriesService.payResult = _action(
      updated,
      message: 'Pembayaran dicatat',
      historyIds: ['h1'],
    );

    final result = await actions.pay(entry);

    expect(result.message, 'Pembayaran dicatat');
    expect(entriesService.paidId, 'e1');
    expect(entriesService.paidAmount, isNull);
    expect(entriesController.entries.first.paidCount, 1);
    expect(entriesController.dashboardItems.first.paidCount, 1);
    await Future<void>.delayed(Duration.zero);
  });

  test('pay estimate mengirim nominal yang diisi', () async {
    final entry = _entry(mode: 'estimate');
    final updated = _entry(mode: 'estimate', amount: 500000, paidCount: 1);
    entriesService.fetchItems = [updated];
    entriesService.payResult = _action(
      updated,
      message: 'Pembayaran dicatat',
      historyIds: ['h1'],
    );

    await actions.pay(entry, amount: 500000);

    expect(entriesService.paidAmount, 500000);
  });

  test('undoPay menghapus historyIds dari yang terbaru', () async {
    final entry = _entry(paidCount: 3);
    final restored = _entry();
    entriesController.entries.add(entry);
    entriesService.fetchItems = [restored];
    historyService.onRemove = (id) => HistoryActionResult(
      entry: restored,
      message: 'dihapus $id',
      undone: true,
    );

    final message = await actions.undoPay(
      _action(entry, historyIds: ['h1', 'h2', 'h3']),
    );

    expect(historyService.removedIds, ['h3', 'h2', 'h1']);
    expect(message, 'dihapus h1');
    expect(entriesController.entries.first.paidCount, 0);
    await Future<void>.delayed(Duration.zero);
  });

  test('multiPay meneruskan jumlah periode dan total', () async {
    final entry = _entry(tenorTotal: 12, paidCount: 2);
    final updated = _entry(tenorTotal: 12, paidCount: 5);
    entriesService.fetchItems = [updated];
    entriesService.multiPayResult = _action(
      updated,
      message: '3 periode dicatat',
      historyIds: ['h1', 'h2', 'h3'],
    );

    final result = await actions.multiPay(entry, periods: 3, total: 1050000);

    expect(result.message, '3 periode dicatat');
    expect(entriesService.multiPayId, 'e1');
    expect(entriesService.multiPayPeriods, 3);
    expect(entriesService.multiPayTotal, 1050000);
    await Future<void>.delayed(Duration.zero);
  });

  test('skip dan undoSkip memanggil endpoint yang sesuai', () async {
    final entry = _entry();
    final skipped = _entry(dueDate: '2027-01-20');
    final restored = _entry();
    entriesService.fetchItems = [skipped];
    entriesService.skipResult = _action(
      skipped,
      message: 'Periode dilewati',
      historyIds: ['h1'],
    );
    entriesService.undoSkipResult = _action(
      restored,
      message: 'Periode dikembalikan',
    );

    final skipResult = await actions.skip(entry);
    expect(skipResult.message, 'Periode dilewati');
    expect(entriesService.skippedId, 'e1');

    final undoResult = await actions.undoSkip(skipResult.entry);
    expect(undoResult.message, 'Periode dikembalikan');
    expect(entriesService.undoneSkipId, 'e1');
    await Future<void>.delayed(Duration.zero);
  });

  test('stop meneruskan keepOverdue', () async {
    final entry = _entry(dueDate: '2026-12-10');
    final stopped = _entry(dueDate: '2026-12-10', stopped: '2026-12-16');
    entriesService.fetchItems = [stopped];
    entriesService.stopResult = _action(stopped, message: 'Jadwal dihentikan');

    await actions.stop(entry, keepOverdue: false);

    expect(entriesService.stoppedId, 'e1');
    expect(entriesService.stoppedKeepOverdue, false);
    await Future<void>.delayed(Duration.zero);
  });

  test('resume selesai memakai tanggal lampau diganti hari ini', () async {
    final today = dateOnly(DateTime.now());
    final past = today.subtract(const Duration(days: 5));
    final entry = _entry(
      completed: true,
      stopped: toYmd(today),
      dueDate: toYmd(past),
    );
    final resumed = _entry(dueDate: toYmd(today));
    entriesService.fetchItems = [resumed];
    entriesService.resumeResult = _action(
      resumed,
      message: 'Jadwal aktif lagi',
    );

    await actions.resume(entry, dueDate: past);

    expect(entriesService.resumedId, 'e1');
    expect(entriesService.resumedDueDate, today);
    await Future<void>.delayed(Duration.zero);
  });

  test('resume jadwal belum selesai tidak mengirim dueDate', () async {
    final entry = _entry(stopped: '2026-12-16');
    final resumed = _entry();
    entriesService.fetchItems = [resumed];
    entriesService.resumeResult = _action(
      resumed,
      message: 'Jadwal aktif lagi',
    );

    await actions.resume(entry);

    expect(entriesService.resumedDueDate, isNull);
    await Future<void>.delayed(Duration.zero);
  });

  test('undoStop mengaktifkan lagi jadwal yang dihentikan', () async {
    final today = dateOnly(DateTime.now());
    final past = today.subtract(const Duration(days: 3));
    final stopped = _entry(
      completed: true,
      stopped: toYmd(today),
      dueDate: toYmd(past),
    );
    final resumed = _entry();
    entriesService.fetchItems = [resumed];
    entriesService.resumeResult = _action(
      resumed,
      message: 'Jadwal aktif lagi',
    );

    final result = await actions.undoStop(stopped);

    expect(result.message, 'Jadwal aktif lagi');
    expect(entriesService.resumeResult?.entry.id, 'e1');
    expect(entriesService.resumedId, 'e1');
    expect(entriesService.resumedDueDate, today);
    await Future<void>.delayed(Duration.zero);
  });

  test('setAuto meneruskan mode otomatis/manual', () async {
    final entry = _entry();
    final updated = _entry(exec: 'auto', autoFrom: '2026-12-16');
    entriesService.fetchItems = [updated];
    entriesService.setAutoResult = _action(
      updated,
      message: 'Pencatatan otomatis aktif',
    );

    final result = await actions.setAuto(entry, Exec.auto);

    expect(result.entry.exec, Exec.auto);
    expect(entriesService.autoId, 'e1');
    expect(entriesService.autoExec, Exec.auto);
    expect(entriesController.entries, isEmpty);
    await Future<void>.delayed(Duration.zero);
  });

  test('updateHistory mengirim nominal dan tanggal', () async {
    final item = _history();
    historyService.updateResult = const HistoryActionResult(
      entry: null,
      message: 'Catatan diperbarui',
      undone: false,
    );
    final date = DateTime(2026, 12, 10);

    final result = await actions.updateHistory(
      item,
      amount: 325000,
      date: date,
    );

    expect(result.message, 'Catatan diperbarui');
    expect(historyService.updatedIds, ['h1']);
    expect(historyService.updatedAmount, 325000);
    expect(historyService.updatedDate, date);
    await Future<void>.delayed(Duration.zero);
  });

  test('updateHistory menolak baris sintetis tanpa id', () async {
    final item = _history(id: null);

    expect(
      () => actions.updateHistory(
        item,
        amount: 325000,
        date: DateTime(2026, 12, 10),
      ),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'Catatan ini tidak dapat diubah.',
        ),
      ),
    );
    expect(historyService.updatedIds, isEmpty);
  });

  test('deleteHistory menghapus catatan dan memperbarui jadwal', () async {
    final item = _history();
    final entry = _entry(paidCount: 1);
    final restored = _entry();
    entriesController.entries.add(entry);
    entriesService.fetchItems = [restored];
    historyService.onRemove = (id) => HistoryActionResult(
      entry: restored,
      message: 'Pembayaran dibatalkan',
      undone: true,
    );

    final result = await actions.deleteHistory(item);

    expect(result.message, 'Pembayaran dibatalkan');
    expect(historyService.removedIds, ['h1']);
    expect(entriesController.entries.first.paidCount, 0);
    await Future<void>.delayed(Duration.zero);
  });

  test('deleteHistory menolak baris sintetis tanpa id', () async {
    final item = _history(id: null);

    expect(
      () => actions.deleteHistory(item),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'Catatan ini tidak dapat diubah.',
        ),
      ),
    );
    expect(historyService.removedIds, isEmpty);
  });
}
