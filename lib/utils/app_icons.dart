/// Pemetaan nama icon wire (lucide) ke Material Icons, plus ikon UI umum.
///
/// Nilai wire disimpan di API dan tidak berubah; bila suatu saat ingin
/// memakai icon asli lucide, cukup ganti isi peta ini.
library;

import 'package:flutter/material.dart';

/// Peta nama icon tipe jadwal (nilai field `icon` di API) ke IconData.
const Map<String, IconData> typeIcons = {
  'wallet': Icons.account_balance_wallet_outlined,
  'banknote': Icons.payments_outlined,
  'credit-card': Icons.credit_card,
  'receipt-text': Icons.receipt_long,
  'tv': Icons.tv,
  'music': Icons.music_note,
  'cloud': Icons.cloud_outlined,
  'wifi': Icons.wifi,
  'zap': Icons.bolt,
  'droplets': Icons.water_drop_outlined,
  'home': Icons.home_outlined,
  'heart-pulse': Icons.monitor_heart_outlined,
  'shield-check': Icons.verified_user_outlined,
  'bike': Icons.pedal_bike,
  'laptop': Icons.laptop,
  'smartphone': Icons.smartphone,
  'piggy-bank': Icons.savings_outlined,
  'briefcase': Icons.work_outline,
  'hand-coins': Icons.handshake_outlined,
  'graduation-cap': Icons.school_outlined,
  'car': Icons.directions_car_outlined,
  'gift': Icons.card_giftcard,
  'plane': Icons.flight,
  'dumbbell': Icons.fitness_center,
  'coins': Icons.monetization_on_outlined,
  'target': Icons.track_changes,
  'scroll-text': Icons.article_outlined,
  'gamepad-2': Icons.sports_esports,
};

/// Konversi nama icon wire ke IconData, dengan fallback bila tidak dikenal.
IconData iconFromWire(String? name) => typeIcons[name] ?? Icons.label_outline;

class AppIcons {
  static const dashboard = Icons.space_dashboard_outlined;
  static const schedule = Icons.receipt_long;
  static const type = Icons.widgets_outlined;
  static const settings = Icons.settings_outlined;
  static const add = Icons.add;
  static const refresh = Icons.refresh;
  static const bell = Icons.notifications_none;
  static const logout = Icons.logout;
  static const search = Icons.search;
  static const filter = Icons.tune;
  static const calendar = Icons.calendar_month_outlined;
  static const edit = Icons.edit_outlined;
  static const delete = Icons.delete_outline;
  static const pay = Icons.check_circle_outline;
  static const skip = Icons.skip_next_outlined;
  static const stop = Icons.pause_circle_outline;
  static const play = Icons.play_circle_outline;
  static const undo = Icons.undo;
  static const close = Icons.close;
  static const chevronRight = Icons.chevron_right;
}
