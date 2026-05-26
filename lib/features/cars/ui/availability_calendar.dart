import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AvailabilityCalendar extends StatelessWidget {
  final List<Map<String, dynamic>> bookings;

  const AvailabilityCalendar({super.key, required this.bookings});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);
    final nextMonth = DateTime(now.year, now.month + 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Icon(Icons.event_available, color: AppTheme.orange, size: 18),
            SizedBox(width: 8),
            Text('VEHICLE AVAILABILITY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.textDim)),
          ],
        ),
        const SizedBox(height: 16),
        _buildLegend(),
        const SizedBox(height: 16),
        _buildMonthView(currentMonth),
        const SizedBox(height: 24),
        _buildMonthView(nextMonth),
      ],
    );
  }

  Widget _buildLegend() {
    return Row(
      children: [
        _legendItem(AppTheme.orange, 'Booked'),
        const SizedBox(width: 16),
        _legendItem(Colors.blue, 'On Hold (10m)'),
        const SizedBox(width: 16),
        _legendItem(AppTheme.line, 'Available'),
      ],
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.muted)),
      ],
    );
  }

  Widget _buildMonthView(DateTime month) {
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final firstDayOfWeek = month.weekday % 7; // 0=Sun, 1=Mon...
    final monthName = DateFormat('MMMM yyyy').format(month);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(monthName.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.orangeLight)),
        const SizedBox(height: 12),
        Column(
          children: List.generate(((daysInMonth + firstDayOfWeek) / 7).ceil(), (rowIndex) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 4.0),
              child: Row(
                children: List.generate(7, (colIndex) {
                  final index = rowIndex * 7 + colIndex;
                  if (index < firstDayOfWeek || index >= daysInMonth + firstDayOfWeek) {
                    return const Expanded(child: SizedBox.shrink());
                  }

                  final day = index - firstDayOfWeek + 1;
                  final date = DateTime(month.year, month.month, day);
                  final status = _getDateStatus(date);
                  
                  Color bgColor = Colors.transparent;
                  Color textColor = AppTheme.text;
                  Border? border = Border.all(color: AppTheme.line);

                  if (status == 'booked') {
                    bgColor = AppTheme.orange;
                    textColor = Colors.white;
                    border = null;
                  } else if (status == 'hold') {
                    bgColor = Colors.blue;
                    textColor = Colors.white;
                    border = null;
                  }

                  final isPast = date.isBefore(DateTime.now().subtract(const Duration(days: 0))) && date.day != DateTime.now().day;
                  if (isPast) {
                    textColor = AppTheme.muted.withOpacity(0.3);
                    border = Border.all(color: AppTheme.line.withOpacity(0.1));
                  }

                  return Expanded(
                    child: Container(
                      height: 40,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: bgColor,
                        border: border,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$day',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        ),
      ],
    );
  }

  String _getDateStatus(DateTime date) {
    for (var b in bookings) {
      final start = DateTime.parse(b['pickupDate']);
      final end = DateTime.parse(b['returnDate']);
      final status = b['status']?.toString() ?? '';

      // Normalize date to compare without time
      final d = DateTime(date.year, date.month, date.day);
      final s = DateTime(start.year, start.month, start.day);
      final e = DateTime(end.year, end.month, end.day);

      if ((d.isAtSameMomentAs(s) || d.isAfter(s)) && (d.isAtSameMomentAs(e) || d.isBefore(e))) {
        if (status == 'pending_payment' || status == 'awaiting_approval') {
          final timestamp = b['timestamp'] as Timestamp?;
          if (timestamp != null) {
            final diff = DateTime.now().difference(timestamp.toDate());
            if (diff.inMinutes < 10) return 'hold';
          }
        } else if (status == 'confirmed' || status == 'ongoing' || status == 'ready_for_release' || status == 'partial_paid' || status == 'fully_paid' || status == 'completed' || status == 'awaiting_payment_verification' || status == 'awaiting_verification' || status == 'awaiting_approval') {
          return 'booked';
        }
      }
    }
    return 'available';
  }
}
