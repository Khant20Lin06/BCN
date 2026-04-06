import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/feedback/app_feedback.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_screen_shell.dart';

class LoginWithEmailLinkPage extends ConsumerStatefulWidget {
  const LoginWithEmailLinkPage({
    super.key,
    this.initialEmail,
  });

  final String? initialEmail;

  @override
  ConsumerState<LoginWithEmailLinkPage> createState() =>
      _LoginWithEmailLinkPageState();
}

class _LoginWithEmailLinkPageState
    extends ConsumerState<LoginWithEmailLinkPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;

  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(
      text: widget.initialEmail?.trim() ?? '',
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  bool _looksLikeEmail(String value) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim());
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _submitting = true;
    });

    final result = await ref
        .read(authControllerProvider.notifier)
        .requestPasswordReset(_emailController.text.trim());

    if (!mounted) {
      return;
    }

    setState(() {
      _submitting = false;
    });

    result.fold(context.showAppFailure, context.showAppSuccess);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.bcnPalette;

    return AuthScreenShell(
      title: 'Login with Email Link',
      child: Form(
        key: _formKey,
        child: Column(
          children: <Widget>[
            AuthPillInput(
              controller: _emailController,
              hintText: 'Email Address',
              prefixIcon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              validator: (String? value) {
                final String normalized = value?.trim() ?? '';
                if (normalized.isEmpty) {
                  return 'Email is required';
                }
                if (!_looksLikeEmail(normalized)) {
                  return 'Enter a valid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  backgroundColor: palette.button,
                  foregroundColor: palette.onButton,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Send Login Link'),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => context.go('/login'),
              style: TextButton.styleFrom(
                foregroundColor: palette.authHeadingColor,
              ),
              child: const Text(
                'Back to Login',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
