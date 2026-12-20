import 'package:flutter/foundation.dart';
import 'package:life_game/core/data/local/preferences_manager.dart';
import 'package:life_game/core/mixins/safe_notify_mixin.dart';


class AppThemeController extends ChangeNotifier with SafeNotifyMixin {
  AppThemeController({required PreferencesManager preferences})
    : _preferences = preferences,
      _isDarkMode = preferences.isDarkMode;

  final PreferencesManager _preferences;
  bool _isDarkMode;
  Future<void> _mutationTail = Future<void>.value();

  bool get isDarkMode => _isDarkMode;

  Future<void> setDarkMode(bool value) {
    if (isDisposed) {
      return Future<void>.error(
        StateError('AppThemeController has already been disposed.'),
      );
    }

    final operation = _mutationTail.then((_) async {

      if (isDisposed) {
        throw StateError('AppThemeController has already been disposed.');
      }
      if (_isDarkMode == value) return;
      await _preferences.setDarkMode(value);


      if (isDisposed) return;
      _isDarkMode = value;
      notifyListeners();
    });

    _mutationTail = operation.catchError((_) {});
    return operation;
  }
}
