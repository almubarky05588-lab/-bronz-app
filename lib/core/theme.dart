import 'package:flutter/material.dart';

/// هوية برونز v3 — مطابقة لتصميم Figma المعتمد: خلفية رمادية فاتحة وكروت بيضاء وصور حقيقية.
class BronzColors {
  static const ink = Color(0xFF0A0A0A); // النص والأزرار الأساسية
  static const gold = Color(0xFF6E6E6E); // لون مساند محايد
  static const goldSoft = Color(0xFFDADADA); // نص ثانوي فوق الخلفيات الداكنة
  static const bg = Color(0xFFF5F5F5); // خلفية الشاشات
  static const card = Colors.white;
  static const muted = Color(0xFF6E6E6E); // نص ثانوي
  static const faint = Color(0xFFA6A6A6); // نص خافت / أيقونات غير نشطة
  static const soft = Color(0xFFF5F5F5); // خلفيات داخل الكروت البيضاء
  static const tile = Color(0xFFF5F5F5); // خلفية الصور المصغّرة
  static const line = Color(0xFFE5E5E5); // الحدود والفواصل
  static const sale = Color(0xFFD0112B); // أحمر الخصم والحذف
}

/// الزوايا والمسافات الموحّدة.
class BronzRadius {
  static const field = 14.0;
  static const tile = 16.0;
  static const card = 18.0;
  static const hero = 18.0;
}

const bronzFont = 'Alexandria';

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: bronzFont,
    colorScheme: ColorScheme.fromSeed(
      seedColor: BronzColors.ink,
      primary: BronzColors.ink,
      secondary: BronzColors.muted,
      surface: BronzColors.bg,
    ),
    scaffoldBackgroundColor: BronzColors.bg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    splashColor: Colors.transparent,
    dividerColor: BronzColors.line,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      fontFamily: bronzFont,
      bodyColor: BronzColors.ink,
      displayColor: BronzColors.ink,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: BronzColors.bg,
      foregroundColor: BronzColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: const TextStyle(fontFamily: bronzFont, fontSize: 18, fontWeight: FontWeight.w700, color: BronzColors.ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: BronzColors.ink,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFFD6D6D3),
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontFamily: bronzFont, fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: BronzColors.ink,
        side: const BorderSide(color: BronzColors.line),
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontFamily: bronzFont, fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(BronzRadius.field), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(BronzRadius.field), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(BronzRadius.field),
        borderSide: const BorderSide(color: BronzColors.ink, width: 1.2),
      ),
      hintStyle: const TextStyle(color: BronzColors.faint),
    ),
  );
}
