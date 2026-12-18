import 'package:material_ui/material_ui.dart';

abstract interface class ThemeRepository {
  Future<ThemeMode> getThemeMode();
  Future<void> saveThemeMode(ThemeMode mode);
}
