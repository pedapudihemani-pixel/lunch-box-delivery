import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/partner_brand_icon.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/vizag_map_view.dart';
import '../../../auth/bloc/partner_auth_bloc.dart';
import '../../../notifications/bloc/partner_notifications_bloc.dart';
import '../../bloc/delivery_bloc.dart';
import '../../data/models/delivery_models.dart';

class PartnerDashboardScreen extends StatelessWidget {
  const PartnerDashboardScreen({super.key});

  void _toggleDuty(BuildContext context, bool value) {
    context.read<DeliveryBloc>().add(PartnerOnlineToggled(value));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final authState = context.watch<PartnerAuthBloc>().state;
    final partner = authState.partner;
    final firstName = partner?.firstName ?? 'Partner';
    final avatarUrl = partner?.avatarUrl ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocBuilder<DeliveryBloc, DeliveryState>(
        builder: (context, state) {
          final newAssignments = state.newAssignments;
          final activeOrders = state.activeOrders;
          final zoneLabel = state.zone.isNotEmpty
              ? state.zone
              : (partner?.zone ?? '');
          final ratingValue = state.rating > 0
              ? state.rating
              : (partner?.rating ?? 0.0);

          return Stack(
            children: [
              // Full-screen Real-Time Map with real API demand zones
              Positioned.fill(
                child: VizagMapView(
                  isOnline: state.isOnline,
                  demandZones: state.demandZones,
                  zoneName: zoneLabel,
                ),
              ),

              // Floating Top Bar
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  child: Row(
                    children: [
                      const PartnerBrandIcon(size: 38, showBorder: false),
                      const SizedBox(width: 6),
                      _DutyTogglePill(
                        isOnDuty: state.isOnline,
                        isBusy: state.isMutating,
                        onToggle: (v) => _toggleDuty(context, v),
                      ),
                      const Spacer(),
                      // Today's Earnings floating pill
                      Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: AppColors.cardShadow,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.account_balance_wallet_rounded,
                              color: AppColors.accent,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '₹${state.todayEarnings}',
                              style: textTheme.bodySmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Notification Bell
                      InkWell(
                        onTap: () => AppNavigator.openNotifications(context),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.surface.withValues(alpha: 0.96),
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.border),
                            boxShadow: AppColors.cardShadow,
                          ),
                          child: BlocBuilder<PartnerNotificationsBloc,
                              PartnerNotificationsState>(
                            builder: (context, notifState) {
                              final unread = notifState.unreadCount;
                              return Stack(
                                alignment: Alignment.center,
                                children: [
                                  const Icon(
                                    Icons.notifications_none_rounded,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                  if (unread > 0)
                                    Positioned(
                                      top: 5,
                                      right: 5,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 1,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.coral,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          unread > 9 ? '9+' : '$unread',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom Sheet with Assignments, Active Trips, and Today Stats
              Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.62,
                  ),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.textPrimary.withValues(alpha: 0.1),
                          blurRadius: 24,
                          offset: const Offset(0, -6),
                        ),
                      ],
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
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
                          const SizedBox(height: 12),

                          // Partner Greeting Row
                          Row(
                            children: [
                              Stack(
                                children: [
                                  CircleAvatar(
                                    radius: 21,
                                    backgroundColor: AppColors.primarySoft,
                                    backgroundImage: avatarUrl.isNotEmpty
                                        ? NetworkImage(avatarUrl)
                                        : null,
                                    child: avatarUrl.isEmpty
                                        ? Text(
                                            firstName[0].toUpperCase(),
                                            style: textTheme.titleMedium
                                                ?.copyWith(
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          )
                                        : null,
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      width: 11,
                                      height: 11,
                                      decoration: BoxDecoration(
                                        color: state.isOnline
                                            ? AppColors.success
                                            : AppColors.textMuted,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Hello, $firstName!',
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        Icon(
                                          state.isOnline
                                              ? Icons.location_on_rounded
                                              : Icons.wifi_off_rounded,
                                          size: 13,
                                          color: state.isOnline
                                              ? AppColors.primary
                                              : AppColors.textMuted,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            state.isOnline
                                                ? (zoneLabel.isNotEmpty
                                                    ? '$zoneLabel · On Duty'
                                                    : 'On Duty · Ready for assignments')
                                                : 'Off Duty · Go On Duty to receive orders',
                                            style:
                                                textTheme.bodySmall?.copyWith(
                                              color: state.isOnline
                                                  ? AppColors.primary
                                                  : AppColors.textMuted,
                                              fontWeight: FontWeight.w700,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => context
                                    .read<DeliveryBloc>()
                                    .add(const DeliveryDashboardRefreshed()),
                                tooltip: 'Refresh',
                                icon: state.isLoadingDashboard
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.refresh_rounded,
                                        size: 20,
                                        color: AppColors.primary,
                                      ),
                              ),
                              if (ratingValue > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.accentSoft,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.star_rounded,
                                        size: 14,
                                        color: AppColors.accent,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        ratingValue.toStringAsFixed(1),
                                        style: textTheme.labelSmall?.copyWith(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // NEW ASSIGNMENTS (Accept Only — NO reject button)
                          if (newAssignments.isNotEmpty) ...[
                            _SectionHeader(
                              title: 'New Assignments',
                              count: newAssignments.length,
                              badgeColor: AppColors.accent,
                              badgeBg: AppColors.accentSoft,
                              hint: 'Accept to start',
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 132,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: newAssignments.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (context, index) {
                                  final order = newAssignments[index];
                                  return _AssignmentCard(
                                    order: order,
                                    isBusy: state.isMutating,
                                    onTapCard: () => context
                                        .read<DeliveryBloc>()
                                        .add(DeliveryOrderOpened(order.orderId)),
                                    onAccept: () => context
                                        .read<DeliveryBloc>()
                                        .add(
                                          DeliveryOrderAccepted(order.orderId),
                                        ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // ACTIVE TRIPS (Supports multiple school-batched orders)
                          if (activeOrders.isNotEmpty) ...[
                            _SectionHeader(
                              title: 'Active Trips',
                              count: activeOrders.length,
                              badgeColor: AppColors.success,
                              badgeBg: AppColors.successSoft,
                              hint: 'Tap to resume',
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 118,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: activeOrders.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (context, index) {
                                  final order = activeOrders[index];
                                  return _ActiveTripMiniCard(
                                    order: order,
                                    onTap: () => context
                                        .read<DeliveryBloc>()
                                        .add(DeliveryOrderOpened(order.orderId)),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          if (newAssignments.isEmpty && activeOrders.isEmpty) ...[
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    state.isOnline
                                        ? Icons.hourglass_top_rounded
                                        : Icons.power_settings_new_rounded,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      state.isOnline
                                          ? 'No assignments yet. You will be alerted as soon as Admin assigns a lunch box batch.'
                                          : 'You are currently Off Duty. Toggle On Duty to start receiving assignments.',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.textSecondary,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // Today's KPI Strip
                          Row(
                            children: [
                              Expanded(
                                child: _SummaryBox(
                                  icon: Icons.inventory_2_rounded,
                                  value: '${state.todayPickups}',
                                  label: 'Pickups',
                                  color: AppColors.primary,
                                  bgColor: AppColors.primarySoft,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _SummaryBox(
                                  icon: Icons.check_circle_rounded,
                                  value: '${state.todayDeliveries}',
                                  label: 'Delivered',
                                  color: AppColors.accent,
                                  bgColor: AppColors.accentSoft,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _SummaryBox(
                                  icon: Icons.account_balance_wallet_rounded,
                                  value: '₹${state.todayEarnings}',
                                  label: 'Earned',
                                  color: AppColors.success,
                                  bgColor: AppColors.successSoft,
                                ),
                              ),
                            ],
                          ),

                          if (!state.isOnline) ...[
                            const SizedBox(height: 12),
                            PrimaryButton(
                              label: 'Go On Duty',
                              icon: Icons.power_settings_new_rounded,
                              backgroundColor: AppColors.primary,
                              height: 48,
                              onPressed: state.isMutating
                                  ? null
                                  : () => _toggleDuty(context, true),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.count,
    required this.badgeColor,
    required this.badgeBg,
    required this.hint,
  });

  final String title;
  final int count;
  final Color badgeColor;
  final Color badgeBg;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(
              title,
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(width: 7),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '$count',
                style: textTheme.labelSmall?.copyWith(
                  color: badgeColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        Text(
          hint,
          style: textTheme.labelSmall?.copyWith(
            color: AppColors.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _DutyTogglePill extends StatelessWidget {
  const _DutyTogglePill({
    required this.isOnDuty,
    required this.isBusy,
    required this.onToggle,
  });

  final bool isOnDuty;
  final bool isBusy;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: isBusy ? null : () => onToggle(!isOnDuty),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isOnDuty ? AppColors.success : AppColors.border,
            width: 1.2,
          ),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: isOnDuty ? AppColors.success : AppColors.textMuted,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              isOnDuty ? 'On Duty' : 'Off Duty',
              style: textTheme.bodySmall?.copyWith(
                color: isOnDuty ? AppColors.success : AppColors.textSecondary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 7),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 30,
              height: 17,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: isOnDuty
                    ? AppColors.success
                    : AppColors.textMuted.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(6),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment:
                    isOnDuty ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 13,
                  height: 13,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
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

class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({
    required this.order,
    required this.isBusy,
    required this.onTapCard,
    required this.onAccept,
  });

  final DeliveryOrder order;
  final bool isBusy;
  final VoidCallback onTapCard;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTapCard,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: 266,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: AppColors.accent.withValues(alpha: 0.55),
              width: 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    '#${order.orderId}',
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (order.timeSlot.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentSoft,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        order.timeSlot,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '₹${order.partnerEarnings}',
                      style: textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                '${order.pickupAddress.displayTitle} → ${order.dropAddress.displayTitle}',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Row(
                children: [
                  _BatchMetaChip(
                    icon: Icons.inventory_2_outlined,
                    label: '${order.boxCount} ${order.boxCount == 1 ? 'Box' : 'Boxes'}',
                  ),
                  const SizedBox(width: 6),
                  _BatchMetaChip(
                    icon: Icons.route_rounded,
                    label: '${order.distanceKm.toStringAsFixed(1)} km',
                  ),
                  const Spacer(),
                  SizedBox(
                    height: 30,
                    child: ElevatedButton(
                      onPressed: isBusy ? null : onAccept,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        minimumSize: const Size(0, 30),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      child: const Text('Accept'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveTripMiniCard extends StatelessWidget {
  const _ActiveTripMiniCard({
    required this.order,
    required this.onTap,
  });

  final DeliveryOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isPickup = order.isArrivingPickup;

    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: 256,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    '#${order.orderId}',
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isPickup
                          ? AppColors.primarySoft
                          : AppColors.successSoft,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isPickup ? 'Pickup' : 'Delivering',
                      style: textTheme.labelSmall?.copyWith(
                        color: isPickup ? AppColors.primary : AppColors.success,
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '₹${order.partnerEarnings}',
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Text(
                '${order.pickupAddress.displayTitle} → ${order.dropAddress.displayTitle}',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Row(
                children: [
                  _BatchMetaChip(
                    icon: Icons.inventory_2_outlined,
                    label: '${order.boxCount} ${order.boxCount == 1 ? 'Box' : 'Boxes'}',
                  ),
                  const SizedBox(width: 6),
                  _BatchMetaChip(
                    icon: Icons.route_rounded,
                    label: '${order.distanceKm.toStringAsFixed(1)} km',
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BatchMetaChip extends StatelessWidget {
  const _BatchMetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 10.5,
                ),
          ),
        ],
      ),
    );
  }
}

class _SummaryBox extends StatelessWidget {
  const _SummaryBox({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.bgColor,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  value,
                  style: textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
