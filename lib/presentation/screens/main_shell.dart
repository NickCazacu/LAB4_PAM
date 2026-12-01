import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/favorites/favorites_cubit.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';

/// Root screen with bottom navigation between Home and Favorites.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final favoritesCount = context.select(
      (FavoritesCubit c) => c.state.ids.length,
    );

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [HomeScreen(), FavoritesScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Badge.count(
              count: favoritesCount,
              isLabelVisible: favoritesCount > 0,
              child: const Icon(Icons.favorite_border_rounded),
            ),
            selectedIcon: Badge.count(
              count: favoritesCount,
              isLabelVisible: favoritesCount > 0,
              child: const Icon(Icons.favorite_rounded),
            ),
            label: 'Favorites',
          ),
        ],
      ),
    );
  }
}
