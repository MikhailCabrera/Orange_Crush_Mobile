import 'package:flutter/material.dart';
import 'package:super_admin_web/core/theme/super_admin_theme.dart';
import 'package:super_admin_web/core/services/super_firestore_service.dart';

class SuperDashboardScreen extends StatelessWidget {
  SuperDashboardScreen({super.key});

  final SuperFirestoreService _service = SuperFirestoreService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>>(
        stream: _service.getGlobalAnalytics(),
        builder: (context, snapshot) {
          final data = snapshot.data ??
              {
                'activeRentals': 0,
                'totalVehicles': 0,
                'totalTenants': 0,
                'pendingVerifications': 0,
              };

          return Padding(
            padding: const EdgeInsets.all(40.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 48),
                _buildAggregateStats(data),
                const SizedBox(height: 48),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: _buildPerformanceChart()),
                    const SizedBox(width: 32),
                    Expanded(child: _buildSystemHealth()),
                  ],
                ),
              ],
            ),
          );
        });
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('ECOSYSTEM ANALYTICS', style: SuperAdminTheme.darkTheme.textTheme.labelSmall),
        const SizedBox(height: 8),
        Text('Network Intelligence Dashboard', style: SuperAdminTheme.darkTheme.textTheme.headlineLarge),
      ],
    );
  }

  Widget _buildAggregateStats(Map<String, dynamic> data) {
    return Row(
      children: [
        _buildStatCard('TOTAL ACTIVE RENTALS', data['activeRentals'].toString(), 'Live', Icons.directions_car_rounded, SuperAdminTheme.primary),
        const SizedBox(width: 24),
        _buildStatCard('NETWORK VEHICLES', data['totalVehicles'].toString(), 'Fleet', Icons.inventory_2_rounded, SuperAdminTheme.accent),
        const SizedBox(width: 24),
        _buildStatCard('REGISTERED TENANTS', data['totalTenants'].toString(), 'Active', Icons.business_rounded, SuperAdminTheme.green),
        const SizedBox(width: 24),
        _buildStatCard('PENDING ACTIONS', data['pendingVerifications'].toString(), 'Queue', Icons.notification_important_rounded, SuperAdminTheme.red),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, String change, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: SuperAdminTheme.darkCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: SuperAdminTheme.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: color, size: 24),
                ),
                Text(change, style: TextStyle(color: change.startsWith('+') ? SuperAdminTheme.green : (change == 'Optimal' ? SuperAdminTheme.green : SuperAdminTheme.red), fontWeight: FontWeight.bold, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 24),
            Text(value, style: const TextStyle(color: SuperAdminTheme.text, fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: SuperAdminTheme.muted, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceChart() {
    return Container(
      height: 400,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: SuperAdminTheme.darkCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SuperAdminTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('SYSTEM LOAD & THROUGHPUT', style: TextStyle(color: SuperAdminTheme.text, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          const Text('Request volume across all tenant nodes (24h)', style: TextStyle(color: SuperAdminTheme.muted, fontSize: 13)),
          const Spacer(),
          Center(
            child: Icon(Icons.show_chart_rounded, size: 200, color: SuperAdminTheme.primary.withOpacity(0.2)),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildSystemHealth() {
    return Column(
      children: [
        _buildHealthItem('API Gateway', 'Operational', SuperAdminTheme.green),
        const SizedBox(height: 16),
        _buildHealthItem('Firestore Cluster', 'Operational', SuperAdminTheme.green),
        const SizedBox(height: 16),
        _buildHealthItem('Storage Nodes', 'Running', SuperAdminTheme.green),
        const SizedBox(height: 16),
        _buildHealthItem('Auth Service', 'Operational', SuperAdminTheme.green),
      ],
    );
  }

  Widget _buildHealthItem(String service, String status, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: SuperAdminTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SuperAdminTheme.line),
      ),
      child: Row(
        children: [
          CircleAvatar(radius: 4, backgroundColor: color),
          const SizedBox(width: 16),
          Text(service, style: const TextStyle(color: SuperAdminTheme.text, fontWeight: FontWeight.w600, fontSize: 14)),
          const Spacer(),
          Text(status, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
