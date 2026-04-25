import 'package:flutter/material.dart';
import '../core/api_client.dart';

class RequestDetailScreen extends StatefulWidget {
  final Map<String, dynamic> request;
  const RequestDetailScreen({super.key, required this.request});

  @override
  State<RequestDetailScreen> createState() => _RequestDetailScreenState();
}

class _RequestDetailScreenState extends State<RequestDetailScreen> {
  final _fareCtrl = TextEditingController();
  final _timeCtrl = TextEditingController();
  final _distCtrl = TextEditingController();
  bool _submitting = false;
  bool _bidPlaced = false;
  List<dynamic> _myBids = [];

  @override
  void initState() {
    super.initState();
    _loadMyBids();
  }

  @override
  void dispose() {
    _fareCtrl.dispose();
    _timeCtrl.dispose();
    _distCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMyBids() async {
    try {
      final res = await ApiClient.dio.get('/ambulance-requests/${widget.request['_id']}/bids');
      if (mounted) setState(() => _myBids = res.data as List);
    } catch (_) {}
  }

  Future<void> _placeBid() async {
    final fare = double.tryParse(_fareCtrl.text.trim());
    final time = int.tryParse(_timeCtrl.text.trim());
    final dist = double.tryParse(_distCtrl.text.trim());

    if (fare == null || time == null || dist == null || fare <= 0 || time <= 0 || dist <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields with valid values'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await ApiClient.dio.post('/ambulance-requests/${widget.request['_id']}/bids', data: {
        'fare': fare,
        'estimatedTime': time,
        'estimatedDistance': dist,
      });
      if (mounted) {
        setState(() { _submitting = false; _bidPlaced = true; });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bid placed! Waiting for patient to accept.'), backgroundColor: Color(0xFF4CAF50)),
        );
        _loadMyBids();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to place bid. Try again.'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.request;
    final patient = req['patientId'];
    final address = req['pickupLocation']?['address'] ?? '';
    final tripType = req['tripType'] ?? 'instant';
    final scheduledTime = req['scheduledTime'];
    final status = req['status'] as String? ?? 'pending';
    final canBid = status == 'pending' || status == 'bidding';

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B35),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Request Details', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Patient info card
            _InfoCard(
              title: 'Patient Info',
              icon: Icons.person_rounded,
              iconColor: const Color(0xFF2B3EE6),
              children: [
                _InfoRow(icon: Icons.person_outline, label: 'Name', value: patient?['name'] ?? 'N/A'),
                _InfoRow(icon: Icons.phone_outlined, label: 'Phone', value: patient?['phone'] ?? 'N/A', valueColor: const Color(0xFF2B3EE6)),
              ],
            ),
            const SizedBox(height: 14),

            // Trip info card
            _InfoCard(
              title: 'Trip Info',
              icon: Icons.route_rounded,
              iconColor: const Color(0xFFFF6B35),
              children: [
                _InfoRow(
                  icon: tripType == 'instant' ? Icons.flash_on_rounded : Icons.calendar_today_rounded,
                  label: 'Type',
                  value: tripType == 'instant' ? 'Instant' : 'Scheduled',
                  valueColor: tripType == 'instant' ? const Color(0xFFFF6B35) : const Color(0xFF2B3EE6),
                ),
                _InfoRow(icon: Icons.location_on_rounded, label: 'Pickup', value: address),
                if (req['destination']?['address'] != null)
                  _InfoRow(icon: Icons.flag_rounded, label: 'Destination', value: req['destination']['address'] as String),
                if (scheduledTime != null)
                  _InfoRow(icon: Icons.access_time, label: 'Scheduled', value: _formatTime(scheduledTime)),
                _InfoRow(
                  icon: Icons.info_outline,
                  label: 'Status',
                  value: status.toUpperCase(),
                  valueColor: status == 'accepted' ? const Color(0xFF4CAF50) : const Color(0xFFFF9500),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Existing bids
            if (_myBids.isNotEmpty) ...[
              _InfoCard(
                title: 'All Bids (${_myBids.length})',
                icon: Icons.local_offer_rounded,
                iconColor: const Color(0xFF9C27B0),
                children: _myBids.map((bid) {
                  final isAccepted = bid['status'] == 'accepted';
                  return Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isAccepted ? const Color(0xFFF0FFF4) : const Color(0xFFF8F9FF),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isAccepted ? const Color(0xFF4CAF50).withValues(alpha: 0.4) : const Color(0xFFE0E4FF),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(bid['ambulanceUserId']?['name'] ?? 'Driver',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                              Text('৳${bid['fare']}  •  ${bid['estimatedTime']} min  •  ${bid['estimatedDistance']} km',
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF555555))),
                            ],
                          ),
                        ),
                        if (isAccepted)
                          const Icon(Icons.check_circle_rounded, color: Color(0xFF4CAF50), size: 20),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
            ],

            // Bid form
            if (canBid && !_bidPlaced)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.local_offer_rounded, color: Color(0xFFFF6B35), size: 18),
                        SizedBox(width: 8),
                        Text('Place Your Bid', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: _BidField(ctrl: _fareCtrl, label: 'Fare (৳)', hint: '500', icon: Icons.monetization_on_outlined)),
                        const SizedBox(width: 10),
                        Expanded(child: _BidField(ctrl: _timeCtrl, label: 'ETA (min)', hint: '15', icon: Icons.timer_outlined)),
                        const SizedBox(width: 10),
                        Expanded(child: _BidField(ctrl: _distCtrl, label: 'Distance (km)', hint: '3.5', icon: Icons.route_outlined)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity, height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _submitting ? null : _placeBid,
                        icon: _submitting
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Icon(Icons.send_rounded, size: 18),
                        label: Text(_submitting ? 'Submitting...' : 'Submit Bid',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF6B35),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            if (_bidPlaced)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FFF4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF4CAF50).withValues(alpha: 0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: Color(0xFF4CAF50), size: 28),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Bid Submitted!', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF4CAF50))),
                          Text('Waiting for the patient to accept your bid.', style: TextStyle(fontSize: 12, color: Color(0xFF555555))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day}/${dt.month}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) { return iso; }
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final List<Widget> children;
  const _InfoCard({required this.title, required this.icon, required this.iconColor, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 18),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  const _InfoRow({required this.icon, required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF888888)),
          const SizedBox(width: 10),
          SizedBox(width: 80, child: Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF888888)))),
          Expanded(
            child: Text(value,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: valueColor ?? const Color(0xFF1A1A2E))),
          ),
        ],
      ),
    );
  }
}

class _BidField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final String hint;
  final IconData icon;
  const _BidField({required this.ctrl, required this.label, required this.hint, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 12, color: const Color(0xFF888888)),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF888888), fontWeight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFFCCCCCC), fontSize: 13),
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFEEEEEE))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFEEEEEE))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFFF6B35))),
            isDense: true,
          ),
          style: const TextStyle(fontSize: 13),
        ),
      ],
    );
  }
}
