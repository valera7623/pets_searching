import 'package:material_ui/material_ui.dart';
import 'package:searching_for_pets/core/theme/theme_settings.dart';

class AppPalette {
  const AppPalette({
    required this.ink,
    required this.moss,
    required this.mossSoft,
    required this.lost,
    required this.lostSoft,
    required this.found,
    required this.foundSoft,
    required this.sand,
    required this.card,
    required this.line,
  });

  final Color ink;
  final Color moss;
  final Color mossSoft;
  final Color lost;
  final Color lostSoft;
  final Color found;
  final Color foundSoft;
  final Color sand;
  final Color card;
  final Color line;

  static const light = AppPalette(
    ink: Color(0xFF1C1917),
    moss: Color(0xFF1F4D3A),
    mossSoft: Color(0xFFE5F0EA),
    lost: Color(0xFFC4492C),
    lostSoft: Color(0xFFF8E6E1),
    found: Color(0xFF2F6B50),
    foundSoft: Color(0xFFE3F0E8),
    sand: Color(0xFFF4F0E8),
    card: Color(0xFFFFFCF8),
    line: Color(0xFFE6E0D6),
  );

  static const dark = AppPalette(
    ink: Color(0xFFF4F0E8),
    moss: Color(0xFF8FCBAA),
    mossSoft: Color(0xFF24362C),
    lost: Color(0xFFE07A64),
    lostSoft: Color(0xFF3A2420),
    found: Color(0xFF8FCBAA),
    foundSoft: Color(0xFF1E3328),
    sand: Color(0xFF141210),
    card: Color(0xFF241F1B),
    line: Color(0xFF3C362F),
  );
}

/// Сообщает экранам, что палитра сменилась. Без этой зависимости
/// виджеты не пересобираются: фон остаётся старым, а текст уже новый.
class AppPaletteScope extends InheritedWidget {
  const AppPaletteScope({super.key, required this.dark, required super.child});

  final bool dark;

  static void depend(BuildContext context) {
    context.dependOnInheritedWidgetOfExactType<AppPaletteScope>();
  }

  @override
  bool updateShouldNotify(AppPaletteScope oldWidget) => oldWidget.dark != dark;
}

/// Цвета текущей темы. Меняются вместе с [themeSettings].
abstract final class AppColors {
  /// Вызвать в начале build у экрана, который читает цвета напрямую.
  static void bind(BuildContext context) => AppPaletteScope.depend(context);

  static AppPalette get _palette =>
      themeSettings.dark ? AppPalette.dark : AppPalette.light;

  static Color get ink => _palette.ink;
  static Color get moss => _palette.moss;
  static Color get mossSoft => _palette.mossSoft;
  static Color get lost => _palette.lost;
  static Color get lostSoft => _palette.lostSoft;
  static Color get found => _palette.found;
  static Color get foundSoft => _palette.foundSoft;
  static Color get sand => _palette.sand;
  static Color get card => _palette.card;
  static Color get line => _palette.line;

  /// Фон своих сообщений и заливок с белым значком.
  static const bubble = Color(0xFF1F4D3A);

  /// Текст и иконки на [moss], когда цвет акцента светлеет в тёмной теме.
  static Color get onAccent =>
      themeSettings.dark ? AppPalette.dark.sand : const Color(0xFFFFFFFF);
}
