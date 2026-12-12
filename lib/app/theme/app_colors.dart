/// Design token warna dari prototipe (terang & gelap).
library;

import 'package:flutter/material.dart';

import '../../models/enums.dart';

class Palette {
  const Palette({
    required this.primary,
    required this.primarySoft,
    required this.accent,
    required this.danger,
    required this.success,
    required this.base,
    required this.surface,
    required this.ink,
    required this.sub,
    required this.line,
  });

  final Color primary;
  final Color primarySoft;
  final Color accent;
  final Color danger;
  final Color success;
  final Color base;
  final Color surface;
  final Color ink;
  final Color sub;
  final Color line;
}

class AppColors {
  static const Palette light = Palette(
    primary: Color(0xFF0F766E),
    primarySoft: Color(0xFFCCFBF1),
    accent: Color(0xFFD97706),
    danger: Color(0xFFDC2626),
    success: Color(0xFF059669),
    base: Color(0xFFF8FAFC),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF0F172A),
    sub: Color(0xFF64748B),
    line: Color(0xFFE2E8F0),
  );

  static const Palette dark = Palette(
    primary: Color(0xFF2DD4BF),
    primarySoft: Color(0xFF134E4A),
    accent: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
    success: Color(0xFF34D399),
    base: Color(0xFF0F172A),
    surface: Color(0xFF1E293B),
    ink: Color(0xFFF1F5F9),
    sub: Color(0xFF94A3B8),
    line: Color(0xFF334155),
  );

  /// Gradien merek untuk tile logo dan sampul profil.
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
  );

  static Color typeColor(TypeColor color) => switch (color) {
    TypeColor.teal => const Color(0xFF0D9488),
    TypeColor.amber => const Color(0xFFF59E0B),
    TypeColor.sky => const Color(0xFF0EA5E9),
    TypeColor.violet => const Color(0xFF8B5CF6),
    TypeColor.rose => const Color(0xFFF43F5E),
    TypeColor.emerald => const Color(0xFF10B981),
    TypeColor.orange => const Color(0xFFF97316),
    TypeColor.slate => const Color(0xFF64748B),
  };
}
