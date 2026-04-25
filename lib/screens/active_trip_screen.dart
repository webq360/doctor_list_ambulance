import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../core/api_client.dart';

class ActiveTripScreen extends StatefulWidget {
  final Map<String, dynamic> request;
  const ActiveTripScreen({super.key, required this.request});

  @override
  State<ActiveTripScreen> createState() => _ActiveTripScreenState();
}

class _ActiveTripScreenState extends State<ActiveTripScreen> {
  GoogleMapController? _mapCtrl;
  LatLng? _driverPos;
  Timer? _locationTimer;
  bool _updatingStatus = false;
  late Map<String, dynamic> _request;

  static const _tripFlow = ['accepted', 'on_the_way', 'arrived', 'trip_started', 'completed'];
  static const _btnLabel = {
    'accepted': 'Start Navigation →',
    'on_the_way': 'Mark Arrived',
    'arrived': 'Start Trip',
    'trip_started': 'End Trip',
  };
  static const _btnColor = {
    'accepted': Color(0xFF2B3EE6),
    'on_the_way': Color(0xFF9C27B0),
    'arrived': Color(0xFF4CAF50),
    'trip_started': Color(0xFFFF3B30),
  };

  @override
  void initState() {
    super.initState();
    _request = widget.request;
    _startLocationSharing();
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    _mapCtrl?.dispose();
    super.dispose();
  }

  Future<void> _startLocationSharing() async {
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.deniedForever) return;

    _locationTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      try {
        final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
        final ll = LatLng(pos.latitude, pos.longitude);
        if (mounted) setState(() => _driverPos = ll);
        _mapCtrl?.animateCamera(CameraUpdate.newLatLng(ll));

        await ApiClient.dio.post('/ambulance-requests/${_request['_id']}/location', data: {
          'lat': pos.latitude,
          'lng': pos.longitude,
        });
      } catch (_) {}
    });
  }

  Future<void> _nextStatus() async {
    final current = _request['status'] as String;
    final idx = _tripFlow.indexOf(current);
    if (idx < 0 || idx >= _tripFlow.length - 1) return;
    final next = _tripFlow[idx + 1];

    setState(() => _updatingStatus = true);
    try {
      final res = await ApiClient.dio.patch('/ambulance-requests/${_request['_id']}/status', data: {'status': next});
      if (mounted) setState(() { _request = res.data as Map<String, dynamic>; _updatingStatus = false; });
      if (next == 'completed') {
        _locationTimer?.cancel();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Trip completed!'), backgroundColor: Color(0xFF4CAF50)));
          Navigator.pop(context);
        }
      }
    } catch (_) {
      if (mounted) setState(() => _updatingStatus = false);
    }
  }

  Set<Marker> get _markers {
    final markers = <Marker>{};
    final pickup = _request['pickupLocation'];
    if (pickup != null) {
      markers.add(Marker(
        markerId: const MarkerId('pickup'),
        position: LatLng((pickup['lat'] as num).toDouble(), (pickup['lng'] as num).toDouble()),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: const InfoWindow(title: 'Patient Pickup'),
      ));
    }
    if (_driverPos != null) {
      markers.add(Marker(
        markerId: const MarkerId('driver'),
        position: _driverPos!,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
        infoWindow: const InfoWindow(title: 'You'),
      ));
    }
    return markers;
  }

  LatLng get _initialCamera {
    final pickup = _request['pickupLocation'];
    if (pickup != null) return LatLng((pickup['lat'] as num).toDouble(), (pickup['lng'] as num).toDouble());
    return const LatLng(23.8103, 90.4125);
  }

  @override
  Widget build(BuildContext context) {
    final status = _request['status'] as String? ?? 'accepted';
    final patient = _request['patientId'];
    final pickup = _request['pickupLocation']?['address'] ?? '';
    final dest = _request['destination']?['address'] ?? '';
    final btnLabel = _btnLabel[status];
    final btnColor = _btnColor[status] ?? const Color(0xFF2B3EE6);

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Active Trip', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: Column(
        children: [
          // Map
          Expanded(
            flex: 5,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(target: _initialCamera, zoom: 14),
              markers: _markers,
              onMapCreated: (ctrl) => _mapCtrl = ctrl,
              myLocationEnabled: true,
              myLocationButtonEnabled: true,
              zoomControlsEnabled: false,
            ),
          ),

          // Bottom panel
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, -3))],
            ),
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).padding.bottom + 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status chip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: btnColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                  child: Text(status.replaceAll('_', ' ').toUpperCase(),
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: btnColor)),
                ),
                const SizedBox(height: 12),

                // Patient info
                Row(children: [
                  const Icon(Icons.person_outline, size: 16, color: Color(0xFF888888)),
                  const SizedBox(width: 8),
                  Text(patient?['name'] ?? 'Patient', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  Text(patient?['phone'] ?? '', style: const TextStyle(fontSize: 13, color: Color(0xFF2B3EE6))),
                ]),
                const SizedBox(height: 8),

                // Route
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.location_on_rounded, size: 14, color: Color(0xFF4CAF50)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(pickup, style: const TextStyle(fontSize: 12, color: Color(0xFF555555)))),
                ]),
                const SizedBox(height: 4),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.flag_rounded, size: 14, color: Color(0xFFFF3B30)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(dest, style: const TextStyle(fontSize: 12, color: Color(0xFF555555)))),
                ]),

                if (btnLabel != null) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity, height: 48,
                    child: ElevatedButton(
                      onPressed: _updatingStatus ? null : _nextStatus,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: btnColor, foregroundColor: Colors.white,
                        elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _updatingStatus
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(btnLabel, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
