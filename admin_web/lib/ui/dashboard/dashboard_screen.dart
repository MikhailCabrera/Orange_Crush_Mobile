import 'package:flutter/material.dart';
import 'package:admin_web/core/theme/admin_theme.dart';
import 'package:admin_web/core/services/firestore_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Pills Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildPill(Icons.access_time, 'Awaiting Approval', '0'),
                const SizedBox(width: 12),
                _buildPill(Icons.receipt_long, 'Verify Pending Payments', '0'),
                const SizedBox(width: 12),
                _buildPill(Icons.description_outlined, 'Awaiting Verification', '0'),
                const SizedBox(width: 12),
                _buildPill(Icons.sync_outlined, 'Returns Due Today', '0'),
                const SizedBox(width: 12),
                _buildPill(Icons.person_outline, 'Manage Employees', null),
              ],
            ),
          ),
          const SizedBox(height: 32),
          
          // Stats Grid - Making cards same size but more compact
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 2.2, // Increased from 1.6 to make them shorter
            children: [
              _buildStatCard('TOTAL REVENUE', '₱16,500', null, Icons.attach_money, AdminTheme.orange, highlighted: true),
              _buildStatCard('REVENUE THIS MONTH', '₱16,500', null, Icons.attach_money, AdminTheme.green),
              _buildStatCard('TOTAL VEHICLES', '5', '4 available', Icons.directions_car, Colors.blue),
              _buildStatCard('AVAILABLE VEHICLES', '4', null, Icons.directions_car_filled, AdminTheme.green),
              _buildStatCard('TOTAL CUSTOMERS', '6', null, Icons.person, Colors.purple),
              _buildStatCard('ACTIVE BOOKINGS', '1', 'confirmed + ongoing', Icons.assignment, AdminTheme.orange),
              _buildStatCard('PENDING VERIFICATION', '0', null, Icons.access_time, Colors.blue),
              _buildStatCard('CANCELLED THIS MONTH', '1', null, Icons.cancel_outlined, AdminTheme.red),
            ],
          ),
          const SizedBox(height: 32),
          
          // Charts Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: _buildChartCard('Revenue (Last 6 Months)', _buildBarChart()),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: _buildChartCard('Bookings by Status', _buildDonutChart()),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 3,
                child: _buildChartCard('Top 5 Vehicles', _buildTopVehicles()),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 3,
                child: _buildChartCard('Booking Activity (30 Days)', _buildEmptyActivity()),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Recent Activity Table
          const Text(
            'RECENT ACTIVITIES',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 16),
          _buildRecentActivityTable(),
        ],
      ),
    );
  }

  Widget _buildPill(IconData icon, String label, String? badge) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AdminTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminTheme.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 16),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
          if (badge != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: const Color(0xFF0F1018), borderRadius: BorderRadius.circular(12)),
              child: Text(badge, style: const TextStyle(color: Color(0xFF3B82F6), fontSize: 11, fontWeight: FontWeight.bold)),
            )
          ]
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, String? subtitle, IconData icon, Color color, {bool highlighted = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AdminTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: highlighted ? color.withOpacity(0.3) : AdminTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(color: AdminTheme.muted, fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.8)),
              Icon(icon, color: color, size: 18),
            ],
          ),
          const SizedBox(height: 12),
          Text(value, style: TextStyle(color: highlighted ? color : Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: AdminTheme.muted, fontSize: 10)),
          ]
        ],
      ),
    );
  }

  Widget _buildChartCard(String title, Widget content) {
    return Container(
      height: 350,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AdminTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          Expanded(child: content),
        ],
      ),
    );
  }

  Widget _buildRecentActivityTable() {
    final FirestoreService firestoreService = FirestoreService();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AdminTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminTheme.line),
      ),
      child: StreamBuilder<List<Map<String, dynamic>>>(
        stream: firestoreService.getActivityStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Padding(
              padding: EdgeInsets.all(24.0),
              child: Center(child: CircularProgressIndicator(color: AdminTheme.orange)),
            );
          }

          final activities = snapshot.data ?? [];

          if (activities.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(40.0),
              child: Center(
                child: Text(
                  'No recent activity records found.',
                  style: TextStyle(color: AdminTheme.muted),
                ),
              ),
            );
          }

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width - 80),
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(Colors.black.withOpacity(0.2)),
                dataRowMaxHeight: 60,
                columns: const [
                  DataColumn(label: Text('TIME', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                  DataColumn(label: Text('ADMIN ID', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                  DataColumn(label: Text('ACTION', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                ],
                rows: activities.map((activity) {
                  final timestamp = activity['timestamp'] as dynamic;
                  String timeStr = 'N/A';
                  if (timestamp is Timestamp) {
                    timeStr = DateFormat('MMM dd, yyyy HH:mm').format(timestamp.toDate());
                  }

                  return DataRow(cells: [
                    DataCell(Text(timeStr, style: const TextStyle(fontSize: 12, color: AdminTheme.muted))),
                    DataCell(Text(activity['adminId'] ?? 'Unknown', style: const TextStyle(fontSize: 12))),
                    DataCell(Text(activity['action'] ?? 'N/A', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
                  ]);
                }).toList(),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBarChart() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(10, (index) => Text('${18000 - index * 2000}', style: const TextStyle(color: AdminTheme.muted, fontSize: 10))),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 100,
                height: 180,
                decoration: const BoxDecoration(
                  color: AdminTheme.orange,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                ),
              ),
              const SizedBox(height: 12),
              const Text('May 2026', style: TextStyle(color: AdminTheme.muted, fontSize: 10)),
            ],
          ),
        )
      ],
    );
  }

  Widget _buildDonutChart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              const SizedBox(width: 140, height: 140, child: CircularProgressIndicator(value: 1, color: Colors.blue, strokeWidth: 15)),
              const SizedBox(width: 140, height: 140, child: CircularProgressIndicator(value: 0.6, color: AdminTheme.orange, strokeWidth: 15)),
              const SizedBox(width: 140, height: 140, child: CircularProgressIndicator(value: 0.2, color: Colors.amber, strokeWidth: 15)),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildLegendItem(AdminTheme.orange, 'Completed'),
              _buildLegendItem(Colors.amber, 'Ongoing'),
              _buildLegendItem(Colors.blue, 'Cancelled'),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }

  Widget _buildTopVehicles() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildBarRow('Ford Ranger', 0.8, Colors.blue),
        _buildBarRow('Honda HR-V', 0.4, Colors.blue),
        _buildBarRow('Toyota Vios', 0.3, Colors.blue),
      ],
    );
  }

  Widget _buildBarRow(String label, double scale, Color color) {
    return IntrinsicHeight(
      child: Row(
        children: [
          SizedBox(width: 80, child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12))),
          const SizedBox(width: 16),
          Expanded(
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: scale,
              child: Container(
                height: 35,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildEmptyActivity() {
    return const Center(child: Text('No recent activity', style: TextStyle(color: AdminTheme.muted, fontSize: 12)));
  }
}
