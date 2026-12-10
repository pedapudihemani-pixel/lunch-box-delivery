import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/navigation/app_navigator.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/bloc/partner_auth_bloc.dart';
import '../features/auth/presentation/screens/partner_login_screen.dart';
import '../features/auth/presentation/screens/partner_otp_screen.dart';
import '../features/auth/presentation/screens/partner_splash_screen.dart';
import '../features/chat/bloc/partner_chat_bloc.dart';
import '../features/delivery/bloc/delivery_bloc.dart';
import '../features/delivery/presentation/screens/partner_shell_screen.dart';
import '../features/earnings/bloc/earnings_bloc.dart';
import '../features/notifications/bloc/partner_notifications_bloc.dart';

class DabbaGoPartnerApp extends StatelessWidget {
  const DabbaGoPartnerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => PartnerAuthBloc()..add(const PartnerAuthStarted()),
        ),
        BlocProvider(create: (_) => DeliveryBloc()),
        BlocProvider(create: (_) => EarningsBloc()),
        BlocProvider(create: (_) => PartnerNotificationsBloc()),
        BlocProvider(create: (_) => PartnerChatBloc()),
      ],
      child: MaterialApp(
        title: 'Lunch Box Vizag Partner',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        navigatorKey: AppNavigator.navigatorKey,
        navigatorObservers: [AppNavigator.routeObserver],
        home: BlocListener<PartnerAuthBloc, PartnerAuthState>(
          listenWhen: (prev, curr) => prev.status != curr.status,
          listener: (context, authState) {
            AppNavigator.popToRoot();
            if (authState.status == PartnerAuthStatus.authenticated) {
              final partnerId = authState.partnerId;
              context
                  .read<DeliveryBloc>()
                  .add(DeliverySessionStarted(partnerId));
              context
                  .read<PartnerNotificationsBloc>()
                  .add(PartnerNotificationsStarted(partnerId));
              context
                  .read<EarningsBloc>()
                  .add(const EarningsLoaded(period: 'today'));
            } else if (authState.status == PartnerAuthStatus.unauthenticated) {
              context.read<DeliveryBloc>().add(const DeliverySessionCleared());
              context
                  .read<PartnerNotificationsBloc>()
                  .add(const PartnerNotificationsCleared());
              context.read<PartnerChatBloc>().add(const PartnerChatCleared());
              context.read<EarningsBloc>().add(const EarningsCleared());
            }
          },
          child: BlocBuilder<PartnerAuthBloc, PartnerAuthState>(
            buildWhen: (prev, curr) => prev.status != curr.status,
            builder: (context, state) {
              final Widget screen = switch (state.status) {
                PartnerAuthStatus.splash => const PartnerSplashScreen(
                    key: ValueKey('splash'),
                  ),
                PartnerAuthStatus.unauthenticated => const PartnerLoginScreen(
                    key: ValueKey('login'),
                  ),
                PartnerAuthStatus.otpRequired => const PartnerOtpScreen(
                    key: ValueKey('otp'),
                  ),
                PartnerAuthStatus.authenticated => const PartnerShellScreen(
                    key: ValueKey('shell'),
                  ),
              };

              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 360),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: screen,
              );
            },
          ),
        ),
      ),
    );
  }
}
