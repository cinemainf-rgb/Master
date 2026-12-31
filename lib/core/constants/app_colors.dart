import 'package:flutter/material.dart';

class AppColors {
  // ═══════════ Brand ═══════════
  static const Color primary = Color(0xFF14C8B8);
  static const Color primaryDark = Color(0xFF0A8E82);
  static const Color primaryLight = Color(0xFF7CE8DD);

  static const Color gold = Color(0xFFE5B945);
  static const Color goldLight = Color(0xFFFFF1B8);
  static const Color goldDark = Color(0xFF9E7B1F);

  // ═══════════ Semantic ═══════════
  static const Color success = Color(0xFF2ECC71);
  static const Color error = Color(0xFFFF4757);
  static const Color warning = Color(0xFFFFA502);
  static const Color info = Color(0xFF3B82F6);

  // ═══════════ Dark Theme (افتراضي) ═══════════
  static const Color bg = Color(0xFF041316);
  static const Color bgDeep = Color(0xFF020B0D);
  static const Color surface = Color(0xFF0B262D);
  static const Color surfaceHigh = Color(0xFF123038);
  static const Color surfaceMint = Color(0xFF0F3A3D);
  static const Color border = Color(0xFF1A4A50);

  static const Color text = Color(0xFFF0FDFA);
  static const Color textMuted = Color(0xFF7A9BA3);
  static const Color textDim = Color(0xFF4A6B72);

  // ═══════════ Light Theme ═══════════
  static const Color lightBg = Color(0xFFF0FDF9);
  static const Color lightSurface = Colors.white;
  static const Color lightSurfaceMint = Color(0xFFE3FFF6);
  static const Color lightBorder = Color(0xFFC7E8DF);
  static const Color lightText = Color(0xFF0B3D3A);
  static const Color lightTextMuted = Color(0xFF6B8A87);

  // ═══════════ Legacy Aliases (للتوافق مع الكود القديم) ═══════════
  static const Color background = lightBg;
  static const Color card = lightSurface;
  static const Color textDark = lightText;
  static const Color textLight = lightTextMuted;
  static const Color petrol = primaryDark;
  static const Color petrolSoft = primaryDark;
  static const Color cardMint = lightSurfaceMint;
  static const Color cardMint2 = lightSurfaceMint;
  static const Color divider = lightBorder;

  // Dark aliases
  static const Color darkBg = bg;
  static const Color darkCard = surface;
  static const Color darkCardMint = surfaceHigh;
  static const Color darkCardMint2 = surfaceHigh;
  static const Color darkText = text;
  static const Color darkTextLight = textMuted;
  static const Color darkBorder = border;
}
