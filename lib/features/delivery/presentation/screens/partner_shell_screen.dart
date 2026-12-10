import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../../core/services/fcm_notification_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/animated_bottom_nav_bar.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../earnings/bloc/earnings_bloc.dart';
import '../../../earnings/presentation/screens/earnings_screen.dart';
import '../../../orders/presentation/screens/partner_orders_screen.dart';
import '../../../profile/presentation/screens/partner_profile_screen.dart';
import '../../bloc/delivery_bloc.dart';
import '../../data/models/delivery_models.dart';
import 'active_delivery_flow_screen.dart';
import 'partner_dashboard_screen.dart';

class PartnerShellScreen extends StatefulWidget {
  const PartnerShellScreen({super.key});

  @override
  State<PartnerShellScreen> createState() => _PartnerShellScreenState();
}

class _PartnerShellScreenState extends State<PartnerShellScreen> {
  int _selectedIndex = 0;
  StreamSubscription<IncomingPartnerPush>? _pushSub;
  final Set<String> _alertedOrderIds = <String>{};
  bool _seededInitialAssignments = false;
  bool _showingAssignmentDialog = false;

  static const _pages = [
    PartnerDashboardScreen(),
    EarningsScreen(),
    PartnerOrdersScreen(),
    PartnerProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _pushSub = FcmNotificationService.instance.alertsStream.listen((push) {
      if (!mounted) return;
      if (push.type == 'assignment' || push.type == 'order_update') {
        context.read<DeliveryBloc>().add(const DeliveryDashboardRefreshed());
      } else if (push.type == 'payout') {
        final period = context.read<EarningsBloc>().state.period;
        context.read<EarningsBloc>().add(EarningsLoaded(period: period));
        context.read<DeliveryBloc>().add(const DeliveryHistoryLoaded());
      }
    });
  }

  @override
  void dispose() {
    _pushSub?.cancel();
    super.dispose();
  }

  Future<void> _playAssignmentAlertSound(DeliveryOrder order) async {
    unawaited(
      FcmNotificationService.instance.showLocalNotification(
        title: 'New Delivery Assigned #${order.orderId}',
        body:
            '${order.pickupAddress.label} → ${order.dropAddress.label} (${order.boxCount} ${order.boxCount == 1 ? 'box' : 'boxes'})',
      ),
    );
    try {
      await SystemSound.play(SystemSoundType.alert);
      await HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 350));
      await SystemSound.play(SystemSoundType.alert);
      await HapticFeedback.heavyImpact();
    } catch (_) {}
  }

  Future<void> _showNewAssignmentPopup(DeliveryOrder order) async {
    if (!mounted || _showingAssignmentDialog) return;
    _showingAssignmentDialog = true;
    unawaited(_playAssignmentAlertSound(order));

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogCtx) {
          final textTheme = Theme.of(dialogCtx).textTheme;
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.notifications_active_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'New Delivery Assigned!',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '#${order.orderId} · ${order.boxCount} ${order.boxCount == 1 ? 'Box' : 'Boxes'}',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PICKUP',
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        order.pickupAddress.label,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'DROP',
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.coral,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        order.dropAddress.label,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (order.recipientName.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Recipient: ${order.recipientName} · Earn ₹${order.partnerEarnings}',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                        child: const Text('Later'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                        ),
                        onPressed: () {
                          Navigator.of(dialogCtx).pop();
                          context
                              .read<DeliveryBloc>()
                              .add(DeliveryOrderAccepted(order.orderId));
                        },
                        child: const Text('Accept & Start'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    } finally {
      _showingAssignmentDialog = false;
    }
  }

  void _checkNewAssignments(DeliveryState state) {
    if (!_seededInitialAssignments) {
      if (!state.isLoadingDashboard) {
        _seededInitialAssignments = true;
        for (final o in state.newAssignments) {
          _alertedOrderIds.add(o.orderId);
        }
      }
      return;
    }

    for (final order in state.newAssignments) {
      if (_alertedOrderIds.add(order.orderId)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_showNewAssignmentPopup(order));
        });
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DeliveryBloc, DeliveryState>(
      listenWhen: (prev, curr) =>
          (prev.errorMessage != curr.errorMessage &&
              curr.errorMessage != null) ||
          (prev.infoMessage != curr.infoMessage && curr.infoMessage != null) ||
          prev.newAssignments != curr.newAssignments ||
          prev.isLoadingDashboard != curr.isLoadingDashboard,
      listener: (context, state) {
        if (state.errorMessage != null) {
          AppSnackBar.error(context, state.errorMessage!);
        } else if (state.infoMessage != null) {
          AppSnackBar.success(context, state.infoMessage!);
        }
        _checkNewAssignments(state);
      },
      builder: (context, deliveryState) {
        final Widget content = deliveryState.showingActiveFlow
            ? const ActiveDeliveryFlowScreen()
            : DoubleBackExitScope(
                onBackIntercept: () {
                  if (_selectedIndex != 0) {
                    setState(() => _selectedIndex = 0);
                    return true;
                  }
                  return false;
                },
                child: Scaffold(
                  body: IndexedStack(index: _selectedIndex, children: _pages),
                  bottomNavigationBar: AnimatedBottomNavBar(
                    selectedIndex: _selectedIndex,
                    onTap: (index) {
                      setState(() => _selectedIndex = index);
                      if (index == 1) {
                        final period =
                            context.read<EarningsBloc>().state.period;
                        context
                            .read<EarningsBloc>()
                            .add(EarningsLoaded(period: period));
                      } else if (index == 2) {
                        context
                            .read<DeliveryBloc>()
                            .add(const DeliveryHistoryLoaded());
                      }
                    },
                    items: const [
                      AnimatedNavItem(
                        label: 'Home',
                        icon: Icons.home_outlined,
                        activeIcon: Icons.home_rounded,
                      ),
                      AnimatedNavItem(
                        label: 'Earnings',
                        icon: Icons.account_balance_wallet_outlined,
                        activeIcon: Icons.account_balance_wallet_rounded,
                      ),
                      AnimatedNavItem(
                        label: 'Orders',
                        icon: Icons.receipt_long_outlined,
                        activeIcon: Icons.receipt_long_rounded,
                      ),
                      AnimatedNavItem(
                        label: 'Profile',
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                      ),
                    ],
                  ),
                ),
              );

        return content;
      },
    );
  }
}
