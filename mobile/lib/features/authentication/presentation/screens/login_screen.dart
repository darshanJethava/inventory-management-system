import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/constants/route_paths.dart';
import '../../../../core/network/api_exception.dart';
import '../session_notifier.dart';

// ─── Design tokens (shared with register_screen) ─────────────────────────────
const _primaryColor = Color(0xFF1B5E20);
const _accentColor  = Color(0xFF43A047);
const _surfaceColor = Color(0xFFF9FBF9);
const _errorColor   = Color(0xFFB71C1C);
const _hintColor    = Color(0xFF9E9E9E);

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey  = GlobalKey<FormState>();
  final _email    = TextEditingController();
  final _password = TextEditingController();

  var _busy         = false;
  var _obscurePass  = true;
  String? _errorMessage;

  late final AnimationController _animCtrl;
  late final Animation<double>   _fadeAnim;
  late final Animation<Offset>   _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _busy = true; _errorMessage = null; });

    try {
      await ref.read(sessionNotifierProvider.notifier).login(
        email:    _email.text.trim(),
        password: _password.text,
      );
      if (!mounted) return;
      context.go(RoutePaths.home);
    } on ApiException catch (e) {
      // Show the exact backend message (e.g. "Invalid email or password").
      // For timeout/connection errors, show a more actionable hint.
      String display;
      if (e.type == ApiErrorType.timeout || e.type == ApiErrorType.connection) {
        display = 'Cannot reach server. Make sure:\n'
            '• Wi-Fi is connected\n'
            '• Backend is running (npm run dev)\n'
            '• IP in api_config.dart matches your laptop IP';
      } else {
        display = e.message; // Use exact server message: "Invalid email or password"
      }
      setState(() => _errorMessage = display);
    } catch (e) {
      // Log unexpected errors so they are visible in flutter run output
      debugPrint('[Login] Unexpected error: $e');
      setState(() => _errorMessage = 'Unexpected error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width > 600;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _surfaceColor,
        body: Stack(
          children: [
            // ── Background gradient header ───────────────────────────────
            Positioned(
              top: 0, left: 0, right: 0,
              child: Container(
                height: 280,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_primaryColor, _accentColor],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
                ),
              ),
            ),

            // ── Decorative circles ───────────────────────────────────────
            Positioned(
              top: -40, right: -40,
              child: Container(
                width: 180, height: 180,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              top: 60, right: 20,
              child: Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
              ),
            ),

            // ── Scrollable body ──────────────────────────────────────────
            SafeArea(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      children: [
                        // ── Logo / branding section ──────────────────────
                        Padding(
                          padding: const EdgeInsets.fromLTRB(28, 28, 28, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // App icon
                              Container(
                                width: 52, height: 52,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(Icons.inventory_2_outlined, color: Colors.white, size: 28),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                'Welcome back',
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Sign in to your inventory workspace',
                                style: GoogleFonts.inter(
                                  color: Colors.white.withOpacity(0.85),
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 32),
                            ],
                          ),
                        ),

                        // ── Form card ────────────────────────────────────
                        Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: isWide ? 480 : double.infinity),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.08),
                                      blurRadius: 24,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                padding: const EdgeInsets.all(24),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      // ── Error banner ─────────────────
                                      if (_errorMessage != null) ...[
                                        _ErrorBanner(
                                          message: _errorMessage!,
                                          onDismiss: () => setState(() => _errorMessage = null),
                                        ),
                                        const SizedBox(height: 20),
                                      ],

                                      // ── Email ────────────────────────
                                      _AppField(
                                        controller: _email,
                                        label: 'Email address',
                                        icon: Icons.email_outlined,
                                        keyboard: TextInputType.emailAddress,
                                        action: TextInputAction.next,
                                        autofill: const [AutofillHints.email],
                                        validator: (v) {
                                          final s = (v ?? '').trim();
                                          if (!s.contains('@')) return 'Enter a valid email address';
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 14),

                                      // ── Password ─────────────────────
                                      _AppField(
                                        controller: _password,
                                        label: 'Password',
                                        icon: Icons.lock_outlined,
                                        action: TextInputAction.done,
                                        obscure: _obscurePass,
                                        onToggleObscure: () => setState(() => _obscurePass = !_obscurePass),
                                        onSubmitted: (_) => _submit(),
                                        autofill: const [AutofillHints.password],
                                        validator: (v) {
                                          if (((v ?? '').trim().length) < 8) {
                                            return 'Password must be at least 8 characters';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 26),

                                      // ── Sign In button ───────────────
                                      _GradientButton(
                                        label: 'Sign in',
                                        busy: _busy,
                                        onPressed: _submit,
                                      ),
                                      const SizedBox(height: 16),

                                      // ── Register link ─────────────────
                                      Center(
                                        child: TextButton(
                                          onPressed: () => context.push(RoutePaths.register),
                                          child: Text.rich(
                                            TextSpan(children: [
                                              TextSpan(
                                                text: "Don't have a workspace? ",
                                                style: GoogleFonts.inter(color: _hintColor, fontSize: 13.5),
                                              ),
                                              TextSpan(
                                                text: 'Create one',
                                                style: GoogleFonts.inter(
                                                  color: _primaryColor,
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ]),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  SHARED SUB-WIDGETS
// ─────────────────────────────────────────────────────────────────────────────

class _AppField extends StatelessWidget {
  const _AppField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboard = TextInputType.text,
    this.action = TextInputAction.next,
    this.obscure = false,
    this.onToggleObscure,
    this.onSubmitted,
    this.autofill,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType keyboard;
  final TextInputAction action;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final void Function(String)? onSubmitted;
  final List<String>? autofill;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      textInputAction: action,
      onFieldSubmitted: onSubmitted,
      autofillHints: autofill,
      validator: validator,
      style: GoogleFonts.inter(fontSize: 14.5, fontWeight: FontWeight.w500, color: const Color(0xFF1A1A1A)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.inter(fontSize: 13.5, color: _hintColor),
        prefixIcon: Icon(icon, size: 20, color: _primaryColor.withOpacity(0.7)),
        suffixIcon: onToggleObscure != null
            ? IconButton(
                icon: Icon(
                  obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 20,
                  color: _hintColor,
                ),
                onPressed: onToggleObscure,
                splashRadius: 20,
              )
            : null,
        filled: true,
        fillColor: _surfaceColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _accentColor, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _errorColor, width: 1.4),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _errorColor, width: 1.8),
        ),
        errorStyle: GoogleFonts.inter(fontSize: 11.5, color: _errorColor),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismiss});
  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3F3),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _errorColor.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, size: 20, color: _errorColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.inter(fontSize: 13, color: _errorColor, height: 1.4),
            ),
          ),
          GestureDetector(
            onTap: onDismiss,
            child: const Icon(Icons.close_rounded, size: 18, color: _errorColor),
          ),
        ],
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({required this.label, required this.busy, required this.onPressed});
  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 52,
      decoration: BoxDecoration(
        gradient: busy
            ? const LinearGradient(colors: [Color(0xFF9E9E9E), Color(0xFF757575)])
            : const LinearGradient(colors: [_primaryColor, _accentColor]),
        borderRadius: BorderRadius.circular(14),
        boxShadow: busy
            ? []
            : [BoxShadow(color: _accentColor.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: busy ? null : onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Center(
            child: busy
                ? const SizedBox(
                    width: 22, height: 22,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.2),
                  )
                : Text(
                    label,
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
