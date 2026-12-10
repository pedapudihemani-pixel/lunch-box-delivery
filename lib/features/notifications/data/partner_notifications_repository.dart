import 'dart:io';

import '../../../core/network/api_client.dart';

class PartnerNotificationsRepository {
  PartnerNotificationsRepository({ApiClient? apiClient})
      : _api = apiClient ?? ApiClient.instance;

  final ApiClient _api;

  Future<void> registerFcmToken(String fcmToken) async {
    await _api.post(
      '/partner/fcm-token',
      body: {
        'fcmToken': fcmToken,
        'platform': Platform.isIOS ? 'ios' : 'android',
      },
    );
  }

  Future<List<Map<String, dynamic>>> getNotifications() async {
    final res = await _api.get('/partner/notifications');
    final list = res.data as List<dynamic>? ?? const [];
    return list.whereType<Map<String, dynamic>>().toList();
  }

  Future<void> markRead(String id) async {
    await _api.patch('/partner/notifications/$id/read');
  }

  Future<void> markAllRead() async {
    await _api.patch('/partner/notifications/read-all');
  }
}
