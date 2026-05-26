import 'package:flutter/material.dart';
import 'package:super_admin_web/core/theme/super_admin_theme.dart';
import 'package:super_admin_web/ui/dashboard/super_dashboard_screen.dart';
import 'package:super_admin_web/ui/tenants/tenant_management_screen.dart';
import 'package:super_admin_web/ui/system/system_status_screen.dart';
import 'package:super_admin_web/ui/logs/audit_logs_screen.dart';

class SuperAdminShell extends StatefulWidget {
  const SuperAdminShell({super.key});

  @override
  State<SuperAdminShell> createState() => _SuperAdminShellState();
}

class _SuperAdminShellState extends State<SuperAdminShell> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    SuperDashboardScreen(),
    const TenantManagementScreen(),
    const SystemStatusScreen(),
    const AuditLogsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // Sidebar
          Container(
            width: 280,
            color: SuperAdminTheme.darkCard,
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Column(
              children: [
                _buildLogo(),
                const SizedBox(height: 64),
                _buildNavGroup('SYSTEM OVERVIEW', [
                  _buildNavItem(0, Icons.grid_view_rounded, 'Dashboard'),
                  _buildNavItem(1, Icons.business_rounded, 'Tenants & Admins'),
                ]),
                const SizedBox(height: 32),
                _buildNavGroup('OPERATIONS', [
                  _buildNavItem(2, Icons.dns_rounded, 'System Status'),
                  _buildNavItem(3, Icons.history_rounded, 'Audit Logs'),
                ]),
                const Spacer(),
                _buildUserProfile(),
              ],
            ),
          ),
          // Main Content
          Expanded(
            child: Container(
              color: SuperAdminTheme.darkBg,
              child: IndexedStack(
                index: _selectedIndex,
                children: _screens,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: SuperAdminTheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.security_rounded, color: SuperAdminTheme.primary, size: 28),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ORANGE CRUSH', style: TextStyle(fontWeight: FontWeight.w900, color: SuperAdminTheme.text, letterSpacing: -0.5, fontSize: 18)),
              Text('ECOSYSTEM CONTROLLER', style: TextStyle(color: SuperAdminTheme.primary, fontWeight: FontWeight.bold, fontSize: 8, letterSpacing: 1)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNavGroup(String title, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Text(title, style: SuperAdminTheme.darkTheme.textTheme.labelSmall),
        ),
        ...items,
      ],
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    bool isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? SuperAdminTheme.primary.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? SuperAdminTheme.primary : SuperAdminTheme.muted, size: 20),
            const SizedBox(width: 16),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? SuperAdminTheme.text : SuperAdminTheme.muted,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 14,
              ),
            ),
            if (isSelected) const Spacer(),
            if (isSelected) Container(width: 4, height: 4, decoration: const BoxDecoration(color: SuperAdminTheme.primary, shape: BoxShape.circle)),
          ],
        ),
      ),
    );
  }

  Widget _buildUserProfile() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SuperAdminTheme.darkBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: SuperAdminTheme.primary,
            child: Text('SA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Super Admin', style: TextStyle(color: SuperAdminTheme.text, fontWeight: FontWeight.bold, fontSize: 13)),
              Text('Gatekeeper', style: TextStyle(color: SuperAdminTheme.muted, fontSize: 11)),
            ],
          ),
          const Spacer(),
          IconButton(onPressed: () {}, icon: const Icon(Icons.logout, color: SuperAdminTheme.muted, size: 18)),
        ],
      ),
    );
  }
}
