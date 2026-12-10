import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/services/firestore_delivery_service.dart';
import '../data/partner_chat_repository.dart';

class PartnerChatMessage extends Equatable {
  const PartnerChatMessage({
    required this.id,
    required this.text,
    required this.isFromPartner,
    required this.senderName,
    required this.timeLabel,
    required this.sentAtMs,
  });

  final String id;
  final String text;
  final bool isFromPartner;
  final String senderName;
  final String timeLabel;
  final int sentAtMs;

  @override
  List<Object?> get props =>
      [id, text, isFromPartner, senderName, timeLabel, sentAtMs];
}

abstract class PartnerChatEvent extends Equatable {
  const PartnerChatEvent();
  @override
  List<Object?> get props => [];
}

class PartnerChatOrderBound extends PartnerChatEvent {
  const PartnerChatOrderBound({
    required this.orderId,
    this.customerName = '',
    this.customerPhone = '',
  });

  final String orderId;
  final String customerName;
  final String customerPhone;

  @override
  List<Object?> get props => [orderId, customerName, customerPhone];
}

class PartnerMessageSent extends PartnerChatEvent {
  const PartnerMessageSent(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

class _PartnerChatRemoteSynced extends PartnerChatEvent {
  const _PartnerChatRemoteSynced(this.remoteMessages);
  final List<PartnerChatMessage> remoteMessages;
  @override
  List<Object?> get props => [remoteMessages];
}

class PartnerChatMarkedRead extends PartnerChatEvent {
  const PartnerChatMarkedRead();
}

class PartnerChatCleared extends PartnerChatEvent {
  const PartnerChatCleared();
}

class PartnerChatState extends Equatable {
  const PartnerChatState({
    this.messages = const [],
    this.orderId = '',
    this.customerName = '',
    this.customerPhone = '',
    this.unreadCount = 0,
    this.isSending = false,
    this.errorMessage,
  });

  final List<PartnerChatMessage> messages;
  final String orderId;
  final String customerName;
  final String customerPhone;
  final int unreadCount;
  final bool isSending;
  final String? errorMessage;

  PartnerChatState copyWith({
    List<PartnerChatMessage>? messages,
    String? orderId,
    String? customerName,
    String? customerPhone,
    int? unreadCount,
    bool? isSending,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PartnerChatState(
      messages: messages ?? this.messages,
      orderId: orderId ?? this.orderId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      unreadCount: unreadCount ?? this.unreadCount,
      isSending: isSending ?? this.isSending,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        messages,
        orderId,
        customerName,
        customerPhone,
        unreadCount,
        isSending,
        errorMessage,
      ];
}

class PartnerChatBloc extends Bloc<PartnerChatEvent, PartnerChatState> {
  PartnerChatBloc({PartnerChatRepository? repository})
      : _repo = repository ?? PartnerChatRepository(),
        super(const PartnerChatState()) {
    on<PartnerChatOrderBound>(_onOrderBound);
    on<PartnerMessageSent>(_onSent);
    on<_PartnerChatRemoteSynced>(_onRemoteSynced);
    on<PartnerChatMarkedRead>(_onRead);
    on<PartnerChatCleared>(_onCleared);
  }

  final PartnerChatRepository _repo;
  StreamSubscription<List<Map<String, dynamic>>>? _chatSub;
  Timer? _pollTimer;

  @override
  Future<void> close() {
    _chatSub?.cancel();
    _pollTimer?.cancel();
    return super.close();
  }

  String _formatMs(int? ms) {
    final dt = ms != null
        ? DateTime.fromMillisecondsSinceEpoch(ms)
        : DateTime.now();
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final amPm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$min $amPm';
  }

  List<PartnerChatMessage> _parseList(List<Map<String, dynamic>> docs) {
    final parsed = docs.map((d) {
      final ms = (d['sentAtMs'] as num?)?.toInt() ?? 0;
      return PartnerChatMessage(
        id: d['id']?.toString() ?? '',
        text: d['text']?.toString() ?? '',
        isFromPartner: d['senderRole']?.toString() == 'partner',
        senderName: d['senderName']?.toString() ?? '',
        timeLabel: _formatMs(ms > 0 ? ms : null),
        sentAtMs: ms,
      );
    }).toList();
    parsed.sort((a, b) => a.sentAtMs.compareTo(b.sentAtMs));
    return parsed;
  }

  Future<void> _onOrderBound(
    PartnerChatOrderBound event,
    Emitter<PartnerChatState> emit,
  ) async {
    if (event.orderId.isEmpty) return;
    final switchingOrder = state.orderId != event.orderId;
    emit(state.copyWith(
      orderId: event.orderId,
      customerName: event.customerName.isNotEmpty
          ? event.customerName
          : state.customerName,
      customerPhone: event.customerPhone.isNotEmpty
          ? event.customerPhone
          : state.customerPhone,
      messages: switchingOrder ? const [] : state.messages,
      unreadCount: switchingOrder ? 0 : state.unreadCount,
      clearError: true,
    ));

    _chatSub?.cancel();
    _pollTimer?.cancel();
    _chatSub = FirestoreDeliveryService.instance
        .watchChatMessages(event.orderId)
        .listen((docs) {
      if (docs.isEmpty) return;
      add(_PartnerChatRemoteSynced(_parseList(docs)));
    });
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (state.orderId.isEmpty) return;
      try {
        final list = await _repo.getMessages(state.orderId);
        add(_PartnerChatRemoteSynced(_parseList(list)));
      } catch (_) {}
    });

    try {
      final initial = await _repo.getMessages(event.orderId);
      add(_PartnerChatRemoteSynced(_parseList(initial)));
    } catch (_) {}
  }

  void _onRemoteSynced(
    _PartnerChatRemoteSynced event,
    Emitter<PartnerChatState> emit,
  ) {
    final prevIds = state.messages.map((m) => m.id).toSet();
    var newIncoming = 0;
    if (prevIds.isNotEmpty) {
      for (final m in event.remoteMessages) {
        if (!m.isFromPartner && !prevIds.contains(m.id)) {
          newIncoming++;
        }
      }
    }
    emit(state.copyWith(
      messages: event.remoteMessages,
      unreadCount: state.unreadCount + newIncoming,
    ));
  }

  Future<void> _onSent(
    PartnerMessageSent event,
    Emitter<PartnerChatState> emit,
  ) async {
    final trimmed = event.text.trim();
    if (trimmed.isEmpty || state.orderId.isEmpty) return;

    emit(state.copyWith(isSending: true, clearError: true));
    try {
      final sent = await _repo.sendMessage(
        orderId: state.orderId,
        text: trimmed,
      );
      final ms = (sent['sentAtMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch;
      final msg = PartnerChatMessage(
        id: sent['id']?.toString() ?? 'msg_$ms',
        text: sent['text']?.toString() ?? trimmed,
        isFromPartner: true,
        senderName: sent['senderName']?.toString() ?? '',
        timeLabel: _formatMs(ms),
        sentAtMs: ms,
      );
      final exists = state.messages.any((m) => m.id == msg.id);
      emit(state.copyWith(
        isSending: false,
        messages: exists ? state.messages : [...state.messages, msg],
      ));
    } catch (e) {
      emit(state.copyWith(
        isSending: false,
        errorMessage: ApiException.messageOf(e),
      ));
    }
  }

  Future<void> _onRead(
    PartnerChatMarkedRead event,
    Emitter<PartnerChatState> emit,
  ) async {
    emit(state.copyWith(unreadCount: 0));
    if (state.orderId.isEmpty) return;
    try {
      await _repo.markRead(state.orderId);
    } catch (_) {}
  }

  void _onCleared(
    PartnerChatCleared event,
    Emitter<PartnerChatState> emit,
  ) {
    _chatSub?.cancel();
    _chatSub = null;
    emit(const PartnerChatState());
  }
}
