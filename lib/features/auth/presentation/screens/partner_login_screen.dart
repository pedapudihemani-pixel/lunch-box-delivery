import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/partner_brand_icon.dart';
import '../../bloc/partner_auth_bloc.dart';

class PartnerLoginScreen extends StatefulWidget {
  const PartnerLoginScreen({super.key});

  @override
  State<PartnerLoginScreen> createState() => _PartnerLoginScreenState();
}

class _PartnerLoginScreenState extends State<PartnerLoginScreen> {
  static const String _dialCode = '+91';
  late final TextEditingController _phoneController;
  final FocusNode _phoneFocus = FocusNode();
  int _digitCount = 0;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController();
  }

  @override
  void dispose() {
    _phoneFocus.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _submitPhone() {
    final digits = _phoneController.text.trim();
    if (digits.length != 10) {
      AppSnackBar.error(context, 'Please enter a valid 10-digit mobile number');
      return;
    }
    _phoneFocus.unfocus();
    context.read<PartnerAuthBloc>().add(
          PartnerPhoneSubmitted(phone: '$_dialCode $digits'),
        );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isSubmitting =
        context.select((PartnerAuthBloc b) => b.state.isSubmitting);
    final canSubmit = _digitCount == 10 && !isSubmitting;

    return DoubleBackExitScope(
      onBackIntercept: () {
        if (_phoneFocus.hasFocus) {
          _phoneFocus.unfocus();
          return true;
        }
        return false;
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: BlocListener<PartnerAuthBloc, PartnerAuthState>(
          listenWhen: (prev, curr) =>
              prev.errorMessage != curr.errorMessage &&
              curr.errorMessage != null,
          listener: (context, state) {
            if (state.errorMessage != null) {
              AppSnackBar.error(context, state.errorMessage!);
            }
          },
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 24),
                        const Center(child: _PartnerAuthHeroGraphic()),
                        const SizedBox(height: 28),

                        Text(
                          'Welcome Back!',
                          textAlign: TextAlign.center,
                          style: textTheme.headlineMedium?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Sign in with your registered partner mobile number',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 30),

                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          height: 54,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: _digitCount > 0
                                  ? AppColors.primary
                                  : AppColors.border,
                              width: _digitCount > 0 ? 1.5 : 1.1,
                            ),
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 14),
                              Icon(
                                Icons.phone_android_rounded,
                                size: 20,
                                color: _digitCount > 0
                                    ? AppColors.primary
                                    : AppColors.textMuted,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                _dialCode,
                                style: textTheme.titleSmall?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 22,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                color: AppColors.border,
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _phoneController,
                                  focusNode: _phoneFocus,
                                  enabled: !isSubmitting,
                                  keyboardType: TextInputType.number,
                                  maxLength: 10,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(10),
                                  ],
                                  onChanged: (val) =>
                                      setState(() => _digitCount = val.length),
                                  onSubmitted: (_) {
                                    if (canSubmit) _submitPhone();
                                  },
                                  style: textTheme.titleSmall?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                  decoration: InputDecoration(
                                    counterText: '',
                                    hintText: 'Enter 10-digit mobile number',
                                    hintStyle: textTheme.bodyMedium?.copyWith(
                                      color: AppColors.textMuted,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 0,
                                    ),
                                    filled: false,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ),
                              if (_digitCount > 0 && !isSubmitting)
                                IconButton(
                                  onPressed: () {
                                    _phoneController.clear();
                                    setState(() => _digitCount = 0);
                                    _phoneFocus.requestFocus();
                                  },
                                  icon: const Icon(
                                    Icons.cancel_rounded,
                                    size: 19,
                                    color: AppColors.textMuted,
                                  ),
                                )
                              else
                                const SizedBox(width: 10),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: canSubmit ? _submitPhone : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              disabledBackgroundColor:
                                  AppColors.primary.withValues(alpha: 0.38),
                              foregroundColor: Colors.white,
                              disabledForegroundColor:
                                  Colors.white.withValues(alpha: 0.9),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                              textStyle: const TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('SEND OTP'),
                          ),
                        ),
                        const SizedBox(height: 28),

                        Text(
                          'Partner accounts are provisioned by Lunch Box Vizag Admin.\nContact operations if your number is not registered.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PartnerAuthHeroGraphic extends StatelessWidget {
  const _PartnerAuthHeroGraphic();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 184,
      height: 146,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 136,
            height: 136,
            decoration: BoxDecoration(
              color: AppColors.primarySoft.withValues(alpha: 0.85),
              shape: BoxShape.circle,
            ),
          ),
          Positioned(
            right: 12,
            top: 10,
            child: Container(
              width: 82,
              height: 102,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 26,
                    height: 6,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    height: 14,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Positioned(
            left: 16,
            bottom: 12,
            child: PartnerBrandIcon(size: 76, showBorder: false),
          ),
        ],
      ),
    );
  }
}
