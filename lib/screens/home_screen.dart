import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/auth_provider.dart';
import '../core/api_client.dart';
import 'request_detail_screen.dart';
import 'active_trip_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<dynamic> _requests = [];
  bool _loading = true;
  int _tab = 0; // 0=Requests, 1=My Bids

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final res = await ApiClient.dio.get('/ambulance-requests');
      if (mounted) setState(() { _requests = res.data as List; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<dynamic> get _filtered {
    if (_tab == 0) return _requests.where((r) => r['status'] == 'pending' || r['status'] == 'bidding').toList();
    return _requests.where((r) => ['accepted', 'on_the_way', 'arrived', 'trip_started', 'completed'].contains(r['status'])).toList();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      body: Column(
        children: [
          // Header
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFFF6B35), Color(0xFFFF3B30)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(28),
                bottomRight: Radius.circular(28),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44, height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.2),
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.airport_shuttle_rounded, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Hi, ${user?.name ?? 'Driver'}',
                                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                              const Text('Ambulance Driver', style: TextStyle(color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: _fetch,
                          icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                          tooltip: 'Refresh',
                        ),
                        IconButton(
                          onPressed: () async => context.read<AuthProvider>().logout(),
                          icon: const Icon(Icons.logout_rounded, color: Colors.white),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Tab bar
                    Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          _TabBtn(label: 'New Requests', selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
                          _TabBtn(label: 'Accepted', selected: _tab == 1, onTap: () => setState(() => _tab = 1)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Count
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_tab == 0 ? 'Pending Requests' : 'Accepted Trips',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
                Text('${_filtered.length} found', style: const TextStyle(fontSize: 13, color: Color(0xFF888888))),
              ],
            ),
          ),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF6B35)))
                : _filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_tab == 0 ? Icons.inbox_outlined : Icons.check_circle_outline,
                                size: 64, color: const Color(0xFFCCCCCC)),
                            const SizedBox(height: 12),
                            Text(_tab == 0 ? 'No new requests' : 'No accepted trips',
                                style: const TextStyle(color: Color(0xFFAAAAAA), fontSize: 15)),
                            const SizedBox(height: 4),
                            const Text('Pull to refresh', style: TextStyle(color: Color(0xFFCCCCCC), fontSize: 12)),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _fetch,
                        color: const Color(0xFFFF6B35),
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: _filtered.length,
                          itemBuilder: (_, i) => _RequestCard(
                            request: _filtered[i],
                            onTap: () {
                              final r = _filtered[i];
                              final s = r['status'] as String? ?? '';
                              if (['accepted', 'on_the_way', 'arrived', 'trip_started'].contains(s)) {
                                Navigator.push(context, MaterialPageRoute(builder: (_) => ActiveTripScreen(request: r))).then((_) => _fetch());
                              } else {
                                Navigator.push(context, MaterialPageRoute(builder: (_) => RequestDetailScreen(request: r))).then((_) => _fetch());
                              }
                            },
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _TabBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _TabBtn({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(label,
              style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600,
                color: selected ? const Color(0xFFFF6B35) : Colors.white70,
              )),
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final Map<String, dynamic> request;
  final VoidCallback onTap;
  const _RequestCard({required this.request, required this.onTap});

  static const _statusColor = {
    'pending': Color(0xFFFF9500),
    'bidding': Color(0xFF2B3EE6),
    'accepted': Color(0xFF4CAF50),
    'completed': Color(0xFF34C759),
  };

  @override
  Widget build(BuildContext context) {
    final status = request['status'] as String? ?? 'pending';
    final patient = request['patientId'];
    final address = request['pickupLocation']?['address'] ?? '';
    final tripType = request['tripType'] ?? 'instant';
    final scheduledTime = request['scheduledTime'];
    final statusColor = _statusColor[status] ?? const Color(0xFF888888);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(status.toUpperCase(),
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor)),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: tripType == 'instant' ? const Color(0xFFFFEEE8) : const Color(0xFFE8F0FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        tripType == 'instant' ? Icons.flash_on_rounded : Icons.calendar_today_rounded,
                        size: 11,
                        color: tripType == 'instant' ? const Color(0xFFFF6B35) : const Color(0xFF2B3EE6),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        tripType == 'instant' ? 'Instant' : 'Scheduled',
                        style: TextStyle(
                          fontSize: 10, fontWeight: FontWeight.w600,
                          color: tripType == 'instant' ? const Color(0xFFFF6B35) : const Color(0xFF2B3EE6),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(_timeAgo(request['createdAt'] ?? ''),
                    style: const TextStyle(fontSize: 11, color: Color(0xFF888888))),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.person_outline, size: 15, color: Color(0xFF888888)),
                const SizedBox(width: 6),
                Text(patient?['name'] ?? 'Patient',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E))),
                const SizedBox(width: 8),
                Text(patient?['phone'] ?? '', style: const TextStyle(fontSize: 12, color: Color(0xFF2B3EE6))),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_rounded, size: 15, color: Color(0xFF4CAF50)),
                const SizedBox(width: 6),
                Expanded(child: Text(address, style: const TextStyle(fontSize: 13, color: Color(0xFF555555)))),
              ],
            ),
            if (request['destination']?['address'] != null) ...[
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.flag_rounded, size: 15, color: Color(0xFFFF3B30)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(request['destination']['address'] as String,
                      style: const TextStyle(fontSize: 13, color: Color(0xFF555555)))),
                ],
              ),
            ],
            if (scheduledTime != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.access_time, size: 13, color: Color(0xFF888888)),
                  const SizedBox(width: 6),
                  Text(_formatTime(scheduledTime), style: const TextStyle(fontSize: 12, color: Color(0xFF888888))),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Text('Tap to view & bid', style: TextStyle(fontSize: 11, color: Color(0xFFAAAAAA))),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, size: 16, color: Color(0xFFAAAAAA)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _timeAgo(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${diff.inDays}d ago';
    } catch (_) { return ''; }
  }

  String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day}/${dt.month}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) { return iso; }
  }
}
