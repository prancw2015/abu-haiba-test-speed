import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/diagnostic_models.dart';

class SettingsRepository {
  static const _settingsKey = 'netpulse_app_settings_v1';
  static const _scheduleKey = 'netpulse_schedule_config_v1';

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  Future<ScheduleConfig> loadSchedule() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_scheduleKey);
    if (raw == null || raw.isEmpty) return const ScheduleConfig();
    try {
      return ScheduleConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const ScheduleConfig();
    }
  }

  Future<void> saveSchedule(ScheduleConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_scheduleKey, jsonEncode(config.toJson()));
  }
}
