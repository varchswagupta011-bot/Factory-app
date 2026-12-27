import 'package:flutter/material.dart';

import '../core/app_strings.dart';
import '../core/theme.dart';
import '../data/app_store.dart';
import 'common_widgets.dart';
import 'language_picker.dart';

/// Shared Google OAuth login screen for the OWNER app.
/// Strictly restricted to [AppStore.adminEmail] (`swatantra.gupta001@gmail.com`).
class OwnerGoogleLoginScreen extends StatefulWidget {
  const OwnerGoogleLoginScreen({
    super.key,
    required this.onSignIn,
    this.onLiveGoogleSignIn,
  });

  final String? Function(String email) onSignIn;
  final Future<String?> Function()? onLiveGoogleSignIn;

  @override
  State<OwnerGoogleLoginScreen> createState() => _OwnerGoogleLoginScreenState();
}

class _OwnerGoogleLoginScreenState extends State<OwnerGoogleLoginScreen> {
  final TextEditingController _emailCtrl =
      TextEditingController(text: AppStore.adminEmail);
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _attempt() async {
    if (_busy) return;
    if (widget.onLiveGoogleSignIn != null) {
      setState(() {
        _busy = true;
        _error = null;
      });
      final err = await widget.onLiveGoogleSignIn!();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    final err = widget.onSignIn(_emailCtrl.text);
    setState(() => _error = err);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.ownerSignIn),
        actions: const [LanguageCornerButton()],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const InlineLanguageSelector(),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.primaryDark),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.admin_panel_settings_rounded,
                      color: Colors.white, size: 34),
                  const SizedBox(height: 12),
                  Text(
                    s.ownerPortalTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.ownerLoginSub,
                    style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SurfaceCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Google OAuth Sign-In',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Admin account: ${AppStore.adminEmail}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (widget.onLiveGoogleSignIn == null) ...[
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Google Email',
                        prefixIcon: Icon(Icons.alternate_email_rounded, size: 18),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.dangerBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppTheme.danger.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.danger,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.ink,
                      side: const BorderSide(color: AppTheme.borderStrong),
                    ),
                    onPressed: _busy ? null : _attempt,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.g_mobiledata_rounded,
                            size: 28,
                            color: Color(0xFFEA4335),
                          ),
                    label: Text(_busy ? s.signingIn : s.signInWithGoogle),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Stay signed in automatically after your first login.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11.5, color: AppTheme.inkMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One-time Name + Password login screen for the LABOR app.
class LaborPasswordLoginScreen extends StatefulWidget {
  const LaborPasswordLoginScreen({
    super.key,
    required this.onSignIn,
    this.onLiveSignIn,
  });

  final String? Function(String name, String password) onSignIn;
  final Future<String?> Function(String name, String password)? onLiveSignIn;

  @override
  State<LaborPasswordLoginScreen> createState() =>
      _LaborPasswordLoginScreenState();
}

class _LaborPasswordLoginScreenState extends State<LaborPasswordLoginScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _attempt() async {
    if (_busy) return;
    if (widget.onLiveSignIn != null) {
      setState(() {
        _busy = true;
        _error = null;
      });
      final err = await widget.onLiveSignIn!(_nameCtrl.text, _passCtrl.text);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    final err = widget.onSignIn(_nameCtrl.text, _passCtrl.text);
    setState(() => _error = err);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.workerSignIn),
        actions: const [LanguageCornerButton()],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const InlineLanguageSelector(),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.laborDark,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.engineering_rounded, color: Colors.white, size: 34),
                  const SizedBox(height: 12),
                  Text(
                    s.workerPortalTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.workerLoginSub,
                    style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SurfaceCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(
                      labelText: s.workerName,
                      hintText: 'e.g., Ramesh Kumar',
                      prefixIcon: const Icon(Icons.person_outline_rounded, size: 19),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passCtrl,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      labelText: s.password,
                      prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19),
                      suffixIcon: IconButton(
                        tooltip: _obscure ? 'Show password' : 'Hide password',
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 19,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.dangerBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.danger,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: AppTheme.accent),
                    onPressed: _busy ? null : _attempt,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.login_rounded, size: 18),
                    label: Text(_busy ? s.signingIn : s.signIn),
                  ),
                  if (widget.onLiveSignIn == null) ...[
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 8),
                    const Text(
                      'Demo worker logins:',
                      style: TextStyle(fontSize: 11.5, color: AppTheme.inkSecondary),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ActionChip(
                          label: const Text('Ramesh Kumar / ramesh123'),
                          onPressed: () {
                            _nameCtrl.text = 'Ramesh Kumar';
                            _passCtrl.text = 'ramesh123';
                            _attempt();
                          },
                        ),
                        ActionChip(
                          label: const Text('Suresh Yadav / suresh123'),
                          onPressed: () {
                            _nameCtrl.text = 'Suresh Yadav';
                            _passCtrl.text = 'suresh123';
                            _attempt();
                          },
                        ),
                      ],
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

/// One-time Google OAuth login screen for the CUSTOMER app.
/// Returning Google accounts go straight in; new accounts enter Name & Phone once.
class CustomerGoogleLoginScreen extends StatefulWidget {
  const CustomerGoogleLoginScreen({
    super.key,
    required this.onSignedIn,
    this.onLiveGoogleSignIn,
  });

  final ValueChanged<String> onSignedIn;
  final Future<String?> Function()? onLiveGoogleSignIn;

  @override
  State<CustomerGoogleLoginScreen> createState() =>
      _CustomerGoogleLoginScreenState();
}

class _CustomerGoogleLoginScreenState extends State<CustomerGoogleLoginScreen> {
  final TextEditingController _emailCtrl =
      TextEditingController(text: 'newbuyer@gmail.com');
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _attempt() async {
    if (_busy) return;
    if (widget.onLiveGoogleSignIn != null) {
      setState(() {
        _busy = true;
        _error = null;
      });
      final err = await widget.onLiveGoogleSignIn!();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) return;
    widget.onSignedIn(email);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.customerSignIn),
        actions: const [LanguageCornerButton()],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const InlineLanguageSelector(),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.primaryDark),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.shield_outlined, color: Colors.white, size: 34),
                  const SizedBox(height: 12),
                  Text(
                    s.customerPortalTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.customerLoginSub,
                    style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SurfaceCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Continue with Google OAuth',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  if (widget.onLiveGoogleSignIn == null) ...[
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Google Account Email',
                        prefixIcon: Icon(Icons.alternate_email_rounded, size: 18),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.dangerBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppTheme.danger.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.danger,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.ink,
                      side: const BorderSide(color: AppTheme.borderStrong),
                    ),
                    onPressed: _busy ? null : _attempt,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.g_mobiledata_rounded,
                            size: 28,
                            color: Color(0xFFEA4335),
                          ),
                    label: Text(_busy ? s.signingIn : s.signInWithGoogle),
                  ),
                  if (widget.onLiveGoogleSignIn == null) ...[
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 8),
                    const Text(
                      'Existing customer accounts (skip onboarding):',
                      style: TextStyle(fontSize: 11.5, color: AppTheme.inkSecondary),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ActionChip(
                          label: const Text('amit.traders@gmail.com'),
                          onPressed: () =>
                              widget.onSignedIn('amit.traders@gmail.com'),
                        ),
                        ActionChip(
                          label: const Text('sharma.auto@gmail.com'),
                          onPressed: () =>
                              widget.onSignedIn('sharma.auto@gmail.com'),
                        ),
                      ],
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

class CustomerProfileSetupScreen extends StatefulWidget {
  const CustomerProfileSetupScreen({
    super.key,
    required this.email,
    required this.onSave,
  });

  final String email;
  final void Function(String name, String phone) onSave;

  @override
  State<CustomerProfileSetupScreen> createState() =>
      _CustomerProfileSetupScreenState();
}

class _CustomerProfileSetupScreenState
    extends State<CustomerProfileSetupScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.completeProfile),
        actions: const [LanguageCornerButton()],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            SurfaceCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.oneTimeSetup,
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Signed in as ${widget.email}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.customerBrand,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(
                      labelText: s.fullNameShop,
                      prefixIcon: const Icon(Icons.storefront_outlined, size: 19),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: s.mobileNumber,
                      hintText: '+91 98XXXXXXXX',
                      prefixIcon: const Icon(Icons.phone_outlined, size: 19),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.customerBrand,
                    ),
                    onPressed: () {
                      final name = _nameCtrl.text.trim();
                      final phone = _phoneCtrl.text.trim();
                      if (name.isEmpty || phone.length < 7) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Enter your name and valid mobile number.'),
                          ),
                        );
                        return;
                      }
                      widget.onSave(name, phone);
                    },
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text(s.saveOpenCatalog),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
