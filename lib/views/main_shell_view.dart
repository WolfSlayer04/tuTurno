import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/shell_view_model.dart';
import '../widgets/bottom_nav.dart';
import 'explore_view.dart';
import 'home_view.dart';
import 'my_turn_view.dart';
import 'profile_view.dart';

class MainShellView extends StatelessWidget {
  const MainShellView({super.key});

  @override
  Widget build(BuildContext context) {
    final shell = context.watch<ShellViewModel>();
    final pages = const [
      HomeView(),
      ExploreView(),
      MyTurnView(),
      ProfileView(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: shell.index,
        children: pages,
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: shell.index,
        hasActiveTurn: shell.hasActiveTurn,
        onTap: shell.setIndex,
      ),
    );
  }
}
