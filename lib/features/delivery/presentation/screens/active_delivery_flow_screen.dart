import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/otp_input_row.dart';
import '../../../../core/widgets/partner_brand_icon.dart';
import '../../../../core/widgets/partner_route_map.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/slide_to_action_button.dart';
import '../../../chat/bloc/partner_chat_bloc.dart';
import '../../bloc/delivery_bloc.dart';
import '../../data/models/delivery_models.dart';

class ActiveDeliveryFlowScreen extends StatelessWidget {
  const ActiveDeliveryFlowScreen({super.key});

  String _titleForOrder(DeliveryOrder? order, DeliveryOrder? completed) {
    if (completed != null) return 'Delivery Completed';
    if (order == null) return 'Active Delivery';
    if (order.isAssigned) return 'New Assignment';
    if (order.isArrivingPickup) return 'Pickup Lunch Box';
    if (order.isInTransit) return 'Deliver Lunch Box';
    return 'Delivery';
  }

  Future<void> _dialPhone(BuildContext context, String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) {
      AppSnackBar.error(context, 'Customer phone number unavailable');
      return;
    }
    final uri = Uri(scheme: 'tel', path: cleaned);
    final launched = await launchUrl(uri);
    if (!launched && context.mounted) {
      AppSnackBar.error(context, 'Could not open phone dialer');
    }
  }

  Future<void> _openGoogleMaps(
    BuildContext context,
    OrderAddress address,
  ) async {
    if (!address.hasCoordinates) {
      AppSnackBar.error(context, 'Location coordinates unavailable');
      return;
    }
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${address.lat},${address.lng}&travelmode=driving',
    );
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      AppSnackBar.error(context, 'Could not open Google Maps');
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DeliveryBloc, DeliveryState>(
      builder: (context, state) {
        final order = state.selectedOrder;
        final completed = state.completedOrderSummary;

        void handleBack() {
          context.read<DeliveryBloc>().add(const DeliveryActiveClosed());
        }

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) handleBack();
          },
          child: Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              title: Text(_titleForOrder(order, completed)),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: handleBack,
              ),
              actions: [
                if (order != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '#${order.orderId}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            body: SafeArea(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                child: completed != null
                    ? _DeliveryCompletedStep(
                        order: completed,
                        earnedAmount: state.lastEarnedAmount,
                        handedOverTo: state.lastHandedOverTo,
                        todayEarnings: state.todayEarnings,
                        todayDeliveries: state.todayDeliveries,
                      )
                    : order == null
                        ? const SizedBox.shrink()
                        : order.isAssigned
                            ? _AssignmentDetailStep(
                                order: order,
                                isMutating: state.isMutating,
                              )
                            : order.isArrivingPickup
                                ? _PickupLegStep(
                                    key: ValueKey('pickup_${order.orderId}'),
                                    order: order,
                                    isMutating: state.isMutating,
                                    onCall: () => _dialPhone(
                                      context,
                                      order.customerPhone,
                                    ),
                                    onOpenMaps: () => _openGoogleMaps(
                                      context,
                                      order.pickupAddress,
                                    ),
                                    onChat: () => AppNavigator.openChat(
                                      context,
                                      order: order,
                                    ),
                                  )
                                : _DropLegStep(
                                    key: ValueKey('drop_${order.orderId}'),
                                    order: order,
                                    isMutating: state.isMutating,
                                    onCall: () => _dialPhone(
                                      context,
                                      order.recipientPhone.isNotEmpty
                                          ? order.recipientPhone
                                          : order.customerPhone,
                                    ),
                                    onOpenMaps: () => _openGoogleMaps(
                                      context,
                                      order.dropAddress,
                                    ),
                                    onChat: () => AppNavigator.openChat(
                                      context,
                                      order: order,
                                    ),
                                  ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// New assignment view — ACCEPT ONLY (no reject/decline button).
class _AssignmentDetailStep extends StatelessWidget {
  const _AssignmentDetailStep({
    required this.order,
    required this.isMutating,
  });

  final DeliveryOrder order;
  final bool isMutating;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final initials = order.customerName
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0])
        .join()
        .toUpperCase();

    return Column(
      key: ValueKey('assigned_${order.orderId}'),
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Earnings & Trip Summary Hero Card
                Container(
                  padding: const EdgeInsets.all(20),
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
                      Row(
                        children: [
                          const PartnerBrandIcon(size: 50, showBorder: false),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    order.dabbaType.isNotEmpty
                                        ? order.dabbaType.toUpperCase()
                                        : 'NEW ASSIGNMENT',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: AppColors.accent,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      '₹${order.partnerEarnings}',
                                      style: textTheme.displaySmall?.copyWith(
                                        color: Colors.white,
                                        fontSize: 34,
                                        letterSpacing: -0.8,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Partner Payout',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: Colors.white
                                            .withValues(alpha: 0.78),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _RequestHeroMeta(
                              icon: Icons.inventory_2_rounded,
                              label:
                                  '${order.boxCount} ${order.boxCount == 1 ? 'Box' : 'Boxes'}',
                            ),
                            Container(
                              width: 1,
                              height: 18,
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                            _RequestHeroMeta(
                              icon: Icons.route_rounded,
                              label: '${order.distanceKm.toStringAsFixed(1)} km',
                            ),
                            Container(
                              width: 1,
                              height: 18,
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                            _RequestHeroMeta(
                              icon: Icons.payments_outlined,
                              label: order.paymentMethod.isNotEmpty
                                  ? order.paymentMethod
                                  : 'Prepaid',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Customer & Route Timeline Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.primarySoft,
                            child: Text(
                              initials.isNotEmpty ? initials : 'C',
                              style: textTheme.titleSmall?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  order.customerName,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (order.recipientName.isNotEmpty)
                                  Text(
                                    'Recipient: ${order.recipientName}',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (order.timeSlot.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                order.timeSlot,
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const Divider(height: 28, color: AppColors.divider),
                      _RouteTimelineTile(
                        tag: 'PICKUP',
                        tagColor: AppColors.primary,
                        tagBg: AppColors.primarySoft,
                        icon: Icons.radio_button_checked_rounded,
                        title: order.pickupAddress.displayTitle,
                        subtitle: order.pickupAddress.displayFull,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: Container(
                          width: 2,
                          height: 24,
                          color: AppColors.border,
                        ),
                      ),
                      _RouteTimelineTile(
                        tag: 'DROP',
                        tagColor: AppColors.coral,
                        tagBg: AppColors.coralSoft,
                        icon: Icons.location_on_rounded,
                        title: order.dropAddress.displayTitle,
                        subtitle: order.dropAddress.displayFull,
                      ),
                      if (order.classroomNote.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _NoteBanner(
                          icon: Icons.school_rounded,
                          text: order.classroomNote,
                        ),
                      ],
                      if (order.packing != null &&
                          order.packing!.notes.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _NoteBanner(
                          icon: Icons.inventory_2_outlined,
                          text: 'Packing: ${order.packing!.notes}',
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Pickup OTP + Box Count verification is required at pickup.',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Pinned Bottom Accept CTA ONLY (NO Reject/Decline button)
        Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: const Border(top: BorderSide(color: AppColors.border)),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.06),
                blurRadius: 14,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: PrimaryButton(
            label: isMutating
                ? 'Accepting...'
                : 'Accept Assignment · ₹${order.partnerEarnings}',
            icon: Icons.check_circle_rounded,
            backgroundColor: AppColors.success,
            onPressed: isMutating
                ? null
                : () {
                    context
                        .read<DeliveryBloc>()
                        .add(DeliveryOrderAccepted(order.orderId));
                  },
          ),
        ),
      ],
    );
  }
}

/// Step 1 (`arriving_pickup`): Live map + Google Maps launch + call/chat + Pickup OTP + Box Quantity verification.
class _PickupLegStep extends StatefulWidget {
  const _PickupLegStep({
    super.key,
    required this.order,
    required this.isMutating,
    required this.onCall,
    required this.onOpenMaps,
    required this.onChat,
  });

  final DeliveryOrder order;
  final bool isMutating;
  final VoidCallback onCall;
  final VoidCallback onOpenMaps;
  final VoidCallback onChat;

  @override
  State<_PickupLegStep> createState() => _PickupLegStepState();
}

class _PickupLegStepState extends State<_PickupLegStep> {
  String _pickupOtp = '';
  late int _boxCount;

  @override
  void initState() {
    super.initState();
    _boxCount = widget.order.boxCount > 0 ? widget.order.boxCount : 1;
  }

  void _submitPickup() {
    if (_pickupOtp.length != 4) {
      AppSnackBar.error(context, 'Enter the 4-digit Pickup OTP');
      return;
    }
    context.read<DeliveryBloc>().add(
          PickupVerified(
            orderId: widget.order.orderId,
            otp: _pickupOtp,
            boxCount: _boxCount,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final order = widget.order;
    final showCodPickup = order.isCod &&
        order.paymentCollectionPoint.toLowerCase() == 'pickup' &&
        order.paymentStatus != 'collected';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PartnerRouteMap(
            order: order,
            isPickup: true,
            height: 230,
            onOpenExternalMaps: widget.onOpenMaps,
          ),
          const SizedBox(height: 12),

          // Pickup Location & Contact Card
          Container(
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'STEP 1 · PICKUP POINT',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            order.pickupAddress.displayTitle,
                            style: textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            order.pickupAddress.displayFull,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Customer: ${order.customerName}',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _ContactActionButtons(
                      onCall: widget.onCall,
                      onChat: widget.onChat,
                    ),
                  ],
                ),
                if (showCodPickup) ...[
                  const SizedBox(height: 10),
                  _CodAlertStrip(
                    text: 'Collect ₹${order.fare} Cash on Delivery at Pickup',
                  ),
                ],
                if (order.packing != null && order.packing!.notes.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _NoteBanner(
                    icon: Icons.inventory_2_outlined,
                    text: 'Packing note: ${order.packing!.notes}',
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Pickup Verification: Box Quantity + Pickup OTP
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Verify Box Quantity & Pickup OTP',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Count the lunch boxes handed over (expected: ${order.boxCount}) and ask ${order.customerName} for the 4-digit Pickup OTP.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),

                // Box Quantity Stepper
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.inventory_2_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Verified Box Quantity',
                              style: textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Order expects ${order.boxCount} ${order.boxCount == 1 ? 'box' : 'boxes'}',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _boxCount > 1 && !widget.isMutating
                            ? () => setState(() => _boxCount--)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline_rounded),
                        color: AppColors.primary,
                      ),
                      Container(
                        constraints: const BoxConstraints(minWidth: 32),
                        alignment: Alignment.center,
                        child: Text(
                          '$_boxCount',
                          style: textTheme.titleLarge?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: !widget.isMutating
                            ? () => setState(() => _boxCount++)
                            : null,
                        icon: const Icon(Icons.add_circle_outline_rounded),
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                Text(
                  '4-Digit Pickup OTP',
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                OtpInputRow(
                  autofocus: false,
                  onChanged: (val) => setState(() => _pickupOtp = val),
                  onSubmitted: (val) {
                    if (val.length == 4 && !widget.isMutating) {
                      _submitPickup();
                    }
                  },
                ),
                const SizedBox(height: 16),

                PrimaryButton(
                  label: widget.isMutating
                      ? 'Verifying Pickup...'
                      : 'Verify Pickup & Start Delivery',
                  icon: Icons.verified_rounded,
                  backgroundColor: AppColors.primary,
                  onPressed: (_pickupOtp.length == 4 && !widget.isMutating)
                      ? _submitPickup
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Step 2 (`in_transit`): Live map + Google Maps launch + recipient/classroom note + COD info + handedOverTo + Drop OTP + slide-to-deliver.
class _DropLegStep extends StatefulWidget {
  const _DropLegStep({
    super.key,
    required this.order,
    required this.isMutating,
    required this.onCall,
    required this.onOpenMaps,
    required this.onChat,
  });

  final DeliveryOrder order;
  final bool isMutating;
  final VoidCallback onCall;
  final VoidCallback onOpenMaps;
  final VoidCallback onChat;

  @override
  State<_DropLegStep> createState() => _DropLegStepState();
}

class _DropLegStepState extends State<_DropLegStep> {
  String _selectedHandover = kHandedOverToOptions.first;
  int _sliderKey = 0;

  void _completeDelivery() {
    context.read<DeliveryBloc>().add(
          DeliveryCompleted(
            orderId: widget.order.orderId,
            otp: '',
            handedOverTo: _selectedHandover,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final order = widget.order;
    final showCodDrop = order.isCod &&
        order.paymentCollectionPoint.toLowerCase() == 'drop' &&
        order.paymentStatus != 'collected';

    return BlocListener<DeliveryBloc, DeliveryState>(
      listenWhen: (prev, curr) =>
          prev.errorMessage != curr.errorMessage && curr.errorMessage != null,
      listener: (context, state) {
        if (mounted) setState(() => _sliderKey++);
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PartnerRouteMap(
              order: order,
              isPickup: false,
              height: 220,
              onOpenExternalMaps: widget.onOpenMaps,
            ),
            const SizedBox(height: 12),

            // Drop Point & Recipient Card
            Container(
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.coralSoft,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'STEP 2 · DROP POINT',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.coral,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              order.dropAddress.displayTitle,
                              style: textTheme.titleLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              order.dropAddress.displayFull,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (order.recipientName.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Recipient: ${order.recipientName} · ${order.boxCount} ${order.boxCount == 1 ? 'Box' : 'Boxes'}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _ContactActionButtons(
                        onCall: widget.onCall,
                        onChat: widget.onChat,
                      ),
                    ],
                  ),
                  if (order.classroomNote.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _NoteBanner(
                      icon: Icons.school_rounded,
                      text: order.classroomNote,
                    ),
                  ],
                  if (showCodDrop) ...[
                    const SizedBox(height: 10),
                    _CodAlertStrip(
                      text: 'Collect ₹${order.fare} Cash on Delivery at Drop',
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Handover & Drop OTP Verification Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Handed Over To',
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: kHandedOverToOptions.map((option) {
                      final selected = _selectedHandover == option;
                      return GestureDetector(
                        onTap: widget.isMutating
                            ? null
                            : () => setState(() => _selectedHandover = option),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary
                                : AppColors.background,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                          child: Text(
                            option,
                            style: textTheme.labelSmall?.copyWith(
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),

                  if (widget.isMutating)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else
                    SlideToActionButton(
                      key: ValueKey(_sliderKey),
                      label: 'Slide to Complete Delivery',
                      backgroundColor: AppColors.success,
                      onCompleted: _completeDelivery,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactActionButtons extends StatelessWidget {
  const _ContactActionButtons({
    required this.onCall,
    required this.onChat,
  });

  final VoidCallback onCall;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(6),
          ),
          child: IconButton(
            onPressed: onCall,
            icon: const Icon(
              Icons.call_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
        ),
        const SizedBox(width: 8),
        BlocBuilder<PartnerChatBloc, PartnerChatState>(
          builder: (context, chatState) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.coralSoft,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: IconButton(
                    onPressed: onChat,
                    icon: const Icon(
                      Icons.chat_bubble_rounded,
                      color: AppColors.coral,
                      size: 20,
                    ),
                  ),
                ),
                if (chatState.unreadCount > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _NoteBanner extends StatelessWidget {
  const _NoteBanner({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primarySoft.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CodAlertStrip extends StatelessWidget {
  const _CodAlertStrip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.payments_rounded,
            size: 16,
            color: AppColors.accent,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestHeroMeta extends StatelessWidget {
  const _RequestHeroMeta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.accent),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

class _RouteTimelineTile extends StatelessWidget {
  const _RouteTimelineTile({
    required this.tag,
    required this.tagColor,
    required this.tagBg,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final String tag;
  final Color tagColor;
  final Color tagBg;
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, color: tagColor, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: tagBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  tag,
                  style: textTheme.labelSmall?.copyWith(
                    color: tagColor,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                title,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DeliveryCompletedStep extends StatelessWidget {
  const _DeliveryCompletedStep({
    required this.order,
    required this.earnedAmount,
    required this.handedOverTo,
    required this.todayEarnings,
    required this.todayDeliveries,
  });

  final DeliveryOrder order;
  final int earnedAmount;
  final String handedOverTo;
  final int todayEarnings;
  final int todayDeliveries;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final payout = earnedAmount > 0 ? earnedAmount : order.partnerEarnings;

    return Padding(
      key: const ValueKey('delivery-completed'),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Spacer(),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.cardShadow,
            ),
            child: Column(
              children: [
                Container(
                  width: 86,
                  height: 86,
                  decoration: const BoxDecoration(
                    color: AppColors.successSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    size: 52,
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Lunch Box Delivered!',
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Order #${order.orderId} · ${order.pickupAddress.displayTitle} → ${order.dropAddress.displayTitle}',
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                if (handedOverTo.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.successSoft,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Handed over to $handedOverTo',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Credited to Partner Earnings',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '+₹$payout',
                        style: textTheme.displaySmall?.copyWith(
                          color: AppColors.primary,
                          fontSize: 34,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Today Total: ₹$todayEarnings · $todayDeliveries ${todayDeliveries == 1 ? 'trip' : 'trips'}',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          PrimaryButton(
            label: 'Back to Home',
            icon: Icons.home_rounded,
            onPressed: () {
              context
                  .read<DeliveryBloc>()
                  .add(const DeliveryCompletedDismissed());
            },
          ),
        ],
      ),
    );
  }
}
