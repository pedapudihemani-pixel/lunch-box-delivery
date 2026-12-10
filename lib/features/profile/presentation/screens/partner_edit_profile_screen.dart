import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_confirm_dialog.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/image_picker_sheet.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../auth/bloc/partner_auth_bloc.dart';

class PartnerEditProfileScreen extends StatefulWidget {
  const PartnerEditProfileScreen({super.key});

  @override
  State<PartnerEditProfileScreen> createState() =>
      _PartnerEditProfileScreenState();
}

class _PartnerEditProfileScreenState extends State<PartnerEditProfileScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _upiCtrl;
  late final String _initialName;
  late final String _initialEmail;
  late final String _initialUpi;
  late final String _initialAvatarUrl;
  File? _pickedAvatarFile;

  bool get _hasUnsavedChanges =>
      _nameCtrl.text.trim() != _initialName ||
      _emailCtrl.text.trim() != _initialEmail ||
      _upiCtrl.text.trim() != _initialUpi ||
      _pickedAvatarFile != null;

  @override
  void initState() {
    super.initState();
    final partner = context.read<PartnerAuthBloc>().state.partner;
    _initialName = partner?.partnerName ?? '';
    _initialEmail = partner?.email ?? '';
    _initialUpi = partner?.upiId ?? '';
    _initialAvatarUrl = partner?.avatarUrl ?? '';
    _nameCtrl = TextEditingController(text: _initialName);
    _emailCtrl = TextEditingController(text: _initialEmail);
    _upiCtrl = TextEditingController(text: _initialUpi);
  }

  Future<void> _handleBackNavigation() async {
    if (!_hasUnsavedChanges) {
      if (mounted) Navigator.of(context).pop();
      return;
    }

    final discard = await AppConfirmDialog.show(
      context,
      title: 'Discard changes?',
      message:
          'You have unsaved profile edits. Are you sure you want to leave?',
      confirmLabel: 'Discard',
      cancelLabel: 'Keep Editing',
      icon: Icons.edit_off_rounded,
      accentColor: AppColors.danger,
      accentSoftColor: AppColors.dangerSoft,
    );

    if (discard && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _upiCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final file = await showImageSourcePicker(
      context,
      title: 'Update Partner Photo',
    );
    if (file != null && mounted) {
      setState(() => _pickedAvatarFile = file);
    }
  }

  void _save() {
    if (_nameCtrl.text.trim().isEmpty) {
      AppSnackBar.error(context, 'Please enter your full name');
      return;
    }
    context.read<PartnerAuthBloc>().add(
          PartnerProfileUpdated(
            partnerName: _nameCtrl.text,
            email: _emailCtrl.text,
            upiId: _upiCtrl.text,
            avatarFile: _pickedAvatarFile,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final authState = context.watch<PartnerAuthBloc>().state;
    final partner = authState.partner;
    final isSubmitting = authState.isSubmitting;

    ImageProvider? avatarProvider;
    if (_pickedAvatarFile != null) {
      avatarProvider = FileImage(_pickedAvatarFile!);
    } else if (_initialAvatarUrl.isNotEmpty) {
      avatarProvider = NetworkImage(_initialAvatarUrl);
    }

    return PopScope(
      canPop: !_hasUnsavedChanges && !isSubmitting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !isSubmitting) _handleBackNavigation();
      },
      child: BlocListener<PartnerAuthBloc, PartnerAuthState>(
        listenWhen: (prev, curr) =>
            prev.profileSavedTick != curr.profileSavedTick ||
            (prev.errorMessage != curr.errorMessage &&
                curr.errorMessage != null),
        listener: (context, state) {
          if (state.errorMessage != null) {
            AppSnackBar.error(context, state.errorMessage!);
          } else {
            AppSnackBar.success(context, 'Profile updated successfully');
            Navigator.of(context).pop();
          }
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('Edit Profile'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: isSubmitting ? null : _handleBackNavigation,
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: isSubmitting ? null : _pickPhoto,
                        child: Stack(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.primary,
                                  width: 2.2,
                                ),
                              ),
                              child: CircleAvatar(
                                radius: 50,
                                backgroundColor: AppColors.primarySoft,
                                backgroundImage: avatarProvider,
                                child: avatarProvider == null
                                    ? Text(
                                        (_nameCtrl.text.isNotEmpty
                                                ? _nameCtrl.text[0]
                                                : 'P')
                                            .toUpperCase(),
                                        style:
                                            textTheme.headlineMedium?.copyWith(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                            Positioned(
                              right: 2,
                              bottom: 2,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2.5,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.camera_alt_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: isSubmitting ? null : _pickPhoto,
                        child: Text(
                          'Change Profile Photo',
                          style: textTheme.titleSmall?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PartnerField(
                        label: 'Full Name',
                        hint: 'Enter your full name',
                        icon: Icons.person_outline_rounded,
                        controller: _nameCtrl,
                        enabled: !isSubmitting,
                        onChanged: () => setState(() {}),
                      ),
                      const SizedBox(height: 16),
                      _PartnerField(
                        label: 'Email Address',
                        hint: 'Enter your email address',
                        icon: Icons.email_outlined,
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        enabled: !isSubmitting,
                        onChanged: () => setState(() {}),
                      ),
                      const SizedBox(height: 16),
                      _PartnerField(
                        label: 'UPI ID (for Payouts)',
                        hint: 'e.g. yourname@oksbi',
                        icon: Icons.account_balance_rounded,
                        controller: _upiCtrl,
                        keyboardType: TextInputType.emailAddress,
                        enabled: !isSubmitting,
                        onChanged: () => setState(() {}),
                      ),
                      const SizedBox(height: 16),
                      _ReadOnlyInfoField(
                        label: 'Registered Phone (Read-only)',
                        value: partner?.phone ?? '',
                        icon: Icons.phone_outlined,
                      ),
                      const SizedBox(height: 12),
                      _ReadOnlyInfoField(
                        label: 'Zone & Vehicle (Admin Managed)',
                        value: [
                          if (partner?.zone.isNotEmpty == true) partner!.zone,
                          if (partner?.vehicleType.isNotEmpty == true)
                            partner!.vehicleType,
                          if (partner?.vehicleNumber.isNotEmpty == true)
                            partner!.vehicleNumber,
                        ].join(' · '),
                        icon: Icons.two_wheeler_rounded,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: isSubmitting ? 'Saving...' : 'Save Changes',
                  onPressed: isSubmitting ? null : _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadOnlyInfoField extends StatelessWidget {
  const _ReadOnlyInfoField({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: AppColors.background.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.textMuted, size: 19),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  value.isNotEmpty ? value : 'Not set',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PartnerField extends StatelessWidget {
  const _PartnerField({
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    required this.onChanged,
    this.keyboardType,
    this.enabled = true,
  });

  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final VoidCallback onChanged;
  final TextInputType? keyboardType;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          enabled: enabled,
          keyboardType: keyboardType,
          onChanged: (_) => onChanged(),
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
            suffixIcon: (controller.text.isNotEmpty && enabled)
                ? IconButton(
                    onPressed: () {
                      controller.clear();
                      onChanged();
                    },
                    icon: const Icon(
                      Icons.cancel_rounded,
                      color: AppColors.textMuted,
                      size: 19,
                    ),
                  )
                : null,
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 13,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
