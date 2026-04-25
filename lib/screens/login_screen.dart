import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onLogin;
  const LoginScreen({super.key, required this.onLogin});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  final List<TextEditingController> _otpCtrls = List.generate(4, (_) => TextEditingController());
  final List<FocusNode> _otpNodes = List.generate(4, (_) => FocusNode());
  bool _otpSent = false;
  bool _verifying = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    for (final c in _otpCtrls) c.dispose();
    for (final n in _otpNodes) n.dispose();
    super.dispose();
  }

  void _sendOtp() {
    if (_phoneCtrl.text.length < 10) return;
    setState(() { _otpSent = true; });
    WidgetsBinding.instance.addPostFrameCallback((_) => _otpNodes[0].requestFocus());
  }

  Future<void> _verify() async {
    if (_verifying) return;
    final otp = _otpCtrls.map((c) => c.text).join();
    if (otp.length < 4) return;
    _verifying = true;
    final auth = context.read<AuthProvider>();
    final result = await auth.phoneLogin(_phoneCtrl.text.trim(), otp);
    if (!mounted) return;
    if (!result.success) {
      _verifying = false;
      for (final c in _otpCtrls) c.clear();
      _otpNodes[0].requestFocus();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Login failed'), backgroundColor: Colors.red),
      );
    } else {
      widget.onLogin();
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<AuthProvider>().isLoading;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header
            Container(
              height: 260,
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFFF6B35), Color(0xFFFF3B30)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: SafeArea(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 72, height: 72,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(Icons.airport_shuttle_rounded, color: Colors.white, size: 40),
                    ),
                    const SizedBox(height: 14),
                    const Text('Ambulance Driver', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    const Text('Doctor List Platform', style: TextStyle(color: Colors.white70, fontSize: 13)),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Text(
                    _otpSent ? 'Enter OTP' : 'Login with Phone',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _otpSent ? 'Enter the 4-digit code: 5805' : 'Enter your registered phone number',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF888888)),
                  ),
                  const SizedBox(height: 24),

                  if (!_otpSent) ...[
                    // Phone field
                    Container(
                      height: 52,
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFDDDDDD)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: [
                          const Text('🇧🇩 +880', style: TextStyle(fontSize: 14, color: Color(0xFF333333))),
                          const SizedBox(width: 10),
                          Container(width: 1, height: 22, color: const Color(0xFFDDDDDD)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(11)],
                              decoration: const InputDecoration(
                                border: InputBorder.none, isDense: true,
                                hintText: '017XXXXXXXX', hintStyle: TextStyle(color: Color(0xFFCCCCCC)),
                              ),
                              style: const TextStyle(fontSize: 15, color: Color(0xFF1A1A2E)),
                              onChanged: (_) => setState(() {}),
                              onSubmitted: (_) => _sendOtp(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity, height: 50,
                      child: ElevatedButton(
                        onPressed: _phoneCtrl.text.length >= 10 ? _sendOtp : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF6B35),
                          disabledBackgroundColor: const Color(0xFFFFCCBB),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Get OTP', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ] else ...[
                    // OTP boxes
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(4, (i) {
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          width: 58, height: 58,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: _otpCtrls[i].text.isNotEmpty ? const Color(0xFFFF6B35) : const Color(0xFFCCCCCC),
                              width: _otpNodes[i].hasFocus ? 2 : 1,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: TextField(
                            controller: _otpCtrls[i],
                            focusNode: _otpNodes[i],
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            maxLength: 1,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            decoration: const InputDecoration(border: InputBorder.none, counterText: '', contentPadding: EdgeInsets.zero),
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E)),
                            onChanged: (val) {
                              setState(() {});
                              if (val.isNotEmpty && i < 3) _otpNodes[i + 1].requestFocus();
                              if (val.isEmpty && i > 0) _otpNodes[i - 1].requestFocus();
                              if (_otpCtrls.map((c) => c.text).join().length == 4 && !_verifying) _verify();
                            },
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity, height: 50,
                      child: ElevatedButton(
                        onPressed: loading ? null : _verify,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF6B35),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: loading
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Text('Verify & Login', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton(
                        onPressed: () => setState(() { _otpSent = false; for (final c in _otpCtrls) c.clear(); }),
                        child: const Text('← Change Number', style: TextStyle(color: Color(0xFFFF6B35))),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
