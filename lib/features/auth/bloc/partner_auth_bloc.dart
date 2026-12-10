import 'dart:async';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/session_store.dart';
import '../../../core/services/fcm_notification_service.dart';
import '../../../core/services/partner_location_service.dart';
import '../../delivery/data/models/delivery_models.dart';
import '../data/partner_auth_repository.dart';

enum PartnerAuthStatus {
  splash,
  unauthenticated,
  otpRequired,
  authenticated,
}

abstract class PartnerAuthEvent extends Equatable {
  const PartnerAuthEvent();
  @override
  List<Object?> get props => [];
}

class PartnerAuthStarted extends PartnerAuthEvent {
  const PartnerAuthStarted();
}

class PartnerSplashCompleted extends PartnerAuthEvent {
  const PartnerSplashCompleted();
}

class PartnerPhoneSubmitted extends PartnerAuthEvent {
  const PartnerPhoneSubmitted({required this.phone});
  final String phone;
  @override
  List<Object?> get props => [phone];
}

class PartnerOtpResent extends PartnerAuthEvent {
  const PartnerOtpResent();
}

class PartnerEditPhoneRequested extends PartnerAuthEvent {
  const PartnerEditPhoneRequested();
}

class PartnerOtpVerified extends PartnerAuthEvent {
  const PartnerOtpVerified(this.otp);
  final String otp;
  @override
  List<Object?> get props => [otp];
}

class PartnerProfileRefreshed extends PartnerAuthEvent {
  const PartnerProfileRefreshed();
}

class PartnerProfileUpdated extends PartnerAuthEvent {
  const PartnerProfileUpdated({
    required this.partnerName,
    required this.email,
    required this.upiId,
    this.avatarFile,
  });

  final String partnerName;
  final String email;
  final String upiId;
  final File? avatarFile;

  @override
  List<Object?> get props => [partnerName, email, upiId, avatarFile?.path];
}

class PartnerLoggedOut extends PartnerAuthEvent {
  const PartnerLoggedOut();
}

class PartnerSessionExpired extends PartnerAuthEvent {
  const PartnerSessionExpired();
}

class PartnerAuthState extends Equatable {
  const PartnerAuthState({
    this.status = PartnerAuthStatus.splash,
    this.partner,
    this.pendingPhone = '',
    this.isSubmitting = false,
    this.errorMessage,
    this.infoMessage,
    this.profileSavedTick = 0,
  });

  final PartnerAuthStatus status;
  final PartnerProfile? partner;
  final String pendingPhone;
  final bool isSubmitting;
  final String? errorMessage;
  final String? infoMessage;
  final int profileSavedTick;

  String get partnerId => partner?.id ?? '';
  String get partnerName => partner?.partnerName ?? '';
  String get phone =>
      partner?.phone.isNotEmpty == true ? partner!.phone : pendingPhone;
  String get email => partner?.email ?? '';
  String get avatarUrl => partner?.avatarUrl ?? '';

  PartnerAuthState copyWith({
    PartnerAuthStatus? status,
    PartnerProfile? partner,
    bool clearPartner = false,
    String? pendingPhone,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
    int? profileSavedTick,
  }) {
    return PartnerAuthState(
      status: status ?? this.status,
      partner: clearPartner ? null : (partner ?? this.partner),
      pendingPhone: pendingPhone ?? this.pendingPhone,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
      profileSavedTick: profileSavedTick ?? this.profileSavedTick,
    );
  }

  @override
  List<Object?> get props => [
        status,
        partner,
        pendingPhone,
        isSubmitting,
        errorMessage,
        infoMessage,
        profileSavedTick,
      ];
}

class PartnerAuthBloc extends Bloc<PartnerAuthEvent, PartnerAuthState> {
  PartnerAuthBloc({PartnerAuthRepository? repository})
      : _repo = repository ?? PartnerAuthRepository(),
        super(const PartnerAuthState()) {
    on<PartnerAuthStarted>(_onStarted);
    on<PartnerSplashCompleted>(_onSplashCompleted);
    on<PartnerPhoneSubmitted>(_onPhoneSubmitted);
    on<PartnerOtpResent>(_onOtpResent);
    on<PartnerEditPhoneRequested>(_onEditPhone);
    on<PartnerOtpVerified>(_onOtpVerified);
    on<PartnerProfileRefreshed>(_onProfileRefreshed);
    on<PartnerProfileUpdated>(_onProfileUpdated);
    on<PartnerLoggedOut>(_onLoggedOut);
    on<PartnerSessionExpired>(_onSessionExpired);

    ApiClient.instance.onSessionExpired = () {
      add(const PartnerSessionExpired());
    };
  }

  final PartnerAuthRepository _repo;
  bool _splashDone = false;
  bool _bootstrapDone = false;
  PartnerProfile? _bootstrappedPartner;

  Future<void> _onStarted(
    PartnerAuthStarted event,
    Emitter<PartnerAuthState> emit,
  ) async {
    await SessionStore.instance.load();

    if (SessionStore.instance.hasSession) {
      try {
        final profile = await _repo.getProfile();
        await SessionStore.instance.savePartnerJson(profile.toJson());
        await _ensureFirebaseSignedIn();
        unawaited(FcmNotificationService.instance.registerCurrentToken());
        _bootstrappedPartner = profile;
      } on ApiException catch (e) {
        if (e.isUnauthorized) {
          await SessionStore.instance.clear();
          _bootstrappedPartner = null;
        } else {
          final cached = SessionStore.instance.partnerJson;
          if (cached != null) {
            _bootstrappedPartner = PartnerProfile.fromJson(cached);
          }
        }
      } catch (_) {
        final cached = SessionStore.instance.partnerJson;
        if (cached != null) {
          _bootstrappedPartner = PartnerProfile.fromJson(cached);
        }
      }
    }

    _bootstrapDone = true;
    if (_splashDone) {
      _emitPostSplash(emit);
      return;
    }

    // Safety fallback timeout in case splash video cannot play on a device/test.
    await Future<void>.delayed(const Duration(milliseconds: 6600));
    if (state.status == PartnerAuthStatus.splash) {
      _splashDone = true;
      _emitPostSplash(emit);
    }
  }

  void _onSplashCompleted(
    PartnerSplashCompleted event,
    Emitter<PartnerAuthState> emit,
  ) {
    _splashDone = true;
    if (_bootstrapDone && state.status == PartnerAuthStatus.splash) {
      _emitPostSplash(emit);
    }
  }

  void _emitPostSplash(Emitter<PartnerAuthState> emit) {
    if (_bootstrappedPartner != null && SessionStore.instance.hasSession) {
      emit(state.copyWith(
        status: PartnerAuthStatus.authenticated,
        partner: _bootstrappedPartner,
        clearError: true,
        clearInfo: true,
      ));
    } else {
      emit(state.copyWith(
        status: PartnerAuthStatus.unauthenticated,
        clearPartner: true,
        clearError: true,
        clearInfo: true,
      ));
    }
  }

  Future<void> _ensureFirebaseSignedIn() async {
    try {
      if (FirebaseAuth.instance.currentUser != null) return;
      final token = await _repo.getFirebaseToken();
      if (token.isNotEmpty) {
        await FirebaseAuth.instance.signInWithCustomToken(token);
      }
    } catch (e) {
      debugPrint('Firebase custom token sign-in skipped: $e');
    }
  }

  Future<void> _onPhoneSubmitted(
    PartnerPhoneSubmitted event,
    Emitter<PartnerAuthState> emit,
  ) async {
    final cleaned = event.phone.trim();
    if (cleaned.length < 10) {
      emit(state.copyWith(
        errorMessage: 'Enter a valid 10-digit mobile number',
        clearInfo: true,
      ));
      return;
    }
    emit(state.copyWith(
      isSubmitting: true,
      pendingPhone: cleaned,
      clearError: true,
      clearInfo: true,
    ));

    try {
      await _repo.sendOtp(cleaned);
      emit(state.copyWith(
        isSubmitting: false,
        pendingPhone: cleaned,
        status: PartnerAuthStatus.otpRequired,
        clearError: true,
        infoMessage: 'OTP sent to $cleaned',
      ));
    } catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        errorMessage: ApiException.messageOf(e),
        clearInfo: true,
      ));
    }
  }

  Future<void> _onOtpResent(
    PartnerOtpResent event,
    Emitter<PartnerAuthState> emit,
  ) async {
    if (state.pendingPhone.isEmpty) return;
    emit(state.copyWith(isSubmitting: true, clearError: true, clearInfo: true));
    try {
      await _repo.sendOtp(state.pendingPhone);
      emit(state.copyWith(
        isSubmitting: false,
        infoMessage: 'OTP resent to ${state.pendingPhone}',
      ));
    } catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        errorMessage: ApiException.messageOf(e),
      ));
    }
  }

  void _onEditPhone(
    PartnerEditPhoneRequested event,
    Emitter<PartnerAuthState> emit,
  ) {
    emit(state.copyWith(
      status: PartnerAuthStatus.unauthenticated,
      isSubmitting: false,
      clearError: true,
      clearInfo: true,
    ));
  }

  Future<void> _onOtpVerified(
    PartnerOtpVerified event,
    Emitter<PartnerAuthState> emit,
  ) async {
    final otp = event.otp.trim();
    if (otp.length != 4) {
      emit(state.copyWith(
        errorMessage: 'Please enter the 4-digit OTP',
        clearInfo: true,
      ));
      return;
    }

    emit(state.copyWith(isSubmitting: true, clearError: true, clearInfo: true));
    try {
      final fcmToken =
          FcmNotificationService.instance.fcmToken ?? SessionStore.instance.fcmToken;
      final result = await _repo.verifyOtp(
        phone: state.pendingPhone,
        otp: otp,
        fcmToken: fcmToken,
      );

      await SessionStore.instance.saveSession(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
        partnerJson: result.rawPartnerJson,
      );

      if (result.firebaseToken.isNotEmpty) {
        try {
          await FirebaseAuth.instance
              .signInWithCustomToken(result.firebaseToken);
        } catch (e) {
          debugPrint('Firebase signInWithCustomToken warning: $e');
        }
      }

      unawaited(FcmNotificationService.instance.registerCurrentToken());

      emit(state.copyWith(
        isSubmitting: false,
        status: PartnerAuthStatus.authenticated,
        partner: result.partner,
        clearError: true,
        clearInfo: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        errorMessage: ApiException.messageOf(e),
        clearInfo: true,
      ));
    }
  }

  Future<void> _onProfileRefreshed(
    PartnerProfileRefreshed event,
    Emitter<PartnerAuthState> emit,
  ) async {
    try {
      final profile = await _repo.getProfile();
      await SessionStore.instance.savePartnerJson(profile.toJson());
      emit(state.copyWith(partner: profile, clearError: true));
    } catch (_) {}
  }

  Future<void> _onProfileUpdated(
    PartnerProfileUpdated event,
    Emitter<PartnerAuthState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearError: true, clearInfo: true));
    try {
      String? uploadedAvatarUrl;
      if (event.avatarFile != null) {
        uploadedAvatarUrl = await _repo.uploadAvatar(event.avatarFile!);
      }

      var updated = await _repo.updateProfile(
        partnerName: event.partnerName.trim(),
        email: event.email.trim(),
        upiId: event.upiId.trim(),
      );
      if (uploadedAvatarUrl != null && uploadedAvatarUrl.isNotEmpty) {
        updated = updated.copyWith(avatarUrl: uploadedAvatarUrl);
      }

      await SessionStore.instance.savePartnerJson(updated.toJson());
      emit(state.copyWith(
        isSubmitting: false,
        partner: updated,
        profileSavedTick: state.profileSavedTick + 1,
        infoMessage: 'Profile updated successfully',
      ));
    } catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        errorMessage: ApiException.messageOf(e),
      ));
    }
  }

  Future<void> _onLoggedOut(
    PartnerLoggedOut event,
    Emitter<PartnerAuthState> emit,
  ) async {
    PartnerLocationService.instance.stop();
    try {
      final fcm =
          FcmNotificationService.instance.fcmToken ?? SessionStore.instance.fcmToken;
      await _repo.logout(fcmToken: fcm);
    } catch (_) {}
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    await SessionStore.instance.clear();
    _bootstrappedPartner = null;
    emit(const PartnerAuthState(
      status: PartnerAuthStatus.unauthenticated,
    ));
  }

  Future<void> _onSessionExpired(
    PartnerSessionExpired event,
    Emitter<PartnerAuthState> emit,
  ) async {
    if (state.status != PartnerAuthStatus.authenticated) return;
    PartnerLocationService.instance.stop();
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    await SessionStore.instance.clear();
    _bootstrappedPartner = null;
    emit(const PartnerAuthState(
      status: PartnerAuthStatus.unauthenticated,
      errorMessage: 'Session expired. Please sign in again.',
    ));
  }
}
