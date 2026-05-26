import 'package:flutter/material.dart';
import 'package:admin_web/ui/inventory/inventory_screen.dart';
import 'package:admin_web/ui/bookings/bookings_screen.dart';
import 'package:admin_web/ui/payments/payments_audit_screen.dart';
import 'package:admin_web/ui/audit/activity_logs_screen.dart';
import 'package:admin_web/ui/settings/terms_editor_screen.dart';
import 'package:admin_web/ui/dashboard/dashboard_screen.dart';
import 'package:admin_web/ui/users/user_management_screen.dart';
import 'package:admin_web/ui/returns/returns_screen.dart';
import 'package:admin_web/ui/system/system_status_screen.dart';
import 'package:admin_web/core/services/firestore_service.dart';

class AdminMainScreen extends StatefulWidget {
  const AdminMainScreen({super.key});

  @override
  State<AdminMainScreen> createState() => _AdminMainScreenState();
}

class _AdminMainScreenState extends State<AdminMainScreen> {
  int _selectedIndex = 0;

  final Map<String, List<Map<String, dynamic>>> _menuCategories = {
    'MANAGEMENT': [
      {'title': 'Dashboard', 'icon': Icons.dashboard_outlined, 'badge': 0},
      {'title': 'User Management', 'icon': Icons.group_outlined, 'badge': 0},
      {'title': 'Booking Management', 'icon': Icons.receipt_long_outlined, 'badge': 0},
      {'title': 'Payment Verification', 'icon': Icons.payments_outlined, 'badge': 0},
      {'title': 'Return Processing', 'icon': Icons.assignment_return_outlined, 'badge': 0},
    ],
    'SYSTEM': [
      {'title': 'Vehicles', 'icon': Icons.directions_car_outlined, 'badge': 0},
      {'title': 'Audit Logs', 'icon': Icons.list_alt_outlined, 'badge': 0},
      {'title': 'System Status', 'icon': Icons.analytics_outlined, 'badge': 0},
      {'title': 'Terms & Conditions', 'icon': Icons.gavel_outlined, 'badge': 0},
    ]
  };

  int _computeGlobalIndex(String category, int localIndex) {
    if (category == 'MANAGEMENT') return localIndex;
    return _menuCategories['MANAGEMENT']!.length + localIndex;
  }

  String _getTitleFromIndex(int index) {
    int count = 0;
    for (var cat in _menuCategories.values) {
      if (index < count + cat.length) return cat[index - count]['title'];
      count += cat.length;
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1018), 
      body: Row(
        children: [
          // Sidebar
          Container(
            width: 280,
            color: const Color(0xFF131525), // Navy sidebar
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(color: const Color(0xFFFF6D00), borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.directions_car, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Text('OrangeCrush', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: const Color(0xFFFF6D00).withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                        child: const Text('ADMIN', style: TextStyle(color: Color(0xFFFF6D00), fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: _menuCategories.entries.expand((entry) {
                      return [
                        Padding(
                          padding: const EdgeInsets.only(left: 32, bottom: 8, top: 16),
                          child: Text(entry.key, style: const TextStyle(color: Colors.white30, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                        ),
                        ...List.generate(entry.value.length, (i) {
                          final item = entry.value[i];
                          if (item['title'] == 'User Management') {
                            return StreamBuilder<List<Map<String, dynamic>>>(
                              stream: FirestoreService().getUserStream(),
                              builder: (context, snapshot) {
                                final users = snapshot.data ?? [];
                                final pendingCount = users.where((u) => u['kycStatus'] == 'pending').length;
                                return _buildNavItem(entry.key, i, {...item, 'badge': pendingCount});
                              },
                            );
                          }
                          return _buildNavItem(entry.key, i, item);
                        }),
                      ];
                    }).toList(),
                  ),
                ),
                // Profile Section
                Container(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Color(0xFFFF6D00),
                        radius: 20,
                        child: Text('A', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Admin', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                            Text('admin', style: TextStyle(color: Colors.white54, fontSize: 12)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.input, color: Colors.white54, size: 20),
                        onPressed: () => Navigator.pop(context),
                      )
                    ],
                  ),
                )
              ],
            ),
          ),
          
          // Main Content Area
          Expanded(
            child: Column(
              children: [
                // Top App Bar
                Container(
                  height: 70,
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Row(
                    children: [
                      Text(_getTitleFromIndex(_selectedIndex), style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      IconButton(icon: const Icon(Icons.wb_sunny_outlined, color: Colors.white54, size: 20), onPressed: () {}),
                      const SizedBox(width: 16),
                      OutlinedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.arrow_back, size: 16, color: Colors.white),
                        label: const Text('Public Site', style: TextStyle(color: Colors.white)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      )
                    ],
                  ),
                ),
                
                // Content View
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(32, 0, 32, 32),
                    child: _buildContent(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(String category, int localIndex, Map<String, dynamic> item) {
    final index = _computeGlobalIndex(category, localIndex);
    final isSelected = _selectedIndex == index;
    final hasBadge = item['badge'] > 0;
    
    return InkWell(
      onTap: () => setState(() => _selectedIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFF6D00).withOpacity(0.08) : Colors.transparent,
          border: Border(left: BorderSide(color: isSelected ? const Color(0xFFFF6D00) : Colors.transparent, width: 4)),
        ),
        child: Row(
          children: [
            Icon(item['icon'], color: isSelected ? const Color(0xFFFF6D00) : Colors.white54, size: 20),
            const SizedBox(width: 16),
            Text(
              item['title'],
              style: TextStyle(color: isSelected ? Colors.white : Colors.white54, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, fontSize: 13),
            ),
            const Spacer(),
            if (hasBadge)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: const BoxDecoration(
                   color: Color(0xFFFF6D00),
                   shape: BoxShape.circle,
                ),
                child: Text('${item['badge']}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    switch (_selectedIndex) {
      case 0:
        return const DashboardScreen();
      case 1:
        return const UserManagementScreen(); 
      case 2:
        return const BookingsScreen();
      case 3:
        return const PaymentsAuditScreen();
      case 4:
        return const ReturnsScreen();
      case 5:
        return const InventoryScreen();
      case 6:
        return const ActivityLogsScreen();
      case 7:
        return const SystemStatusScreen();
      case 8:
        return const TermsEditorScreen();
      default:
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.construction_outlined, color: Colors.white10, size: 80),
              const SizedBox(height: 16),
              Text(
                '${_getTitleFromIndex(_selectedIndex)} Module',
                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text('This feature is currently under active development.', style: TextStyle(color: Colors.white54)),
            ],
          ),
        );
    }
  }
}
