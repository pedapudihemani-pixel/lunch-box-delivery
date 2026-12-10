import 'dart:io';

import '../../../core/network/api_client.dart';
import '../../delivery/data/models/delivery_models.dart';

class PartnerAuthVerifyResult {
  const PartnerAuthVerifyResult({
    required this.accessToken,
    required this.refreshToken,
    required this.firebaseToken,
    required this.partner,
    required this.rawPartnerJson,
  });

  final String accessToken;
  final String refreshToken;
  final String firebaseToken;
  final PartnerProfile partner;
  final Map<String, dynamic> rawPartnerJson;
}

class PartnerAuthRepository {
  PartnerAuthRepository({ApiClient? apiClient})
      : _api = apiClient ?? ApiClient.instance;

  final ApiClient _api;

  Future<int> sendOtp(String phone) async {
    final res = await _api.post(
      '/partner/auth/send-otp',
      body: {'phone': phone},
      auth: false,
    );
    final data = res.data is Map<String, dynamic>
        ? res.data as Map<String, dynamic>
        : const <String, dynamic>{};
    final expires = data['expiresInSeconds'];
    return expires is num ? expires.toInt() : 300;
  }

  Future<PartnerAuthVerifyResult> verifyOtp({
    required String phone,
    required String otp,
    String? fcmToken,
  }) async {
    final res = await _api.post(
      '/partner/auth/verify-otp',
      body: {
        'phone': phone,
        'otp': otp,
        if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
      },
      auth: false,
    );
    final data = res.data as Map<String, dynamic>;
    final rawPartner = data['partner'] as Map<String, dynamic>;
    return PartnerAuthVerifyResult(
      accessToken: data['accessToken'].toString(),
      refreshToken: data['refreshToken'].toString(),
      firebaseToken: data['firebaseToken']?.toString() ?? '',
      partner: PartnerProfile.fromJson(rawPartner),
      rawPartnerJson: rawPartner,
    );
  }

  Future<String> getFirebaseToken() async {
    final res = await _api.get('/partner/auth/firebase-token');
    final data = res.data is Map<String, dynamic>
        ? res.data as Map<String, dynamic>
        : const <String, dynamic>{};
    return data['firebaseToken']?.toString() ?? '';
  }

  Future<void> logout({String? fcmToken}) async {
    await _api.post(
      '/partner/auth/logout',
      body: {
        if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
      },
    );
  }

  Future<PartnerProfile> getProfile() async {
    final res = await _api.get('/partner/profile');
    final data = res.data as Map<String, dynamic>;
    return PartnerProfile.fromJson(data);
  }

  Future<PartnerProfile> updateProfile({
    String? partnerName,
    String? email,
    String? upiId,
  }) async {
    final res = await _api.put(
      '/partner/profile',
      body: {
        'partnerName': ?partnerName,
        'email': ?email,
        'upiId': ?upiId,
      },
    );
    final data = res.data as Map<String, dynamic>;
    return PartnerProfile.fromJson(data);
  }

  Future<String> uploadAvatar(File file) async {
    final res = await _api.uploadAvatar(file);
    final data = res.data is Map<String, dynamic>
        ? res.data as Map<String, dynamic>
        : const <String, dynamic>{};
    return data['avatarUrl']?.toString() ?? '';
  }
}
