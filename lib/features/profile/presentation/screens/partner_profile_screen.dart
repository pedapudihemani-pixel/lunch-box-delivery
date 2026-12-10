import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_confirm_dialog.dart';
import '../../../auth/bloc/partner_auth_bloc.dart';
import '../../../delivery/bloc/delivery_bloc.dart';

class PartnerProfileScreen extends StatelessWidget {
  const PartnerProfileScreen({super.key});

  void _showDetailsSheet(BuildContext context, String title, List<String> rows) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              ...rows.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(r, style: Theme.of(context).textTheme.bodyLarge),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Log Out?',
      message:
          'Are you sure you want to log out from Lunch Box Vizag Partner? Live GPS tracking will stop.',
      confirmLabel: 'Log Out',
      icon: Icons.logout_rounded,
      accentColor: AppColors.danger,
      accentSoftColor: AppColors.dangerSoft,
    );

    if (confirmed && context.mounted) {
      context.read<PartnerAuthBloc>().add(const PartnerLoggedOut());
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final authState = context.watch<PartnerAuthBloc>().state;
    final deliveryState = context.watch<DeliveryBloc>().state;
    final partner = authState.partner;

    final name = partner?.partnerName.isNotEmpty == true
        ? partner!.partnerName
        : 'Delivery Partner';
    final phone = partner?.phone ?? '';
    final email = partner?.email ?? '';
    final avatarUrl = partner?.avatarUrl ?? '';
    final partnerCode = partner?.partnerCode ?? '';
    final zone = partner?.zone ?? '';
    final vehicleType = partner?.vehicleType ?? '';
    final vehicleNumber = partner?.vehicleNumber ?? '';
    final upiId = partner?.upiId ?? '';
    final rating = deliveryState.rating > 0
        ? deliveryState.rating
        : (partner?.rating ?? 0.0);

    final subtitleLine = [
      if (phone.isNotEmpty) phone,
      if (email.isNotEmpty) email,
    ].join(' · ');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            onPressed: () => context
                .read<PartnerAuthBloc>()
                .add(const PartnerProfileRefreshed()),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(6),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.surface,
                    backgroundImage:
                        avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                    child: avatarUrl.isEmpty
                        ? Text(
                            name[0].toUpperCase(),
                            style: textTheme.headlineMedium?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w900,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    name,
                    style: textTheme.titleLarge?.copyWith(color: Colors.white),
                  ),
                  if (partnerCode.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        partnerCode,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ],
                  if (subtitleLine.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitleLine,
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _MiniStat(
                        value: '${deliveryState.todayDeliveries}',
                        label: 'Today Trips',
                      ),
                      _MiniStat(
                        value: '₹${deliveryState.todayEarnings}',
                        label: 'Today Earned',
                      ),
                      _MiniStat(
                        value: rating > 0 ? '${rating.toStringAsFixed(1)} ★' : '—',
                        label: 'Rating',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Read-Only Vehicle & Assigned Zone Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Partner Assignment Details (Admin Managed)',
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Assigned Zone',
                    value: zone.isNotEmpty ? zone : 'Not assigned',
                  ),
                  const Divider(height: 18, color: AppColors.divider),
                  _InfoRow(
                    icon: Icons.two_wheeler_rounded,
                    label: 'Vehicle',
                    value: [
                      if (vehicleType.isNotEmpty) vehicleType,
                      if (vehicleNumber.isNotEmpty) vehicleNumber,
                    ].join(' · ').ifEmpty('Not set'),
                  ),
                  const Divider(height: 18, color: AppColors.divider),
                  _InfoRow(
                    icon: Icons.account_balance_rounded,
                    label: 'UPI ID',
                    value: upiId.isNotEmpty ? upiId : 'Not set',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.cardShadow,
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _ProfileTile(
                      icon: Icons.manage_accounts_outlined,
                      color: AppColors.primary,
                      bgColor: AppColors.primarySoft,
                      title: 'Update Profile Details',
                      subtitle: 'Edit photo, name, email & UPI ID',
                      onTap: () => AppNavigator.openEditProfile(context),
                    ),
                    const Divider(height: 1, color: AppColors.divider),
                    _ProfileTile(
                      icon: Icons.help_outline_rounded,
                      color: AppColors.success,
                      bgColor: AppColors.successSoft,
                      title: 'Help & Support',
                      subtitle: 'Lunch Box Vizag Partner Support',
                      onTap: () => _showDetailsSheet(context, 'Help & Support', [
                        'Email: support@lunchboxvizag.in',
                        if (partnerCode.isNotEmpty) 'Partner Code: $partnerCode',
                        if (zone.isNotEmpty) 'Zone: $zone',
                      ]),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () => _confirmLogout(context),
                icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
                label: Text(
                  'Log Out',
                  style:
                      textTheme.titleMedium?.copyWith(color: AppColors.danger),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.danger),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 10),
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.75),
              ),
        ),
      ],
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final Color bgColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodySmall,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.textMuted,
      ),
    );
  }
}
