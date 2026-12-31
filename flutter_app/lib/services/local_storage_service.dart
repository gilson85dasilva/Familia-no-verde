import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_state_model.dart';

class LocalStorageService {
  static const String _storageKey = 'financas-pro-local-state';

  Future<void> saveState(AppStateModel state, String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_storageKey-$userId';
    await prefs.setString(key, jsonEncode(state.toJson()));
  }

  Future<AppStateModel?> loadState(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_storageKey-$userId';
      final jsonString = prefs.getString(key);
      
      if (jsonString == null) return null;
      
      final jsonData = jsonDecode(jsonString) as Map<String, dynamic>;
      return AppStateModel.fromJson(jsonData);
    } catch (e) {
      return null;
    }
  }

  Future<void> clearState(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_storageKey-$userId';
    await prefs.remove(key);
  }
}
