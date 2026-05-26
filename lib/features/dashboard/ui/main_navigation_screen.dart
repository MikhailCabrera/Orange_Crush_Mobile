import 'package:flutter/material.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/features/auth/ui/profile_screen.dart';
import 'package:orange_crush_mobile/features/bookings/ui/rentals_dashboard_screen.dart';
import 'package:orange_crush_mobile/features/cars/ui/fleet_catalog_screen.dart';
import 'package:orange_crush_mobile/features/dashboard/ui/dashboard_tab_screen.dart';
import 'package:orange_crush_mobile/features/dashboard/ui/notifications_tab_screen.dart';
import 'package:orange_crush_mobile/features/payments/ui/transactions_tab_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => MainNavigationScreenState();
}

class MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const DashboardTabScreen(),
    const FleetCatalogScreen(),
    const RentalsDashboardScreen(),
    const TransactionsTabScreen(),
    const NotificationsTabScreen(),
    const ProfileScreen(),
  ];

  void setIndex(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 900) {
          return _buildWideLayout();
        } else {
          return _buildNarrowLayout();
        }
      },
    );
  }

  Widget _buildWideLayout() {
    return Scaffold(
      backgroundColor: AppTheme.dark,
      body: Row(
        children: [
          // Desktop Sidebar
          Container(
            width: 280,
            color: const Color(0xFF131525),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 48),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: AppTheme.orange, borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.directions_car, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 12),
                      const Text('OrangeCrush', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(height: 48),
                Expanded(
                  child: ListView(
                    children: [
                      _buildSidebarItem(0, Icons.dashboard_rounded, 'Dashboard'),
                      _buildSidebarItem(1, Icons.directions_car, 'Explore Fleet'),
                      _buildSidebarItem(2, Icons.receipt_long, 'My Bookings'),
                      _buildSidebarItem(3, Icons.account_balance_wallet_rounded, 'Payments'),
                      _buildSidebarItem(4, Icons.notifications_active_outlined, 'Notifications'),
                      _buildSidebarItem(5, Icons.person, 'My Profile'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Main content area
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.darkCard,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: _screens[_currentIndex],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarItem(int index, IconData icon, String label) {
    bool isSelected = _currentIndex == index;
    return InkWell(
      onTap: () => setIndex(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: isSelected ? AppTheme.orange : Colors.transparent, width: 4)),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? AppTheme.orange : AppTheme.muted, size: 22),
            const SizedBox(width: 16),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.muted,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNarrowLayout() {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: AppTheme.orange,
        unselectedItemColor: AppTheme.muted,
        backgroundColor: AppTheme.dark,
        elevation: 16,
        type: BottomNavigationBarType.fixed,
        onTap: setIndex,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.directions_car), label: 'Fleet'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Bookings'),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet_rounded), label: 'Payments'),
          BottomNavigationBarItem(icon: Icon(Icons.notifications_active_outlined), label: 'Alerts'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
