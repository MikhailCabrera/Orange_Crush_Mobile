import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/core/services/firestore_service.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/data/models/models.dart';

class TrackingMilestoneScreen extends StatefulWidget {
  final Booking booking;
  const TrackingMilestoneScreen({super.key, required this.booking});

  @override
  State<TrackingMilestoneScreen> createState() => _TrackingMilestoneScreenState();
}

class _TrackingMilestoneScreenState extends State<TrackingMilestoneScreen> {
  final _amountController = TextEditingController();
  final _refController = TextEditingController();
  bool _isPaying = false;

  XFile? _selectedImage;

  void _pickImage(StateSetter setModalState) async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (image != null) {
      setModalState(() => _selectedImage = image);
    }
  }

  void _submitGcash() async {
    if (_amountController.text.isEmpty || _refController.text.isEmpty || _selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ All fields and a payment screenshot are required.'), backgroundColor: AppTheme.yellow),
      );
      return;
    }
    final double amount = double.tryParse(_amountController.text) ?? 0.0;
    if (amount <= 0) return;

    setState(() => _isPaying = true);
    try {
      await FirestoreService().submitPayment(
        bookingId: widget.booking.id,
        amount: amount,
        reference: _refController.text.trim(),
        filePath: _selectedImage!.path,
      );
      if (!mounted) return;
      setState(() {
        _isPaying = false;
        _selectedImage = null;
      });

      Navigator.pop(context); // Close bottom sheet
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ GCash transaction uploaded! Admin will verify the reference soon.'), backgroundColor: AppTheme.green),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPaying = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Failed to submit payment: $e'), backgroundColor: AppTheme.red),
      );
    }
  }

  void _openPaymentSheet() {
    _amountController.text = widget.booking.outstandingBalance.toStringAsFixed(2);
    _refController.clear();
    _selectedImage = null;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.darkBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20, right: 20, top: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Upload GCash Payment', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.orangeLight)),
              const SizedBox(height: 16),
              const Text('TOTAL OUTSTANDING TO PAY (PHP)', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
              const SizedBox(height: 6),
              TextField(
                controller: _amountController, 
                readOnly: true, // Enforce full payment only
                style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.orangeLight),
                decoration: const InputDecoration(
                  prefixText: '₱ ', 
                  prefixStyle: TextStyle(color: AppTheme.orangeLight, fontWeight: FontWeight.bold),
                  fillColor: AppTheme.dark,
                ),
              ),
              const SizedBox(height: 16),
              const Text('GCASH REFERENCE NUMBER', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
              const SizedBox(height: 6),
              TextField(controller: _refController, decoration: const InputDecoration(hintText: 'e.g. 9021831203')),
              const SizedBox(height: 24),
              
              if (_selectedImage != null) ...[
                const Text('PAYMENT RECEIPT PREVIEW', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
                const SizedBox(height: 10),
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(File(_selectedImage!.path), height: 180, width: double.infinity, fit: BoxFit.cover),
                    ),
                    Positioned(
                      top: 8, right: 8,
                      child: GestureDetector(
                        onTap: () => setModalState(() => _selectedImage = null),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                          child: const Icon(Icons.close, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ] else ...[
                OutlinedButton.icon(
                  onPressed: () => _pickImage(setModalState),
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: const Text('Attach GCash Screenshot'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    foregroundColor: AppTheme.muted,
                    side: const BorderSide(color: AppTheme.line, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 24),
              ],

              ElevatedButton(
                onPressed: (_selectedImage != null && !_isPaying) ? _submitGcash : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.orange, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  disabledBackgroundColor: AppTheme.line,
                ),
                child: _isPaying
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Confirm & Submit Payment', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    bool stage1 = true;
    bool stage2 = sessionUser.kycStatus == 'verified';
    bool stage3 = booking.paidAmount > 0 || booking.status != 'pending_payment';
    bool stage4 = booking.status == 'ongoing' || booking.status == 'completed';
    bool stage5 = booking.status == 'completed';

    return Scaffold(
      appBar: AppBar(title: const Text('Track Booking Milestones', style: TextStyle(fontWeight: FontWeight.bold)), backgroundColor: Colors.transparent),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Booking #${booking.id.substring(0, booking.id.length > 8 ? 8 : booking.id.length).toUpperCase()}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppTheme.muted)),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Builder(
                        builder: (context) {
                          final imageUrl = booking.vehicle.imageUrl;
                          if (imageUrl.startsWith('data:image')) {
                            return Image.memory(base64Decode(imageUrl.split(',').last), height: 180, width: double.infinity, fit: BoxFit.cover);
                          }
                          if (imageUrl.isEmpty) {
                            return Container(height: 180, color: AppTheme.darkCard, child: const Icon(Icons.directions_car, color: AppTheme.muted, size: 48));
                          }
                          return Image.network(imageUrl, height: 180, width: double.infinity, fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(height: 180, color: AppTheme.darkCard, child: const Icon(Icons.directions_car, color: AppTheme.muted, size: 48)));
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(booking.vehicle.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                    Text('${booking.pickupDate.month}/${booking.pickupDate.day} → ${booking.returnDate.month}/${booking.returnDate.day}',
                        style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                  ],
                ),
              ),
            ),
            if (booking.status == 'pending_payment') ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.red.withOpacity(0.08),
                  border: Border.all(color: AppTheme.red.withOpacity(0.3)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.timer_outlined, color: AppTheme.red, size: 24),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ACTION REQUIRED', style: TextStyle(color: AppTheme.red, fontWeight: FontWeight.bold, fontSize: 11)),
                          SizedBox(height: 4),
                          Text(
                            'Please complete your payment within 10 minutes of booking to avoid automatic cancellation.',
                            style: TextStyle(color: AppTheme.text, fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            const Text('LIVE MILESTONES', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textDim)),
            const SizedBox(height: 16),
            _buildMilestoneLine('1', 'Booking Placed', 'Your self-drive vehicle reservation is recorded in our system.', stage1),
            _buildMilestoneLine('2', 'KYC Driver License Verification', 'Admin will audit and verify your driver profile license details.', stage2),
            _buildMilestoneLine('3', 'Reservation / Security Payment', 'Ensure downpayment or security deposit is confirmed by finance.', stage3),
            _buildMilestoneLine('4', 'Vehicle Handover & Key Collection', 'Vehicle key has been handed over at the designated collection depot.', stage4),
            _buildMilestoneLine('5', 'Rental Completed & Deposit Settled', 'Return inspection passed and remaining outstanding deposit settled.', stage5),
            
            if (stage5 && booking.inspections.any((i) => i.type == 'return')) ...[
              const SizedBox(height: 24),
              const Text('POST-RENTAL INSPECTION REPORT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textDim)),
              const SizedBox(height: 12),
              Card(
                color: AppTheme.darkCard,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildReportRow('Type', 'RETURN INSPECTION', isTitle: true),
                      const Divider(color: AppTheme.line, height: 24),
                      _buildReportRow('End Odometer', '${booking.inspections.firstWhere((i) => i.type == 'return').odometer} KM'),
                      _buildReportRow('Fuel Level', '${booking.inspections.firstWhere((i) => i.type == 'return').fuel}%'),
                      const SizedBox(height: 8),
                      const Text('Notes:', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
                      Text(booking.inspections.firstWhere((i) => i.type == 'return').notes, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
              ),
            ],

            const Divider(height: 48, color: AppTheme.line),
            if (booking.outstandingBalance > 0 && booking.status != 'cancelled' && booking.status != 'rejected' && booking.status != 'completed') ...[
              ElevatedButton.icon(
                onPressed: _openPaymentSheet,
                icon: const Icon(Icons.payment, size: 18),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.orange, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                label: const Text('Send Full GCash Payment', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 24),
            ],
            const Text('PAYMENT HISTORY LOGS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textDim)),
            const SizedBox(height: 12),
            if (booking.payments.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Text('No payments recorded for this booking yet.', style: TextStyle(color: AppTheme.muted, fontSize: 13)),
              )
            else
              ...booking.payments.map((p) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('₱${p.amount.toStringAsFixed(2)} via ${p.method.toUpperCase()}'),
                    subtitle: Text('${p.date} · ${p.notes}'),
                    trailing: Text(p.status.toUpperCase(),
                        style: TextStyle(color: p.status == 'approved' || p.status == 'verified' ? AppTheme.green : AppTheme.yellow, fontWeight: FontWeight.bold, fontSize: 12)),
                  )),
          ],
        ),
      ),
    );
  }

  Widget _buildReportRow(String label, String value, {bool isTitle = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
          Text(value, style: TextStyle(fontSize: 14, fontWeight: isTitle ? FontWeight.bold : FontWeight.normal, color: isTitle ? AppTheme.orangeLight : Colors.white)),
        ],
      ),
    );
  }

  Widget _buildMilestoneLine(String step, String title, String subtitle, bool isCompleted) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              color: isCompleted ? AppTheme.green.withOpacity(0.15) : AppTheme.darkCard,
              shape: BoxShape.circle,
              border: Border.all(color: isCompleted ? AppTheme.green : AppTheme.line, width: 2),
            ),
            child: Center(
              child: isCompleted
                  ? const Icon(Icons.check, color: AppTheme.green, size: 16)
                  : Text(step, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.muted)),
            ),
          ),
          Container(width: 2, height: 48, color: isCompleted ? AppTheme.green : AppTheme.line),
        ]),
        const SizedBox(width: 16),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: isCompleted ? AppTheme.text : AppTheme.muted)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.textDim)),
            const SizedBox(height: 20),
          ],
        )),
      ],
    );
  }
}
