/// Kalender mini Beranda: kejadian per tanggal dari `GET /v1/calendar`,
/// tampilan seminggu atau grid sebulan penuh.
library;

import 'package:get/get.dart';

import '../models/api_error.dart';
import '../models/occurrence.dart';
import '../services/dashboard_service.dart';
import '../utils/date_helper.dart';

class CalendarController extends GetxController {
  CalendarController(this._dashboardService);

  final DashboardService _dashboardService;

  /// Tanggal terpilih di kalender (default hari ini).
  final selected = dateOnly(DateTime.now()).obs;

  /// `true` = grid sebulan penuh; `false` = baris satu minggu.
  final expanded = false.obs;

  /// Kejadian per tanggal (`YYYY-MM-DD`) untuk rentang yang sedang tampil.
  final occurrences = <String, List<OccurrenceItem>>{}.obs;
  final isLoading = false.obs;
  final errorMessage = RxnString();

  String? _loadedRange;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  /// Rentang yang sedang tampil: seminggu penuh atau grid bulan terpilih.
  (DateTime, DateTime) get _range {
    if (!expanded.value) {
      final start = mondayOf(selected.value);
      return (start, start.add(const Duration(days: 6)));
    }
    final sel = selected.value;
    final first = DateTime(sel.year, sel.month, 1);
    final last = DateTime(sel.year, sel.month + 1, 0);
    final start = mondayOf(first);
    final weeks = (diffDays(last, start) + 1 + 6) ~/ 7;
    return (start, start.add(Duration(days: weeks * 7 - 1)));
  }

  Future<void> load({bool force = false}) async {
    final (start, end) = _range;
    final key = '${toYmd(start)}..${toYmd(end)}';
    if (!force && key == _loadedRange) return;
    _loadedRange = key;
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final map = await _dashboardService.fetchCalendar(start, end);
      if (_loadedRange != key) return;
      occurrences.assignAll(map);
    } on ApiException catch (error) {
      if (_loadedRange == key) errorMessage.value = error.message;
    } catch (_) {
      if (_loadedRange == key) {
        errorMessage.value = 'Terjadi kesalahan. Coba lagi.';
      }
    } finally {
      if (_loadedRange == key) isLoading.value = false;
    }
  }

  /// Kejadian pada satu tanggal (kosong bila tidak ada).
  List<OccurrenceItem> on(DateTime day) => occurrences[toYmd(day)] ?? const [];

  void select(DateTime day) {
    selected.value = dateOnly(day);
    load();
  }

  void goToday() => select(DateTime.now());

  /// Geser tampilan: seminggu atau satu bulan sesuai mode.
  void nav(int direction) {
    final sel = selected.value;
    if (expanded.value) {
      selected.value = DateTime(sel.year, sel.month + direction, 1);
    } else {
      selected.value = dateOnly(sel.add(Duration(days: 7 * direction)));
    }
    load();
  }

  void toggleExpanded() {
    expanded.value = !expanded.value;
    load();
  }
}
