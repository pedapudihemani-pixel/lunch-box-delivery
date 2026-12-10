import 'package:cloud_firestore/cloud_firestore.dart';
import '../../features/delivery/data/models/delivery_models.dart';

/// Strictly READ-ONLY Firestore realtime streams for the Delivery Partner app.
/// All mutations go through the NestJS REST API.
class FirestoreDeliveryService {
  FirestoreDeliveryService._();
  static final FirestoreDeliveryService instance = FirestoreDeliveryService._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Streams all orders assigned to [partnerUid], sorted newest first in memory.
  Stream<List<DeliveryOrder>> watchPartnerOrders(String partnerUid) {
    if (partnerUid.isEmpty) return const Stream.empty();
    try {
      return _db
          .collection('orders')
          .where('partnerId', isEqualTo: partnerUid)
          .snapshots()
          .map((snap) {
        final orders = snap.docs
            .map((d) => DeliveryOrder.fromJson({'orderId': d.id, ...d.data()}))
            .toList();
        orders.sort((a, b) {
          final aMs = a.createdAt?.millisecondsSinceEpoch ?? 0;
          final bMs = b.createdAt?.millisecondsSinceEpoch ?? 0;
          return bMs.compareTo(aMs);
        });
        return orders;
      });
    } catch (_) {
      return const Stream.empty();
    }
  }

  /// Streams a single order document `orders/{orderId}`.
  Stream<DeliveryOrder?> watchOrder(String orderId) {
    if (orderId.isEmpty) return const Stream.empty();
    try {
      return _db.collection('orders').doc(orderId).snapshots().map((doc) {
        if (!doc.exists || doc.data() == null) return null;
        return DeliveryOrder.fromJson({'orderId': doc.id, ...doc.data()!});
      });
    } catch (_) {
      return const Stream.empty();
    }
  }

  /// Streams realtime chat messages `orders/{orderId}/messages` ordered by `sentAtMs`.
  Stream<List<Map<String, dynamic>>> watchChatMessages(String orderId) {
    if (orderId.isEmpty) return const Stream.empty();
    try {
      return _db
          .collection('orders')
          .doc(orderId)
          .collection('messages')
          .orderBy('sentAtMs', descending: false)
          .snapshots()
          .map(
            (snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList(),
          );
    } catch (_) {
      return const Stream.empty();
    }
  }

  /// Streams notifications for [userId], sorted newest first in memory.
  Stream<List<Map<String, dynamic>>> watchNotifications(String userId) {
    if (userId.isEmpty) return const Stream.empty();
    try {
      return _db
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .snapshots()
          .map((snap) {
        final list =
            snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
        list.sort((a, b) {
          final aStr = a['createdAt']?.toString() ?? '';
          final bStr = b['createdAt']?.toString() ?? '';
          return bStr.compareTo(aStr);
        });
        return list;
      });
    } catch (_) {
      return const Stream.empty();
    }
  }
}
