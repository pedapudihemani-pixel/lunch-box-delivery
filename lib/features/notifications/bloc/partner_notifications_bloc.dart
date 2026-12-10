import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/services/fcm_notification_service.dart';
import '../../../core/services/firestore_delivery_service.dart';
import '../../../core/theme/app_colors.dart';
import '../data/partner_notifications_repository.dart';

class PartnerAlertItem extends Equatable {
  const PartnerAlertItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.timeLabel,
    required this.category,
    this.orderId,
    required this.unread,
  });

  final String id;
  final String title;
  final String subtitle;
  final String timeLabel;
  final String category;
  final String? orderId;
  final bool unread;

  IconData get icon => switch (category) {
        'assignment' => Icons.delivery_dining_rounded,
        'delivery' => Icons.check_circle_rounded,
        'payout' => Icons.account_balance_wallet_rounded,
        'chat' => Icons.chat_bubble_rounded,
        'announcement' => Icons.campaign_rounded,
        _ => Icons.notifications_active_rounded,
      };

  Color get color => switch (category) {
        'assignment' => AppColors.accent,
        'delivery' => AppColors.success,
        'payout' => AppColors.success,
        'chat' => AppColors.coral,
        _ => AppColors.primary,
      };

  Color get bgColor => switch (category) {
        'assignment' => AppColors.accentSoft,
        'delivery' => AppColors.successSoft,
        'payout' => AppColors.successSoft,
        'chat' => AppColors.coralSoft,
        _ => AppColors.primarySoft,
      };

  PartnerAlertItem copyWith({bool? unread}) {
    return PartnerAlertItem(
      id: id,
      title: title,
      subtitle: subtitle,
      timeLabel: timeLabel,
      category: category,
      orderId: orderId,
      unread: unread ?? this.unread,
    );
  }

  @override
  List<Object?> get props =>
      [id, title, subtitle, timeLabel, category, orderId, unread];
}

abstract class PartnerNotificationsEvent extends Equatable {
  const PartnerNotificationsEvent();
  @override
  List<Object?> get props => [];
}

class PartnerNotificationsStarted extends PartnerNotificationsEvent {
  const PartnerNotificationsStarted(this.userId);
  final String userId;
  @override
  List<Object?> get props => [userId];
}

class PartnerNotificationsRefreshed extends PartnerNotificationsEvent {
  const PartnerNotificationsRefreshed();
}

class PartnerNotificationMarkedRead extends PartnerNotificationsEvent {
  const PartnerNotificationMarkedRead(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class PartnerAllNotificationsRead extends PartnerNotificationsEvent {
  const PartnerAllNotificationsRead();
}

class PartnerNotificationsCleared extends PartnerNotificationsEvent {
  const PartnerNotificationsCleared();
}

class _PartnerNotificationsSynced extends PartnerNotificationsEvent {
  const _PartnerNotificationsSynced(this.items);
  final List<PartnerAlertItem> items;
  @override
  List<Object?> get props => [items];
}

class PartnerNotificationsState extends Equatable {
  const PartnerNotificationsState({
    this.items = const [],
    this.isLoading = false,
  });

  final List<PartnerAlertItem> items;
  final bool isLoading;

  int get unreadCount => items.where((i) => i.unread).length;

  PartnerNotificationsState copyWith({
    List<PartnerAlertItem>? items,
    bool? isLoading,
  }) {
    return PartnerNotificationsState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object?> get props => [items, isLoading];
}

class PartnerNotificationsBloc
    extends Bloc<PartnerNotificationsEvent, PartnerNotificationsState> {
  PartnerNotificationsBloc({PartnerNotificationsRepository? repository})
      : _repo = repository ?? PartnerNotificationsRepository(),
        super(const PartnerNotificationsState()) {
    on<PartnerNotificationsStarted>(_onStarted);
    on<PartnerNotificationsRefreshed>(_onRefreshed);
    on<PartnerNotificationMarkedRead>(_onMarkedRead);
    on<PartnerAllNotificationsRead>(_onAllRead);
    on<PartnerNotificationsCleared>(_onCleared);
    on<_PartnerNotificationsSynced>(_onSynced);
  }

  final PartnerNotificationsRepository _repo;
  StreamSubscription<List<Map<String, dynamic>>>? _notifSub;
  Timer? _pollTimer;
  Set<String>? _knownIds;

  @override
  Future<void> close() {
    _notifSub?.cancel();
    _pollTimer?.cancel();
    return super.close();
  }

  String _formatTime(dynamic rawDate) {
    if (rawDate == null) return '';
    final dt = rawDate is String ? DateTime.tryParse(rawDate)?.toLocal() : null;
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${dt.day}/${dt.month}';
  }

  List<PartnerAlertItem> _parse(List<Map<String, dynamic>> raw) {
    return raw.map((m) {
      return PartnerAlertItem(
        id: m['id']?.toString() ?? '',
        title: m['title']?.toString() ?? '',
        subtitle: m['subtitle']?.toString() ?? '',
        timeLabel: _formatTime(m['createdAt']),
        category: m['category']?.toString() ?? 'order',
        orderId: m['orderId']?.toString(),
        unread: m['unread'] == true,
      );
    }).toList();
  }

  Future<void> _onStarted(
    PartnerNotificationsStarted event,
    Emitter<PartnerNotificationsState> emit,
  ) async {
    _notifSub?.cancel();
    _pollTimer?.cancel();
    _knownIds = null;
    if (event.userId.isNotEmpty) {
      _notifSub = FirestoreDeliveryService.instance
          .watchNotifications(event.userId)
          .listen((docs) {
        if (docs.isEmpty) return;
        add(_PartnerNotificationsSynced(_parse(docs)));
      });
      _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
        try {
          final list = await _repo.getNotifications();
          add(_PartnerNotificationsSynced(_parse(list)));
        } catch (_) {}
      });
    }
    await _fetchRest(emit);
  }

  Future<void> _onRefreshed(
    PartnerNotificationsRefreshed event,
    Emitter<PartnerNotificationsState> emit,
  ) async {
    await _fetchRest(emit);
  }

  Future<void> _fetchRest(Emitter<PartnerNotificationsState> emit) async {
    emit(state.copyWith(isLoading: true));
    try {
      final parsed = _parse(await _repo.getNotifications());
      _knownIds ??= parsed.map((e) => e.id).toSet();
      emit(state.copyWith(isLoading: false, items: parsed));
    } catch (_) {
      emit(state.copyWith(isLoading: false));
    }
  }

  void _onSynced(
    _PartnerNotificationsSynced event,
    Emitter<PartnerNotificationsState> emit,
  ) {
    PartnerAlertItem? fresh;
    if (_knownIds != null) {
      for (final item in event.items) {
        if (item.unread && !_knownIds!.contains(item.id)) {
          fresh = item;
          break;
        }
      }
      _knownIds!.addAll(event.items.map((e) => e.id));
    } else {
      _knownIds = event.items.map((e) => e.id).toSet();
    }

    if (fresh != null) {
      FcmNotificationService.instance.showLocalNotification(
        title: fresh.title,
        body: fresh.subtitle,
      );
    }
    emit(state.copyWith(items: event.items, isLoading: false));
  }

  Future<void> _onMarkedRead(
    PartnerNotificationMarkedRead event,
    Emitter<PartnerNotificationsState> emit,
  ) async {
    final updated = state.items
        .map((i) => i.id == event.id ? i.copyWith(unread: false) : i)
        .toList();
    emit(state.copyWith(items: updated));
    try {
      await _repo.markRead(event.id);
    } catch (_) {}
  }

  Future<void> _onAllRead(
    PartnerAllNotificationsRead event,
    Emitter<PartnerNotificationsState> emit,
  ) async {
    final updated = state.items.map((i) => i.copyWith(unread: false)).toList();
    emit(state.copyWith(items: updated));
    try {
      await _repo.markAllRead();
    } catch (_) {}
  }

  void _onCleared(
    PartnerNotificationsCleared event,
    Emitter<PartnerNotificationsState> emit,
  ) {
    _notifSub?.cancel();
    _notifSub = null;
    _pollTimer?.cancel();
    _pollTimer = null;
    _knownIds = null;
    emit(const PartnerNotificationsState());
  }
}
