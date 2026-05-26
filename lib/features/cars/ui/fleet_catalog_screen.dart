import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:orange_crush_mobile/core/services/firestore_service.dart';
import 'package:orange_crush_mobile/core/theme/app_theme.dart';
import 'package:orange_crush_mobile/features/cars/ui/vehicle_detail_screen.dart';
import 'package:orange_crush_mobile/data/models/models.dart';

class FleetCatalogScreen extends StatefulWidget {
  const FleetCatalogScreen({super.key});

  @override
  State<FleetCatalogScreen> createState() => _FleetCatalogScreenState();
}

class _FleetCatalogScreenState extends State<FleetCatalogScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  List<Vehicle> _vehicles = [];
  bool _isLoading = true;

  DateTime? _pickupDate;
  DateTime? _returnDate;
  String _selectedType = 'All';
  String _selectedCapacity = 'Any';

  final List<String> _filters = ['All', 'Sedan', 'SUV', 'Sport', 'Crossover', 'Pickup Truck', 'MPV'];
  final List<String> _capacities = ['Any', '2', '4', '5', '7', '8'];

  @override
  void initState() {
    super.initState();
    _loadVehicles();
  }

  Future<void> _loadVehicles() async {
    setState(() => _isLoading = true);
    
    // In Phase 2, we listen to the real-time stream from Firestore
    _firestoreService.getVehicles().listen((list) {
      if (mounted) {
        setState(() {
          // Local filtering for mock demo
          _vehicles = list.where((v) {
            bool matchesType = _selectedType == 'All' || v.type == _selectedType;
            bool matchesCap = _selectedCapacity == 'Any' || v.capacity >= (int.tryParse(_selectedCapacity) ?? 0);
            return matchesType && matchesCap;
          }).toList();
          _isLoading = false;
        });
      }
    });
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Select Date';
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> _selectDate(BuildContext context, bool isPickup) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isPickup
          ? (_pickupDate ?? DateTime.now())
          : (_returnDate ?? (_pickupDate ?? DateTime.now()).add(const Duration(days: 1))),
      firstDate: isPickup ? DateTime.now() : (_pickupDate ?? DateTime.now()),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(primary: AppTheme.orange, onPrimary: Colors.white, surface: AppTheme.darkCard, onSurface: AppTheme.text),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isPickup) {
          _pickupDate = picked;
          if (_returnDate != null && _returnDate!.isBefore(_pickupDate!)) {
            _returnDate = _pickupDate!.add(const Duration(days: 1));
          }
        } else {
          _returnDate = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        title: const Text('OrangeCrush Fleet', style: TextStyle(fontWeight: FontWeight.w900)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _loadVehicles)],
      ),
      body: RefreshIndicator(
        onRefresh: _loadVehicles,
        color: AppTheme.orange,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            // ── DATE/FILTER PANEL ──
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.darkCard,
                border: Border.all(color: AppTheme.line),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.08),
                      border: Border.all(color: Colors.orange.withOpacity(0.15)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(children: [
                      Icon(Icons.calendar_month_rounded, color: AppTheme.orangeLight, size: 24),
                      SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Select your rental dates first', style: TextStyle(color: AppTheme.orangeLight, fontWeight: FontWeight.bold, fontSize: 13)),
                        SizedBox(height: 2),
                        Text('Pick a pickup and return date to see only available vehicles for your trip.', style: TextStyle(color: AppTheme.muted, fontSize: 10.5, height: 1.2)),
                      ])),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('PICKUP DATE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.muted)),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: () => _selectDate(context, true),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(border: Border.all(color: AppTheme.line), borderRadius: BorderRadius.circular(12), color: AppTheme.darkBg),
                          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Text(_pickupDate != null ? _formatDate(_pickupDate) : 'Select Date',
                                style: TextStyle(color: _pickupDate != null ? AppTheme.text : AppTheme.muted, fontSize: 13, fontWeight: _pickupDate != null ? FontWeight.bold : FontWeight.normal)),
                            const Icon(Icons.calendar_today, size: 14, color: AppTheme.muted),
                          ]),
                        ),
                      ),
                    ])),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('RETURN DATE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.muted)),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: () => _selectDate(context, false),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(border: Border.all(color: AppTheme.line), borderRadius: BorderRadius.circular(12), color: AppTheme.darkBg),
                          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Text(_returnDate != null ? _formatDate(_returnDate) : 'Select Date',
                                style: TextStyle(color: _returnDate != null ? AppTheme.text : AppTheme.muted, fontSize: 13, fontWeight: _returnDate != null ? FontWeight.bold : FontWeight.normal)),
                            const Icon(Icons.calendar_today, size: 14, color: AppTheme.muted),
                          ]),
                        ),
                      ),
                    ])),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('VEHICLE TYPE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.muted)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(border: Border.all(color: AppTheme.line), borderRadius: BorderRadius.circular(12), color: AppTheme.darkBg),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedType, isExpanded: true, dropdownColor: AppTheme.darkCard,
                            icon: const Icon(Icons.keyboard_arrow_down, color: AppTheme.muted, size: 18),
                            items: _filters.map((type) => DropdownMenuItem<String>(
                              value: type,
                              child: Text(type == 'All' ? 'All Types' : type, style: const TextStyle(fontSize: 13, color: AppTheme.text)),
                            )).toList(),
                            onChanged: (val) { if (val != null) setState(() => _selectedType = val); },
                          ),
                        ),
                      ),
                    ])),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('MIN CAPACITY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.muted)),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(border: Border.all(color: AppTheme.line), borderRadius: BorderRadius.circular(12), color: AppTheme.darkBg),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedCapacity, isExpanded: true, dropdownColor: AppTheme.darkCard,
                            icon: const Icon(Icons.keyboard_arrow_down, color: AppTheme.muted, size: 18),
                            items: _capacities.map((cap) => DropdownMenuItem<String>(
                              value: cap,
                              child: Text(cap == 'Any' ? 'Any Capacity' : '$cap Seats', style: const TextStyle(fontSize: 13, color: AppTheme.text)),
                            )).toList(),
                            onChanged: (val) { if (val != null) setState(() => _selectedCapacity = val); },
                          ),
                        ),
                      ),
                    ])),
                  ]),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadVehicles,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.orange, foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0,
                    ),
                    child: const Text('Show Available Cars', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4),
              child: Text(
                _pickupDate != null && _returnDate != null ? 'AVAILABLE VEHICLES (${_vehicles.length})' : 'ALL VEHICLES (${_vehicles.length})',
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.muted, letterSpacing: 1),
              ),
            ),
            const SizedBox(height: 8),
            if (_isLoading)
              const Padding(padding: EdgeInsets.symmetric(vertical: 48.0), child: Center(child: CircularProgressIndicator(color: AppTheme.orange)))
            else if (_vehicles.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(vertical: 48.0), child: Center(child: Text('No vehicles available for these options.', style: TextStyle(color: AppTheme.muted))))
            else
              ..._vehicles.map((vehicle) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(
                          builder: (context) => VehicleDetailScreen(vehicle: vehicle, initialPickupDate: _pickupDate, initialReturnDate: _returnDate),
                        ));
                      },
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                          child: Stack(
                            children: [
                              Container(color: AppTheme.darkCard, height: 180, width: double.infinity, child: const Center(child: Icon(Icons.directions_car, color: Colors.white10, size: 48))),
                              Builder(
                                builder: (context) {
                                  final imageUrl = vehicle.imageUrl;
                                  
                                  // HANDLE BASE64 / DATA URLs
                                  if (imageUrl.startsWith('data:image')) {
                                    try {
                                      final base64String = imageUrl.split(',').last;
                                      return Image.memory(
                                        base64Decode(base64String),
                                        height: 180,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) => _buildErrorPlaceholder(),
                                      );
                                    } catch (e) {
                                      return _buildErrorPlaceholder();
                                    }
                                  }

                                  // NORMAL NETWORK URLs
                                  return Image.network(
                                    imageUrl,
                                    height: 180,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    loadingBuilder: (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return Container(color: AppTheme.darkCard, height: 180, child: const Center(child: CircularProgressIndicator(strokeWidth: 2)));
                                    },
                                    errorBuilder: (context, error, stackTrace) => _buildErrorPlaceholder(),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(vehicle.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text('${vehicle.type} • ${vehicle.capacity} Seats', style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                            ]),
                            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                              const Text('Starts at', style: TextStyle(color: AppTheme.orangeLight, fontWeight: FontWeight.bold, fontSize: 10)),
                              Text('₱${vehicle.pricePerDay.toStringAsFixed(0)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.text)),
                              const Text('/ day', style: TextStyle(color: AppTheme.muted, fontSize: 10)),
                            ]),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorPlaceholder() {
    return Container(
      color: AppTheme.darkCard,
      height: 180,
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.broken_image_outlined, color: Colors.white24, size: 40),
            SizedBox(height: 8),
            Text('Image Unavailable', style: TextStyle(color: Colors.white24, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}
