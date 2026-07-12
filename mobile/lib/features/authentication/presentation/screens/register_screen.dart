import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/constants/route_paths.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../shared/widgets/app_logo.dart';
import '../session_notifier.dart';

// ─── Design tokens ───────────────────────────────────────────────────────────
const _primaryColor  = Color(0xFF1B5E20);   // deep forest green
const _accentColor   = Color(0xFF43A047);   // mid-green
const _surfaceColor  = Color(0xFFF9FBF9);
const _cardColor     = Colors.white;
const _errorColor    = Color(0xFFB71C1C);
const _hintColor     = Color(0xFF9E9E9E);

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen>
    with SingleTickerProviderStateMixin {
  // ── Controllers ──────────────────────────────────────────────────────────
  final _formKey      = GlobalKey<FormState>();
  final _businessName = TextEditingController();
  final _businessType = TextEditingController();
  final _firstName    = TextEditingController();
  final _lastName     = TextEditingController();
  final _email        = TextEditingController();
  final _phone        = TextEditingController();
  final _password     = TextEditingController();
  final _confirm      = TextEditingController();

  // ── State ─────────────────────────────────────────────────────────────────
  var _busy          = false;
  var _obscurePass   = true;
  var _obscureConf   = true;
  String? _errorMessage;

  // ── Animation ─────────────────────────────────────────────────────────────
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
    _businessName.dispose();
    _businessType.dispose();
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  // ── Submit ────────────────────────────────────────────────────────────────
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _busy = true; _errorMessage = null; });

    try {
      await ref.read(sessionNotifierProvider.notifier).registerOwner(
        email:        _email.text.trim(),
        password:     _password.text,
        firstName:    _firstName.text.trim(),
        lastName:     _lastName.text.trim(),
        businessName: _businessName.text.trim(),
        businessType: _businessType.text.trim().isEmpty ? null : _businessType.text.trim(),
        phone:        _phone.text.trim().isEmpty        ? null : _phone.text.trim(),
      );
      if (!mounted) return;
      context.go(RoutePaths.home);
    } on ApiException catch (e) {
      String display;
      if (e.type == ApiErrorType.timeout || e.type == ApiErrorType.connection) {
        display = 'Cannot reach server. Make sure:\n'
            '• Wi-Fi is connected\n'
            '• Backend is running (npm run dev)\n'
            '• IP in api_config.dart matches your laptop IP';
      } else {
        display = e.message;
      }
      setState(() => _errorMessage = display);
    } catch (e) {
      debugPrint('[Register] Unexpected error: $e');
      setState(() => _errorMessage = 'Unexpected error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width > 720;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _surfaceColor,
        body: Stack(
          children: [
            // ── Gradient header banner ──────────────────────────────────────
            Positioned(
              top: 0, left: 0, right: 0,
              child: Container(
                height: 220,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_primaryColor, _accentColor],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
                ),
              ),
            ),

            // ── Scrollable content ──────────────────────────────────────────
            SafeArea(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      // ── App bar area ────────────────────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                          child: Row(
                            children: [
                              InkWell(
                                onTap: () => context.pop(),
                                borderRadius: BorderRadius.circular(50),
                                child: Container(
                                  width: 38, height: 38,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 17),
                                ),
                              ),
                              const SizedBox(width: 12),
                              // App logo
                              const AppLogo(size: 36, withShadow: false),
                              const SizedBox(width: 10),
                              Text(
                                'Create workspace',
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // ── Hero title ──────────────────────────────────────
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Owner Registration',
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Creates your business plus an owner account (JWT-backed).',
                                style: GoogleFonts.inter(
                                  color: Colors.white.withOpacity(0.85),
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ),

                      // ── Form card ───────────────────────────────────────
                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: isWide ? 680 : double.infinity),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: _cardColor,
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.07),
                                      blurRadius: 24,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Form(
                                    key: _formKey,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        // ── Error banner ────────────────
                                        if (_errorMessage != null) ...[
                                          _ErrorBanner(
                                            message: _errorMessage!,
                                            onDismiss: () => setState(() => _errorMessage = null),
                                          ),
                                          const SizedBox(height: 20),
                                        ],

                                        // ── Section: Business ───────────
                                        _SectionHeader(icon: Icons.storefront_outlined, label: 'Business'),
                                        const SizedBox(height: 14),
                                        _ResponsiveRow(
                                          isWide: isWide,
                                          children: [
                                            _AppField(
                                              controller: _businessName,
                                              label: 'Business name',
                                              icon: Icons.business_outlined,
                                              action: TextInputAction.next,
                                              validator: (v) {
                                                final s = (v ?? '').trim();
                                                return s.length < 2 ? 'Enter your business name (min. 2 chars)' : null;
                                              },
                                            ),
                                            _AppField(
                                              controller: _businessType,
                                              label: 'Business type (optional)',
                                              icon: Icons.category_outlined,
                                              action: TextInputAction.next,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 22),

                                        // ── Section: Owner ──────────────
                                        _SectionHeader(icon: Icons.person_outline_rounded, label: 'Owner'),
                                        const SizedBox(height: 14),
                                        _ResponsiveRow(
                                          isWide: isWide,
                                          children: [
                                            _AppField(
                                              controller: _firstName,
                                              label: 'First name',
                                              icon: Icons.badge_outlined,
                                              action: TextInputAction.next,
                                              validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                                            ),
                                            _AppField(
                                              controller: _lastName,
                                              label: 'Last name',
                                              icon: Icons.badge_outlined,
                                              action: TextInputAction.next,
                                              validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 14),
                                        _AppField(
                                          controller: _email,
                                          label: 'Email address',
                                          icon: Icons.email_outlined,
                                          keyboard: TextInputType.emailAddress,
                                          action: TextInputAction.next,
                                          validator: (v) {
                                            final s = (v ?? '').trim();
                                            if (!s.contains('@')) return 'Enter a valid email address';
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: 14),
                                        _AppField(
                                          controller: _phone,
                                          label: 'Phone (optional)',
                                          icon: Icons.phone_outlined,
                                          keyboard: TextInputType.phone,
                                          action: TextInputAction.next,
                                        ),
                                        const SizedBox(height: 22),

                                        // ── Section: Security ───────────
                                        _SectionHeader(icon: Icons.lock_outline_rounded, label: 'Security'),
                                        const SizedBox(height: 14),
                                        _AppField(
                                          controller: _password,
                                          label: 'Password',
                                          icon: Icons.lock_outlined,
                                          action: TextInputAction.next,
                                          obscure: _obscurePass,
                                          onToggleObscure: () => setState(() => _obscurePass = !_obscurePass),
                                          validator: (v) {
                                            final s = (v ?? '').trim();
                                            if (s.length < 8) return 'Password must be at least 8 characters';
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: 14),
                                        _AppField(
                                          controller: _confirm,
                                          label: 'Confirm password',
                                          icon: Icons.lock_reset_outlined,
                                          action: TextInputAction.done,
                                          obscure: _obscureConf,
                                          onToggleObscure: () => setState(() => _obscureConf = !_obscureConf),
                                          onSubmitted: (_) => _submit(),
                                          validator: (v) {
                                            if ((v ?? '') != _password.text) return 'Passwords do not match';
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: 28),

                                        // ── Submit button ───────────────
                                        _SubmitButton(busy: _busy, onPressed: _submit),
                                        const SizedBox(height: 16),

                                        // ── Login link ──────────────────
                                        Center(
                                          child: TextButton(
                                            onPressed: () => context.go(RoutePaths.login),
                                            child: Text.rich(
                                              TextSpan(children: [
                                                TextSpan(
                                                  text: 'Already have an account? ',
                                                  style: GoogleFonts.inter(color: _hintColor, fontSize: 13.5),
                                                ),
                                                TextSpan(
                                                  text: 'Sign in',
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
                        ),
                      ),
                    ],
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
//  SUB-WIDGETS
// ─────────────────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32, height: 32,
          decoration: BoxDecoration(
            color: _primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: _primaryColor),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _primaryColor,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Divider(color: _primaryColor.withOpacity(0.12), height: 1)),
      ],
    );
  }
}

class _ResponsiveRow extends StatelessWidget {
  const _ResponsiveRow({required this.children, required this.isWide});
  final List<Widget> children;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: children[0]),
          const SizedBox(width: 14),
          Expanded(child: children[1]),
        ],
      );
    }
    return Column(children: [
      children[0],
      const SizedBox(height: 14),
      children[1],
    ]);
  }
}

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
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      textInputAction: action,
      onFieldSubmitted: onSubmitted,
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

class _SubmitButton extends StatelessWidget {
  const _SubmitButton({required this.busy, required this.onPressed});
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
            : [
                BoxShadow(
                  color: _accentColor.withOpacity(0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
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
                    'Create workspace',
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
