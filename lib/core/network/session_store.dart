import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persists partner auth tokens and cached partner profile in SharedPreferences.
class SessionStore {
  SessionStore._();
  static final SessionStore instance = SessionStore._();

  static const String _kAccessToken = 'partner_access_token';
  static const String _kRefreshToken = 'partner_refresh_token';
  static const String _kPartnerJson = 'partner_profile_json';
  static const String _kFcmToken = 'partner_fcm_token';

  String? _accessToken;
  String? _refreshToken;
  Map<String, dynamic>? _partnerJson;
  String? _fcmToken;
  bool _loaded = false;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  Map<String, dynamic>? get partnerJson => _partnerJson;
  String? get fcmToken => _fcmToken;
  bool get hasSession =>
      _accessToken != null &&
      _accessToken!.isNotEmpty &&
      _refreshToken != null &&
      _refreshToken!.isNotEmpty;

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    _accessToken = prefs.getString(_kAccessToken);
    _refreshToken = prefs.getString(_kRefreshToken);
    _fcmToken = prefs.getString(_kFcmToken);
    final raw = prefs.getString(_kPartnerJson);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _partnerJson = decoded;
        }
      } catch (_) {}
    }
    _loaded = true;
  }

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    Map<String, dynamic>? partnerJson,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    if (partnerJson != null) {
      _partnerJson = partnerJson;
    }
    _loaded = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAccessToken, accessToken);
    await prefs.setString(_kRefreshToken, refreshToken);
    if (partnerJson != null) {
      await prefs.setString(_kPartnerJson, jsonEncode(partnerJson));
    }
  }

  Future<void> updateTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAccessToken, accessToken);
    await prefs.setString(_kRefreshToken, refreshToken);
  }

  Future<void> savePartnerJson(Map<String, dynamic> partnerJson) async {
    _partnerJson = partnerJson;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPartnerJson, jsonEncode(partnerJson));
  }

  Future<void> saveFcmToken(String token) async {
    _fcmToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kFcmToken, token);
  }

  Future<void> clear() async {
    _accessToken = null;
    _refreshToken = null;
    _partnerJson = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAccessToken);
    await prefs.remove(_kRefreshToken);
    await prefs.remove(_kPartnerJson);
  }
}
