import '../../../core/network/api_client.dart';

class PartnerChatRepository {
  PartnerChatRepository({ApiClient? apiClient})
      : _api = apiClient ?? ApiClient.instance;

  final ApiClient _api;

  Future<List<Map<String, dynamic>>> getMessages(String orderId) async {
    final res = await _api.get('/orders/$orderId/messages');
    final list = res.data as List<dynamic>? ?? const [];
    return list.whereType<Map<String, dynamic>>().toList();
  }

  Future<Map<String, dynamic>> sendMessage({
    required String orderId,
    required String text,
  }) async {
    final res = await _api.post(
      '/orders/$orderId/messages',
      body: {'text': text},
    );
    return res.data is Map<String, dynamic>
        ? res.data as Map<String, dynamic>
        : const <String, dynamic>{};
  }

  Future<void> markRead(String orderId) async {
    await _api.post('/orders/$orderId/messages/read', body: const {});
  }
}
