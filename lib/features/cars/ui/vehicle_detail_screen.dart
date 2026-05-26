import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:orange_crush_mobile/core/constants/globals.dart';
import 'package:orange_crush_mobile/core/services/firestore_service.dart';
import 'package:orange_crush_mobile/features/auth/data/auth_repository.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/data/models/models.dart';
import 'package:orange_crush_mobile/features/cars/ui/availability_calendar.dart';

class VehicleDetailScreen extends StatefulWidget {
  final Vehicle vehicle;
  final DateTime? initialPickupDate;
  final DateTime? initialReturnDate;
  const VehicleDetailScreen({
    super.key,
    required this.vehicle,
    this.initialPickupDate,
    this.initialReturnDate,
  });

  @override
  State<VehicleDetailScreen> createState() => _VehicleDetailScreenState();
}

class _VehicleDetailScreenState extends State<VehicleDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  DateTime? _pickupDate;
  DateTime? _returnDate;


  bool _isLoadingPricing = false;
  bool _termsAccepted = false;
  Map<String, dynamic>? _pricingDetails;

  @override
  void initState() {
    super.initState();
    _pickupDate = widget.initialPickupDate;
    _returnDate = widget.initialReturnDate;
    if (_pickupDate != null && _returnDate != null) {
      _fetchPricing();
    }
  }

  int get _rentalDays {
    if (_pickupDate == null || _returnDate == null) return 0;
    return _returnDate!.difference(_pickupDate!).inDays + 1;
  }

  double get _totalPrice => _rentalDays * widget.vehicle.pricePerDay;

  DateTime? get _turnaroundDate {
    if (_returnDate == null) return null;
    return _returnDate!.add(const Duration(days: 1));
  }

  Future<void> _selectDates() async {
    // 1. Fetch existing bookings for this vehicle to block dates in the picker
    final snapshot = await _firestoreService.getVehicleBookingsStream(widget.vehicle.id).first;
    final List<DateTime> blockedDates = [];
    
    for (var b in snapshot) {
      final status = b['status']?.toString() ?? '';
      if (status == 'cancelled' || status == 'rejected') continue;
      
      final start = DateTime.parse(b['pickupDate']);
      final end = DateTime.parse(b['returnDate']);
      
      // Add all dates from start to end + 1 day (Turnaround)
      for (int i = 0; i <= end.difference(start).inDays + 1; i++) {
        blockedDates.add(start.add(Duration(days: i)));
      }
    }

    if (!mounted) return;

    final pickedRange = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      initialDateRange: _pickupDate != null && _returnDate != null
          ? DateTimeRange(start: _pickupDate!, end: _returnDate!)
          : null,
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.orange, 
              onPrimary: Colors.white, 
              surface: AppTheme.darkCard, 
              onSurface: AppTheme.text,
              secondary: AppTheme.orangeLight,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedRange != null) {
      // 2. Double check the range itself doesn't contain any blocked dates
      // (The predicate blocks individual days from being the start/end, 
      // but we should ensure the middle isn't blocked either)
      bool hasBlockedDateInRange = false;
      for (int i = 0; i <= pickedRange.end.difference(pickedRange.start).inDays; i++) {
        final dateInRange = pickedRange.start.add(Duration(days: i));
        if (blockedDates.any((d) => d.year == dateInRange.year && d.month == dateInRange.month && d.day == dateInRange.day)) {
          hasBlockedDateInRange = true;
          break;
        }
      }

      if (hasBlockedDateInRange) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('⚠️ Selected range includes already booked dates.'), backgroundColor: AppTheme.red),
        );
        return;
      }

      setState(() {
        _pickupDate = pickedRange.start;
        _returnDate = pickedRange.end;
        _pricingDetails = null;
      });
      _fetchPricing();
    }
  }

  Future<void> _fetchPricing() async {
    if (_pickupDate == null || _returnDate == null) return;
    setState(() => _isLoadingPricing = true);
    
    // Phase 2: Simple Local pricing logic (Legacy API had complex multiplier logic)
    await Future.delayed(const Duration(milliseconds: 500));
    
    if (mounted) {
      setState(() {
        _pricingDetails = {
          'base_price': _totalPrice,
          'final_price': _totalPrice,
          'demand_multiplier': 1.0,
          'timeline_multiplier': 1.0,
          'availability_multiplier': 1.0,
          'combined_multiplier': 1.0,
        };
        _isLoadingPricing = false;
      });
    }
  }

  void _confirmBooking() async {
    if (!_termsAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ Please read and accept the Terms & Conditions before booking.'), backgroundColor: AppTheme.orange),
      );
      return;
    }
    if (sessionUser.kycStatus != 'verified') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚠️ Driver KYC Profile required. You must have a VERIFIED license!'), backgroundColor: AppTheme.red),
      );
      return;
    }

    showDialog(context: context, barrierDismissible: false, builder: (context) => const Center(child: CircularProgressIndicator(color: AppTheme.orange)));

    try {
      final pickupStr = "${_pickupDate!.year}-${_pickupDate!.month.toString().padLeft(2, '0')}-${_pickupDate!.day.toString().padLeft(2, '0')}";
      final returnStr = "${_returnDate!.year}-${_returnDate!.month.toString().padLeft(2, '0')}-${_returnDate!.day.toString().padLeft(2, '0')}";
      
      // Sync latest KYC status and Name before booking to ensure it's not 'Anonymous User' or 'unverified'
      final profile = await AuthRepository().fetchProfile();
      if (profile != null) {
        sessionUser.uid = profile['uid'] ?? '';
        sessionUser.firstName = profile['firstName'] ?? '';
        sessionUser.lastName = profile['lastName'] ?? '';
        sessionUser.email = profile['email'] ?? '';
        sessionUser.phone = profile['phone'] ?? '';
        sessionUser.licenseNumber = profile['licenseNumber'] ?? '';
        sessionUser.kycStatus = profile['kycStatus'] ?? 'unverified';
      }
      
      // Final Availability Check (Anti-Double Booking)
      final available = await _firestoreService.isVehicleAvailable(widget.vehicle.id, _pickupDate!, _returnDate!);
      if (!available) {
        if (!mounted) return;
        Navigator.pop(context); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('⚠️ Sorry, these dates were just taken/held. Please choose other dates.'), backgroundColor: AppTheme.red),
        );
        return;
      }

      await _firestoreService.createBooking({
        'userId': sessionUser.uid, 
        'customerName': sessionUser.fullName,
        'vehicleId': widget.vehicle.id,
        'vehicleName': '${widget.vehicle.brand} ${widget.vehicle.name}',
        'vehicle': widget.vehicle.toJson(), // Store full vehicle for the dashboard model
        'pickupDate': pickupStr,
        'returnDate': returnStr,
        'totalAmount': (_pricingDetails?['final_price'] ?? _totalPrice),
        'paidAmount': 0.0,
        'securityDeposit': 0.0,
        'status': 'pending_payment', // Per business process, all bookings start as pending_payment
      });

      if (!mounted) return;
      Navigator.pop(context); // Close loading card

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('🎉 Reservation Placed!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your car booking has been submitted and is now pending payment.',
                style: TextStyle(color: AppTheme.text),
              ),
              SizedBox(height: 12),
              Text(
                '⚠️ IMPORTANT: You have 10 MINUTES to complete the GCash payment and upload the receipt. After 10 minutes, this hold will automatically expire and the vehicle will be released to other customers.',
                style: TextStyle(color: AppTheme.orangeLight, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ],
          ),
          backgroundColor: AppTheme.dark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: AppTheme.line)),
          actions: [
            TextButton(
              onPressed: () { Navigator.pop(context); Navigator.pop(context); },
              child: const Text('View My Rentals', style: TextStyle(color: AppTheme.orange, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Failed to place reservation: $e'), backgroundColor: AppTheme.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Builder(
                builder: (context) {
                  final imageUrl = widget.vehicle.imageUrl;
                  
                  if (imageUrl.startsWith('data:image')) {
                    try {
                      final base64String = imageUrl.split(',').last;
                      return Image.memory(
                        base64Decode(base64String),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(color: AppTheme.darkCard, child: const Icon(Icons.error_outline, size: 64)),
                      );
                    } catch (e) {
                      return Container(color: AppTheme.darkCard, child: const Icon(Icons.broken_image, size: 64));
                    }
                  }

                  return Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(color: AppTheme.darkCard, child: const Icon(Icons.image_not_supported, size: 64)),
                  );
                },
              ),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(widget.vehicle.name, style: Theme.of(context).textTheme.headlineMedium),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: AppTheme.orange.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                      child: Text('₱${widget.vehicle.pricePerDay.toStringAsFixed(0)}/day', style: const TextStyle(color: AppTheme.orangeLight, fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ]),
                  const SizedBox(height: 4),
                  Text('${widget.vehicle.brand} · ${widget.vehicle.type}', style: const TextStyle(color: AppTheme.muted)),
                  const Divider(height: 32, color: AppTheme.line),

                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    _buildSpecIcon(Icons.airline_seat_recline_normal, '${widget.vehicle.capacity} Seats'),
                    _buildSpecIcon(Icons.settings, widget.vehicle.transmission),
                    _buildSpecIcon(Icons.local_gas_station, widget.vehicle.fuel),
                  ]),
                  const SizedBox(height: 32),

                  // Real-time Availability Calendar
                  StreamBuilder<List<Map<String, dynamic>>>(
                    stream: _firestoreService.getVehicleBookingsStream(widget.vehicle.id),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator(color: AppTheme.orange, strokeWidth: 2));
                      }
                      final bookings = snapshot.data ?? [];
                      return AvailabilityCalendar(bookings: bookings);
                    },
                  ),
                  const SizedBox(height: 32),

                  // Date Picker Box
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.darkCard,
                      border: Border.all(color: _pickupDate != null ? AppTheme.orange.withValues(alpha: 0.3) : AppTheme.line),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Row(children: [
                        Icon(Icons.date_range, color: AppTheme.orange, size: 18),
                        SizedBox(width: 8),
                        Text('SELECT RENTAL DATES', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.textDim)),
                      ]),
                      const SizedBox(height: 14),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('PICKUP', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
                          const SizedBox(height: 4),
                          Text(_pickupDate != null ? '${_pickupDate!.month}/${_pickupDate!.day}/${_pickupDate!.year}' : 'Select Date',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ]),
                        const Icon(Icons.arrow_forward, color: AppTheme.muted, size: 16),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('RETURN', style: TextStyle(fontSize: 10, color: AppTheme.muted)),
                          const SizedBox(height: 4),
                          Text(_returnDate != null ? '${_returnDate!.month}/${_returnDate!.day}/${_returnDate!.year}' : 'Select Date',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ]),
                      ]),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _selectDates,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.darkCard, side: const BorderSide(color: AppTheme.line),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: const Text('Change Dates', style: TextStyle(color: AppTheme.text, fontSize: 13)),
                      ),
                    ]),
                  ),

                  if (_returnDate != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.orange.withValues(alpha: 0.06),
                        border: Border.all(color: AppTheme.orange.withValues(alpha: 0.18)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(children: [
                        const Icon(Icons.build_circle_outlined, color: AppTheme.orange, size: 20),
                        const SizedBox(width: 10),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('🔧 Turnaround Date: ${_turnaroundDate!.month}/${_turnaroundDate!.day}/${_turnaroundDate!.year}',
                              style: const TextStyle(color: AppTheme.orangeLight, fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 2),
                          const Text('This car will be locked out on this day for deep cleaning and preventative safety inspection.',
                              style: TextStyle(color: AppTheme.muted, fontSize: 11)),
                        ])),
                      ]),
                    ),
                  ],
                  const SizedBox(height: 24),

                  if (_rentalDays > 0) ...[
                    const Text('PRICE BREAKDOWN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.textDim)),
                    const SizedBox(height: 8),
                    if (_isLoadingPricing)
                      const Center(child: Padding(padding: EdgeInsets.all(16.0), child: CircularProgressIndicator(color: AppTheme.orange, strokeWidth: 2)))
                    else if (_pricingDetails != null) ...[
                      _buildPriceRow('Daily Rate', '₱${widget.vehicle.pricePerDay.toStringAsFixed(0)}'),
                      _buildPriceRow('Duration', '$_rentalDays days'),
                      _buildPriceRow('Base Subtotal', '₱${_pricingDetails!['base_price'].toStringAsFixed(2)}'),
                      Builder(builder: (context) {
                        double combined = _pricingDetails!['combined_multiplier'] ??
                            ((_pricingDetails!['demand_multiplier'] ?? 1.0) * 
                             (_pricingDetails!['timeline_multiplier'] ?? 1.0) * 
                             (_pricingDetails!['availability_multiplier'] ?? 1.0));
                        if (combined > 1.01) {
                          double extra = _pricingDetails!['final_price'] - _pricingDetails!['base_price'];
                          return _buildPriceRow('Dynamic Demand Adjustment', '+ ₱${extra.toStringAsFixed(2)}', valueColor: AppTheme.red);
                        } else if (combined < 0.99) {
                          double discount = _pricingDetails!['base_price'] - _pricingDetails!['final_price'];
                          return _buildPriceRow('Early Bird Discount', '- ₱${discount.toStringAsFixed(2)}', valueColor: Colors.green);
                        }
                        return const SizedBox.shrink();
                      }),
                      const SizedBox(height: 12),
                      _buildPriceRow('Total', '₱${_pricingDetails!['final_price'].toStringAsFixed(2)}', isBold: true, valueColor: AppTheme.orangeLight),
                    ] else ...[
                      _buildPriceRow('Daily Rate', '₱${widget.vehicle.pricePerDay.toStringAsFixed(2)}'),
                      _buildPriceRow('Duration', '$_rentalDays days'),
                      _buildPriceRow('Rental Rate ($_rentalDays days)', '₱${_totalPrice.toStringAsFixed(2)}', isBold: true),
                    ],
                    const Divider(color: AppTheme.line, height: 16),
                    _buildPriceRow('Estimated Total to Pay', '₱${(_pricingDetails != null ? _pricingDetails!['final_price'] : _totalPrice).toStringAsFixed(2)}', isBold: true, valueColor: AppTheme.orangeLight),
                    if (_pricingDetails != null) ...[
                      Builder(builder: (context) {
                        double combined = _pricingDetails!['combined_multiplier'] ??
                            ((_pricingDetails!['demand_multiplier'] ?? 1.0) * 
                             (_pricingDetails!['timeline_multiplier'] ?? 1.0) * 
                             (_pricingDetails!['availability_multiplier'] ?? 1.0));
                        if (combined < 0.99) {
                          return const Padding(
                            padding: EdgeInsets.only(top: 8.0),
                            child: Text('🎉 Includes Early Bird Discount!', style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold), textAlign: TextAlign.right),
                          );
                        }
                        return const SizedBox.shrink();
                      }),
                    ],
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Checkbox(
                          value: _termsAccepted,
                          onChanged: (val) => setState(() => _termsAccepted = val ?? false),
                          activeColor: AppTheme.orange,
                          side: const BorderSide(color: AppTheme.line),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: _showTermsDialog,
                            child: const Text.rich(
                              TextSpan(
                                text: 'I agree to the ',
                                style: TextStyle(color: AppTheme.muted, fontSize: 13),
                                children: [
                                  TextSpan(
                                    text: 'Terms and Conditions',
                                    style: TextStyle(color: AppTheme.orangeLight, fontWeight: FontWeight.bold, decoration: TextDecoration.underline),
                                  ),
                                  TextSpan(text: ' of the rental agreement.'),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],

                  ElevatedButton(
                    onPressed: _rentalDays > 0 ? _confirmBooking : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.orange, foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      disabledBackgroundColor: AppTheme.darkCard,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Book Reservation Now', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecIcon(IconData icon, String text) {
    return Container(
      width: 100,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(color: AppTheme.darkCard, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
      child: Column(children: [
        Icon(icon, color: AppTheme.orangeLight, size: 24),
        const SizedBox(height: 6),
        Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  Widget _buildPriceRow(String label, String value, {bool isBold = false, Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: TextStyle(fontSize: 14, color: isBold ? AppTheme.text : AppTheme.muted, fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
        Text(value, style: TextStyle(fontSize: 14, color: valueColor ?? AppTheme.text, fontWeight: isBold ? FontWeight.w900 : FontWeight.normal)),
      ]),
    );
  }
  void _showTermsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.dark,
        title: const Text('Rental Terms & Conditions', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTermsSection('1. Rental Duration', 'Vehicles are rented on a 24-hour basis. Late returns are subject to extra charges.'),
                _buildTermsSection('2. Driver Requirements', 'The primary driver must have a valid non-professional or professional driver\'s license and be at least 21 years old.'),
                _buildTermsSection('3. Fuel Policy', 'The vehicle must be returned with the same level of fuel as at the time of pickup.'),
                _buildTermsSection('4. Insurance & Liability', 'Renter is liable for any damages not covered by insurance. A security deposit is required.'),
                _buildTermsSection('5. Prohibited Use', 'Vehicles shall not be used for illegal acts, racing, or off-roading unless specified.'),
                _buildTermsSection('6. Cancellation', 'Cancellations within 24 hours of pickup may incur a fee of one day\'s rental rate.'),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('UNDERSTOOD', style: TextStyle(color: AppTheme.orange, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Widget _buildTermsSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: AppTheme.orangeLight, fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 4),
          Text(content, style: const TextStyle(color: AppTheme.text, fontSize: 13)),
        ],
      ),
    );
  }
}
