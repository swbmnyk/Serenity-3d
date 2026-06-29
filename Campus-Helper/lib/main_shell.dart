import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'academics/academics_home.dart';
import 'food_screen.dart';
import 'explore_screen.dart';
import 'order_history_screen.dart';
import 'auth_provider.dart';
import 'profile_screen.dart';
import 'settings_sheet.dart';
import 'discussion_screen.dart';
import 'ongoing_orders_overlay.dart';
import 'unread_provider.dart';

class _NavigationItem {
  final String label;
  final String appBarTitle;
  final IconData icon;
  final IconData selectedIcon;
  final Widget page;

  const _NavigationItem({
    required this.label,
    required this.appBarTitle,
    required this.icon,
    required this.selectedIcon,
    required this.page,
  });
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  late final List<_NavigationItem> _navItems = [
    const _NavigationItem(
      label: 'Home',
      appBarTitle: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      page: AcademicsHomeScreen(),
    ),
    const _NavigationItem(
      label: 'Food',
      appBarTitle: 'Campus Eats',
      icon: Icons.restaurant_outlined,
      selectedIcon: Icons.restaurant_rounded,
      page: FoodScreen(),
    ),
    const _NavigationItem(
      label: 'Explore',
      appBarTitle: 'Campus Maps',
      icon: Icons.explore_outlined,
      selectedIcon: Icons.explore_rounded,
      page: ExploreScreen(),
    ),
    const _NavigationItem(
      label: 'Discuss',
      appBarTitle: 'Community',
      icon: Icons.chat_bubble_outline_rounded,
      selectedIcon: Icons.chat_bubble_rounded,
      page: DiscussionScreen(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final unread = context.watch<UnreadProvider>();

    unread.updatePolling(auth);

    final currentItem = _navItems[_currentIndex];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final scaffold = Scaffold(
      backgroundColor: isDark ? const Color(0xFF020617) : const Color(0xFFF8FAFC),
      extendBody: false, 
      appBar: (_currentIndex == 3) ? null : AppBar( 
        centerTitle: true,
        elevation: 0,
        backgroundColor: isDark ? const Color(0xFF020617) : const Color(0xFFF8FAFC),
        scrolledUnderElevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03),
            height: 1,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.account_circle_rounded),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProfileScreen()),
          ),
        ),
        title: Text(
          currentItem.appBarTitle,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          if (_currentIndex == 1 && auth.status != AuthStatus.guest)
            IconButton(
              icon: const Icon(Icons.history_rounded),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => _showSettings(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _buildCurrentPage(), 

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
              width: 1,
            ),
          ),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final isSelected = states.contains(WidgetState.selected);
              return TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? const Color(0xFF6366F1) : (isDark ? Colors.white54 : Colors.black54),
              );
            }),
            iconTheme: WidgetStateProperty.resolveWith((states) {
              final isSelected = states.contains(WidgetState.selected);
              return IconThemeData(
                color: isSelected ? const Color(0xFF6366F1) : (isDark ? Colors.white54 : Colors.black54),
              );
            }),
          ),
          child: NavigationBar(
            selectedIndex: _currentIndex,
            height: 70,
            elevation: 0,
            backgroundColor: Colors.transparent,
            indicatorColor: const Color(0xFF6366F1).withOpacity(0.12),
            onDestinationSelected: (index) {
              if (_currentIndex != index) {
                HapticFeedback.lightImpact();
                setState(() => _currentIndex = index);
              }
            },
            destinations: _navItems.asMap().entries.map((entry) {
              final int idx = entry.key;
              final item = entry.value;

              Widget icon = Icon(item.icon);
              Widget selectedIcon = Icon(item.selectedIcon);

              if (idx == 4 && unread.totalUnread > 0) {
                icon = Badge(
                  label: Text(unread.totalUnread.toString()),
                  child: icon,
                );
                selectedIcon = Badge(
                  label: Text(unread.totalUnread.toString()),
                  child: selectedIcon,
                );
              }

              return NavigationDestination(
                icon: icon,
                selectedIcon: selectedIcon,
                label: item.label,
              );
            }).toList(),
          ),
        ),
      ),
    );

    return Stack(
      children: [
        scaffold,
        const OngoingOrdersOverlay(), 
      ],
    );
  }

  Widget _buildCurrentPage() {
    return IndexedStack(
      index: _currentIndex,
      children: [
        const AcademicsHomeScreen(),
        const FoodScreen(),
        const ExploreScreen(),
        const BotScreen(),
        DiscussionScreen(key: const PageStorageKey('discussion_screen')),
      ],
    );
  }

  void _showSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,

      builder: (_) => const SettingsSheet(),
    );
  }
}