import 'package:material_ui/material_ui.dart';
import 'package:ticboom/core/view/domain/repositories/theme_repository.dart';

class SetThemeModeUseCase {
  const SetThemeModeUseCase(this._repository);

  final ThemeRepository _repository;

  Future<void> call(ThemeMode mode) {
    return _repository.saveThemeMode(mode);
  }
}
