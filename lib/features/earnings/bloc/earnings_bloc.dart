import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/api_exception.dart';
import '../../delivery/data/models/delivery_models.dart';
import '../data/partner_earnings_repository.dart';

abstract class EarningsEvent extends Equatable {
  const EarningsEvent();
  @override
  List<Object?> get props => [];
}

class EarningsLoaded extends EarningsEvent {
  const EarningsLoaded({this.period = 'today'});
  final String period;
  @override
  List<Object?> get props => [period];
}

class PayoutWithdrawalRequested extends EarningsEvent {
  const PayoutWithdrawalRequested({
    required this.amount,
    required this.upiId,
  });

  final int amount;
  final String upiId;

  @override
  List<Object?> get props => [amount, upiId];
}

class EarningsCleared extends EarningsEvent {
  const EarningsCleared();
}

class EarningsState extends Equatable {
  const EarningsState({
    this.period = 'today',
    this.summary,
    this.isLoading = false,
    this.isWithdrawing = false,
    this.errorMessage,
    this.successMessage,
  });

  final String period;
  final EarningsSummary? summary;
  final bool isLoading;
  final bool isWithdrawing;
  final String? errorMessage;
  final String? successMessage;

  EarningsState copyWith({
    String? period,
    EarningsSummary? summary,
    bool? isLoading,
    bool? isWithdrawing,
    String? errorMessage,
    bool clearError = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return EarningsState(
      period: period ?? this.period,
      summary: summary ?? this.summary,
      isLoading: isLoading ?? this.isLoading,
      isWithdrawing: isWithdrawing ?? this.isWithdrawing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }

  @override
  List<Object?> get props => [
        period,
        summary,
        isLoading,
        isWithdrawing,
        errorMessage,
        successMessage,
      ];
}

class EarningsBloc extends Bloc<EarningsEvent, EarningsState> {
  EarningsBloc({PartnerEarningsRepository? repository})
      : _repo = repository ?? PartnerEarningsRepository(),
        super(const EarningsState()) {
    on<EarningsLoaded>(_onLoaded);
    on<PayoutWithdrawalRequested>(_onWithdraw);
    on<EarningsCleared>(_onCleared);
  }

  final PartnerEarningsRepository _repo;

  Future<void> _onLoaded(
    EarningsLoaded event,
    Emitter<EarningsState> emit,
  ) async {
    emit(state.copyWith(
      period: event.period,
      isLoading: true,
      clearError: true,
      clearSuccess: true,
    ));
    try {
      final summary = await _repo.getEarnings(event.period);
      emit(state.copyWith(
        isLoading: false,
        summary: summary,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: ApiException.messageOf(e),
      ));
    }
  }

  Future<void> _onWithdraw(
    PayoutWithdrawalRequested event,
    Emitter<EarningsState> emit,
  ) async {
    emit(state.copyWith(
      isWithdrawing: true,
      clearError: true,
      clearSuccess: true,
    ));
    try {
      final res = await _repo.requestWithdrawal(
        amount: event.amount,
        upiId: event.upiId.trim(),
      );
      final refreshed = await _repo.getEarnings(state.period);
      emit(state.copyWith(
        isWithdrawing: false,
        summary: refreshed,
        successMessage: res.message,
      ));
    } catch (e) {
      emit(state.copyWith(
        isWithdrawing: false,
        errorMessage: ApiException.messageOf(e),
      ));
    }
  }

  void _onCleared(
    EarningsCleared event,
    Emitter<EarningsState> emit,
  ) {
    emit(const EarningsState());
  }
}
