import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/chat/bloc/partner_chat_bloc.dart';
import '../../features/chat/presentation/screens/partner_chat_screen.dart';
import '../../features/delivery/data/models/delivery_models.dart';
import '../../features/notifications/presentation/screens/partner_notifications_screen.dart';
import '../../features/profile/presentation/screens/partner_edit_profile_screen.dart';
import '../widgets/app_snackbar.dart';

/// Canonical route names for pushed screens to prevent duplicate routes.
class AppRoutes {
  AppRoutes._();

  static const String root = '/';
  static const String chat = '/partner/chat';
  static const String notifications = '/partner/notifications';
  static const String editProfile = '/partner/edit-profile';
}

/// Tracks active pushed routes so navigation helpers can prevent duplicate pushes.
class AppRouteObserver extends NavigatorObserver {
  final List<String> _routeStack = <String>[AppRoutes.root];

  String? get currentRouteName =>
      _routeStack.isNotEmpty ? _routeStack.last : null;

  bool containsRoute(String routeName) => _routeStack.contains(routeName);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    final name = route.settings.name;
    if (name != null) {
      _routeStack.add(name);
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    final name = route.settings.name;
    if (name != null) {
      _routeStack.remove(name);
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    final name = route.settings.name;
    if (name != null) {
      _routeStack.remove(name);
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    final oldName = oldRoute?.settings.name;
    if (oldName != null) {
      _routeStack.remove(oldName);
    }
    final newName = newRoute?.settings.name;
    if (newName != null) {
      _routeStack.add(newName);
    }
  }
}

/// Centralized navigation helpers ensuring clean stacks and zero duplicate routes.
class AppNavigator {
  AppNavigator._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static final AppRouteObserver routeObserver = AppRouteObserver();

  static Future<void> pushUnique(
    BuildContext context, {
    required String routeName,
    required WidgetBuilder builder,
  }) async {
    if (routeObserver.currentRouteName == routeName) {
      return;
    }

    final navigator = Navigator.of(context);
    if (routeObserver.containsRoute(routeName)) {
      navigator.popUntil((route) => route.settings.name == routeName);
      return;
    }

    await navigator.push<void>(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: routeName),
        builder: builder,
      ),
    );
  }

  static Future<void> openChat(
    BuildContext context, {
    DeliveryOrder? order,
    String? orderId,
  }) {
    final targetId = order?.orderId ?? orderId;
    if (targetId != null && targetId.isNotEmpty) {
      context.read<PartnerChatBloc>().add(
            PartnerChatOrderBound(
              orderId: targetId,
              customerName: order?.customerName ?? '',
              customerPhone: order?.customerPhone ?? '',
            ),
          );
    }
    return pushUnique(
      context,
      routeName: AppRoutes.chat,
      builder: (_) => const PartnerChatScreen(),
    );
  }

  static Future<void> openNotifications(BuildContext context) {
    return pushUnique(
      context,
      routeName: AppRoutes.notifications,
      builder: (_) => const PartnerNotificationsScreen(),
    );
  }

  static Future<void> openEditProfile(BuildContext context) {
    return pushUnique(
      context,
      routeName: AppRoutes.editProfile,
      builder: (_) => const PartnerEditProfileScreen(),
    );
  }

  static void popToRoot() {
    navigatorKey.currentState?.popUntil((route) => route.isFirst);
  }
}

/// Prevents accidental app exits on root screens by requiring a double back press.
class DoubleBackExitScope extends StatefulWidget {
  const DoubleBackExitScope({
    super.key,
    required this.child,
    this.onBackIntercept,
  });

  final Widget child;

  /// Optional hook called on back press before triggering double-back exit.
  /// Return `true` if the back press was already handled (e.g. switching tabs).
  final bool Function()? onBackIntercept;

  @override
  State<DoubleBackExitScope> createState() => _DoubleBackExitScopeState();
}

class _DoubleBackExitScopeState extends State<DoubleBackExitScope> {
  DateTime? _lastBackPressed;

  void _handlePopInvoked(bool didPop, Object? result) {
    if (didPop) return;

    if (widget.onBackIntercept?.call() ?? false) {
      return;
    }

    final now = DateTime.now();
    final isDoubleTap = _lastBackPressed != null &&
        now.difference(_lastBackPressed!) <= const Duration(seconds: 2);

    if (isDoubleTap) {
      SystemNavigator.pop();
      return;
    }

    _lastBackPressed = now;
    AppSnackBar.info(
      context,
      'Press back again to exit',
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _handlePopInvoked,
      child: widget.child,
    );
  }
}
