import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import 'settings_repository.dart';

class AppPreferencesController extends ChangeNotifier {
  AppPreferencesController(this._repository);

  final SettingsRepository _repository;
  int? _userId;
  bool _loaded = false;
  bool _loading = false;
  bool _saving = false;
  String _themeModeName = 'system';
  bool _compactMode = false;
  String? _error;

  bool get isLoaded => _loaded;
  bool get isLoading => _loading;
  bool get isSaving => _saving;
  bool get compactMode => _compactMode;
  String get themeModeName => _themeModeName;
  String? get error => _error;
  ThemeMode get themeMode => switch (_themeModeName) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  Future<void> loadForUser(int? userId, {bool force = false}) async {
    if (userId == null) {
      if (_userId == null &&
          !_loaded &&
          !_loading &&
          _themeModeName == 'system' &&
          !_compactMode &&
          _error == null) {
        return;
      }
      _userId = null;
      _loaded = false;
      _loading = false;
      _saving = false;
      _themeModeName = 'system';
      _compactMode = false;
      _error = null;
      notifyListeners();
      return;
    }
    if (!force && _userId == userId && (_loaded || _loading)) return;

    _userId = userId;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final preferences = await _repository.preferences();
      if (_userId != userId) return;
      _themeModeName = preferences.themeMode;
      _compactMode = preferences.compactMode;
      _loaded = true;
    } on ApiException catch (error) {
      if (_userId == userId) {
        _error = error.message;
        _loaded = true;
      }
    } finally {
      if (_userId == userId) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> save({
    required String themeMode,
    required bool compactMode,
  }) async {
    if (_userId == null) {
      _error = 'Sign in again to save your preferences.';
      notifyListeners();
      return;
    }
    final userId = _userId;
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      final preferences = await _repository.updatePreferences(
        themeMode: themeMode,
        compactMode: compactMode,
      );
      if (_userId != userId) return;
      _themeModeName = preferences.themeMode;
      _compactMode = preferences.compactMode;
      _loaded = true;
    } on ApiException catch (error) {
      if (_userId == userId) _error = error.message;
      rethrow;
    } finally {
      if (_userId == userId) {
        _saving = false;
        notifyListeners();
      }
    }
  }
}
