import 'package:caresync/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class EmailVerificationScreen extends ConsumerStatefulWidget {
  const EmailVerificationScreen({required this.email, super.key});

  final String email;

  @override
  ConsumerState<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState
    extends ConsumerState<EmailVerificationScreen> {
  String? _statusMessage;
  bool _isError = false;

  Future<void> _resend() async {
    final result = await ref
        .read(authActionControllerProvider.notifier)
        .resendVerificationEmail(email: widget.email);

    if (!mounted) return;
    result.fold(
      onSuccess: (_) => setState(() {
        _isError = false;
        _statusMessage = 'Verification email sent to ${widget.email}.';
      }),
      onFailure: (failure) => setState(() {
        _isError = true;
        _statusMessage = failure.message;
      }),
    );
  }

  Future<void> _checkVerified() async {
    final result = await ref
        .read(authActionControllerProvider.notifier)
        .refreshSession();

    if (!mounted) return;
    result.fold(
      onSuccess: (_) => setState(() {
        _isError = false;
        _statusMessage = 'Session refreshed.';
      }),
      onFailure: (failure) => setState(() {
        _isError = true;
        _statusMessage = failure.message;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authActionControllerProvider).isLoading;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Verify Email')),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.mark_email_unread_outlined,
                    size: 56,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Verify your email address',
                    style: textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'We sent a verification link to ${widget.email}. '
                    'Open the link, then tap continue.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  if (_statusMessage != null) ...[
                    Card(
                      color: _isError
                          ? colorScheme.errorContainer
                          : colorScheme.secondaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          _statusMessage!,
                          style: textTheme.bodyMedium?.copyWith(
                            color: _isError
                                ? colorScheme.onErrorContainer
                                : colorScheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  FilledButton(
                    onPressed: isLoading ? null : _checkVerified,
                    child: const Text("I've Verified My Email"),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: isLoading ? null : _resend,
                    child: const Text('Resend Verification Email'),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: isLoading
                        ? null
                        : () => ref
                              .read(authActionControllerProvider.notifier)
                              .signOut(),
                    child: const Text('Sign out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
