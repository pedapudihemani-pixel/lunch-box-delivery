import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../delivery/bloc/delivery_bloc.dart';
import '../../bloc/earnings_bloc.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  static const _periodLabels = ['Today', 'This Week', 'This Month'];
  static const _periodKeys = ['today', 'week', 'month'];

  void _selectPeriod(int index) {
    context
        .read<EarningsBloc>()
        .add(EarningsLoaded(period: _periodKeys[index]));
  }

  void _showWithdrawSheet(
    BuildContext context, {
    required int availableBalance,
    required String defaultUpiId,
  }) {
    if (availableBalance <= 0) {
      AppSnackBar.info(context, 'No available balance to withdraw yet');
      return;
    }

    final amountCtrl = TextEditingController(text: '$availableBalance');
    final upiCtrl = TextEditingController(text: defaultUpiId);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          16,
          24,
          MediaQuery.of(ctx).viewInsets.bottom + 28,
        ),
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
            const SizedBox(height: 18),
            Text(
              'Withdraw to UPI',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Available balance: ₹$availableBalance',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Amount (₹)',
                prefixText: '₹ ',
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: upiCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'UPI ID',
                hintText: 'e.g. yourname@oksbi',
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Request UPI Payout',
              icon: Icons.bolt_rounded,
              backgroundColor: AppColors.success,
              onPressed: () {
                final amt = int.tryParse(amountCtrl.text.trim()) ?? 0;
                final upi = upiCtrl.text.trim();
                if (amt <= 0 || amt > availableBalance) {
                  AppSnackBar.error(
                    context,
                    'Enter an amount between ₹1 and ₹$availableBalance',
                  );
                  return;
                }
                if (upi.isEmpty || !upi.contains('@')) {
                  AppSnackBar.error(context, 'Enter a valid UPI ID');
                  return;
                }
                Navigator.pop(ctx);
                context.read<EarningsBloc>().add(
                      PayoutWithdrawalRequested(amount: amt, upiId: upi),
                    );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Earnings'),
        actions: [
          IconButton(
            onPressed: () {
              final period = context.read<EarningsBloc>().state.period;
              context.read<EarningsBloc>().add(EarningsLoaded(period: period));
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: BlocConsumer<EarningsBloc, EarningsState>(
        listenWhen: (prev, curr) =>
            (prev.errorMessage != curr.errorMessage &&
                curr.errorMessage != null) ||
            (prev.successMessage != curr.successMessage &&
                curr.successMessage != null),
        listener: (context, state) {
          if (state.errorMessage != null) {
            AppSnackBar.error(context, state.errorMessage!);
          } else if (state.successMessage != null) {
            AppSnackBar.success(context, state.successMessage!);
            context.read<DeliveryBloc>().add(const DeliveryHistoryLoaded());
          }
        },
        builder: (context, state) {
          final periodIndex = _periodKeys.indexOf(state.period).clamp(0, 2);
          final summary = state.summary;
          final totalEarnings = summary?.totalEarnings ?? 0;
          final deliveriesCompleted = summary?.deliveriesCompleted ?? 0;
          final rating = summary?.rating ?? 0.0;
          final availableBalance = summary?.availableBalance ?? 0;
          final totalWithdrawn = summary?.totalWithdrawn ?? 0;
          final pendingWithdrawals = summary?.pendingWithdrawals ?? 0;
          final weeklyGrowth = summary?.weeklyGrowthPercent ?? 0;
          final weeklyActivity = summary?.weeklyActivity ?? const [];
          final upiId = summary?.upiId ?? '';

          return RefreshIndicator(
            onRefresh: () async {
              context
                  .read<EarningsBloc>()
                  .add(EarningsLoaded(period: state.period));
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Period Segmented Selector
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: List.generate(_periodLabels.length, (i) {
                        final selected = periodIndex == i;
                        return Expanded(
                          child: InkWell(
                            onTap: () => _selectPeriod(i),
                            borderRadius: BorderRadius.circular(6),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Center(
                                child: Text(
                                  _periodLabels[i],
                                  style: textTheme.bodySmall?.copyWith(
                                    color: selected
                                        ? Colors.white
                                        : AppColors.textSecondary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Wallet Hero Card
                  Container(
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.account_balance_wallet_rounded,
                              size: 16,
                              color: Colors.white.withValues(alpha: 0.78),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${_periodLabels[periodIndex]} Earnings',
                              style: textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (state.isLoading && summary == null)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          )
                        else
                          Text(
                            '₹$totalEarnings',
                            style: textTheme.displaySmall?.copyWith(
                              color: Colors.white,
                              fontSize: 40,
                              letterSpacing: -1.0,
                            ),
                          ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '$deliveriesCompleted ${deliveriesCompleted == 1 ? 'delivery' : 'deliveries'} completed${rating > 0 ? '  ·  ${rating.toStringAsFixed(1)} ★' : ''}',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed: state.isWithdrawing
                                ? null
                                : () => _showWithdrawSheet(
                                      context,
                                      availableBalance: availableBalance,
                                      defaultUpiId: upiId,
                                    ),
                            icon: const Icon(
                              Icons.arrow_outward_rounded,
                              size: 19,
                            ),
                            label: Text(
                              state.isWithdrawing
                                  ? 'Processing...'
                                  : 'Withdraw ₹$availableBalance via UPI',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.primary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                              textStyle: const TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Weekly Activity Card (real 7-day data from API)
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Weekly Activity',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: weeklyGrowth >= 0
                                    ? AppColors.successSoft
                                    : AppColors.dangerSoft,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${weeklyGrowth >= 0 ? '+' : ''}$weeklyGrowth% vs last wk',
                                style: textTheme.labelSmall?.copyWith(
                                  color: weeklyGrowth >= 0
                                      ? AppColors.success
                                      : AppColors.danger,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (weeklyActivity.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Center(
                              child: Text(
                                'Complete deliveries to see your 7-day activity chart.',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          )
                        else
                          SizedBox(
                            height: 100,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: weeklyActivity.map((bar) {
                                final factor = bar.ratio.clamp(0.06, 1.0);
                                return Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      if (bar.amount > 0)
                                        Text(
                                          '₹${bar.amount}',
                                          style:
                                              textTheme.labelSmall?.copyWith(
                                            fontSize: 9.5,
                                            color: AppColors.textSecondary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      const SizedBox(height: 4),
                                      Expanded(
                                        child: Align(
                                          alignment: Alignment.bottomCenter,
                                          child: FractionallySizedBox(
                                            heightFactor: bar.amount > 0
                                                ? factor
                                                : 0.06,
                                            child: Container(
                                              width: 22,
                                              decoration: BoxDecoration(
                                                color: bar.isToday
                                                    ? AppColors.primary
                                                    : AppColors.primarySoft,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        bar.day,
                                        style: textTheme.labelSmall?.copyWith(
                                          color: bar.isToday
                                              ? AppColors.primary
                                              : AppColors.textMuted,
                                          fontWeight: bar.isToday
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Wallet Summary Card
                  Text(
                    'Wallet Summary',
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.textSecondary,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Column(
                      children: [
                        _EarningRow(
                          icon: Icons.account_balance_wallet_rounded,
                          color: AppColors.success,
                          bgColor: AppColors.successSoft,
                          label: 'Available Balance',
                          value: '₹$availableBalance',
                          highlight: true,
                        ),
                        const Divider(height: 22, color: AppColors.divider),
                        _EarningRow(
                          icon: Icons.hourglass_bottom_rounded,
                          color: AppColors.accent,
                          bgColor: AppColors.accentSoft,
                          label: 'Pending Withdrawals',
                          value: '₹$pendingWithdrawals',
                        ),
                        const Divider(height: 22, color: AppColors.divider),
                        _EarningRow(
                          icon: Icons.check_circle_rounded,
                          color: AppColors.primary,
                          bgColor: AppColors.primarySoft,
                          label: 'Total Withdrawn',
                          value: '₹$totalWithdrawn',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EarningRow extends StatelessWidget {
  const _EarningRow({
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final IconData icon;
  final Color color;
  final Color bgColor;
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: highlight
                ? textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)
                : textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
          ),
        ),
        Text(
          value,
          style: textTheme.titleMedium?.copyWith(
            color: highlight ? AppColors.primary : AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
