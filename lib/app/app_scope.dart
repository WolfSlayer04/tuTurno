import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/network/api_client.dart';
import '../data/repositories/notification_repository.dart';
import '../data/repositories/promotion_repository.dart';
import '../data/repositories/restaurant_repository.dart';
import '../data/repositories/session_repository.dart';
import '../data/repositories/turn_repository.dart';
import '../services/auth_service.dart';
import '../services/route_service.dart';
import '../viewmodels/discovery_view_model.dart';
import '../viewmodels/explore_view_model.dart';
import '../viewmodels/home_view_model.dart';
import '../viewmodels/my_turn_view_model.dart';
import '../viewmodels/profile_view_model.dart';
import '../viewmodels/shell_view_model.dart';

/// Crea modelos y viewmodels de sesión y los expone a las vistas.
class AppScope extends StatefulWidget {
  final Widget child;

  const AppScope({super.key, required this.child});

  @override
  State<AppScope> createState() => _AppScopeState();
}

class _AppScopeState extends State<AppScope> {
  late final SessionRepository _session;
  late final AuthService _auth;
  late final NotificationRepository _notifications;
  late final PromotionRepository _promotions;
  late final RestaurantRepository _restaurants;
  late final TurnRepository _turns;
  late final ApiClient _api;
  late final RouteService _routes;
  late final DiscoveryViewModel _discovery;
  late final ShellViewModel _shell;
  late final HomeViewModel _home;
  late final ExploreViewModel _explore;
  late final MyTurnViewModel _myTurn;
  late final ProfileViewModel _profile;

  @override
  void initState() {
    super.initState();
    _session = SessionRepository();
    _auth = AuthService(session: _session);
    _notifications = NotificationRepository();
    _promotions = PromotionRepository();
    _restaurants = RestaurantRepository();
    _turns = TurnRepository(notifications: _notifications, session: _session);
    _api = ApiClient();
    _routes = RouteService(api: _api);
    _discovery = DiscoveryViewModel(restaurants: _restaurants);
    _shell = ShellViewModel(turns: _turns);
    _home = HomeViewModel(
      session: _session,
      notifications: _notifications,
      discovery: _discovery,
      turns: _turns,
      shell: _shell,
    );
    _explore = ExploreViewModel(discovery: _discovery);
    _myTurn = MyTurnViewModel(
      turns: _turns,
      promotions: _promotions,
      shell: _shell,
    );
    _profile = ProfileViewModel(
      session: _session,
      turns: _turns,
      shell: _shell,
      auth: _auth,
    );
  }

  @override
  void dispose() {
    _profile.dispose();
    _myTurn.dispose();
    _explore.dispose();
    _home.dispose();
    _shell.dispose();
    _discovery.dispose();
    _turns.dispose();
    _restaurants.dispose();
    _promotions.dispose();
    _notifications.dispose();
    _session.dispose();
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: _api),
        Provider<AuthService>.value(value: _auth),
        Provider<RouteService>.value(value: _routes),
        ChangeNotifierProvider<SessionRepository>.value(value: _session),
        ChangeNotifierProvider<NotificationRepository>.value(value: _notifications),
        ChangeNotifierProvider<PromotionRepository>.value(value: _promotions),
        ChangeNotifierProvider<RestaurantRepository>.value(value: _restaurants),
        ChangeNotifierProvider<TurnRepository>.value(value: _turns),
        ChangeNotifierProvider<DiscoveryViewModel>.value(value: _discovery),
        ChangeNotifierProvider<ShellViewModel>.value(value: _shell),
        ChangeNotifierProvider<HomeViewModel>.value(value: _home),
        ChangeNotifierProvider<ExploreViewModel>.value(value: _explore),
        ChangeNotifierProvider<MyTurnViewModel>.value(value: _myTurn),
        ChangeNotifierProvider<ProfileViewModel>.value(value: _profile),
      ],
      child: widget.child,
    );
  }
}
