import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:owner/api/api_error.dart';
import '../../../core/config.dart';
import '../../../core/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/ui/tokens.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).login(
            identifier: _identifier.text,
            password: _password.text,
          );
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() => _error = _messageFor(e, l10n));
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = l10n.errGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _demo() async {
    setState(() => _busy = true);
    try {
      await ref.read(authControllerProvider.notifier).loginDemo();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _messageFor(ApiError error, AppL10n l10n) {
    if (error.isNetwork || error.isTimeout) return l10n.errNetwork;
    if (error.message == 'invalid_credentials' ||
        error.errors?.containsKey('email') == true) {
      return l10n.errInvalidCredentials;
    }
    return l10n.errGeneric;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          gradient: AppPalette.heroGradient,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(Icons.storefront_rounded,
                            color: Colors.white, size: 32),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.appName,
                      textAlign: TextAlign.center,
                      style: context.texts.headlineSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.loginSubtitle,
                      textAlign: TextAlign.center,
                      style: context.texts.bodySmall,
                    ),
                    const SizedBox(height: 24),
                    Text(l10n.identifierLabel, style: context.texts.bodySmall),
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: _identifier,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.username],
                      style: context.texts.bodyLarge,
                      decoration: InputDecoration(hintText: l10n.identifierHint),
                      validator: (value) => (value == null || value.trim().isEmpty)
                          ? l10n.errIdentifierRequired
                          : null,
                    ),
                    const SizedBox(height: 14),
                    Text(l10n.passwordLabel, style: context.texts.bodySmall),
                    const SizedBox(height: 4),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      style: context.texts.bodyLarge,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                            color: p.t2,
                          ),
                        ),
                      ),
                      validator: (value) => (value == null || value.isEmpty)
                          ? l10n.errPasswordRequired
                          : null,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        style: context.texts.bodySmall?.copyWith(color: p.bad),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      height: AppSizes.heightButton,
                      child: FilledButton(
                        onPressed: _busy ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: p.brand,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppSizes.radiusField),
                          ),
                        ),
                        child: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                l10n.loginAction,
                                style: context.texts.labelLarge
                                    ?.copyWith(color: Colors.white),
                              ),
                      ),
                    ),
                    if (AppConfig.allowDemoLogin) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _busy ? null : _demo,
                        child: Text(
                          l10n.loginDemo,
                          style: context.texts.labelMedium
                              ?.copyWith(color: p.brandDark),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text(
                      'iCodet POS',
                      textAlign: TextAlign.center,
                      style: context.texts.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
