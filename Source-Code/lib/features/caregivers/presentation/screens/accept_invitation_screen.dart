import 'package:caresync/features/auth/presentation/providers/auth_providers.dart';
import 'package:caresync/features/caregivers/domain/entities/caregiver_permissions.dart';
import 'package:caresync/features/caregivers/presentation/providers/caregiver_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class AcceptInvitationScreen extends ConsumerStatefulWidget {
  const AcceptInvitationScreen({this.initialToken, super.key});

  final String? initialToken;

  @override
  ConsumerState<AcceptInvitationScreen> createState() =>
      _AcceptInvitationScreenState();
}

class _AcceptInvitationScreenState
    extends ConsumerState<AcceptInvitationScreen> {
  late final TextEditingController _tokenController;
  bool _isSubmitting = false;
  String? _statusMessage;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _tokenController = TextEditingController(text: widget.initialToken ?? '');
  }

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _accept() async {
    final token = CaregiverPermissions.extractInvitationToken(
      _tokenController.text,
    );
    if (token == null) {
      setState(() {
        _isError = true;
        _statusMessage = 'Paste a valid invitation link or token.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _statusMessage = null;
    });

    final result = await ref
        .read(caregiverRepositoryProvider)
        .acceptInvitation(rawToken: token);

    if (!mounted) return;

    await result.fold(
      onSuccess: (member) async {
        await ref.read(authActionControllerProvider.notifier).refreshSession();
        if (!mounted) return;
        setState(() {
          _isSubmitting = false;
          _isError = false;
          _statusMessage =
              'Invitation accepted! Joined as ${member.role.displayName}.';
        });
      },
      onFailure: (failure) async {
        setState(() {
          _isSubmitting = false;
          _isError = true;
          _statusMessage = failure.message;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Accept Invitation')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.group_add_outlined,
                    size: 52,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Join a CareSync Household',
                    style: textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Paste your secure invitation link or token below.',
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
                        child: Text(_statusMessage!),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _tokenController,
                    enabled: !_isSubmitting,
                    decoration: const InputDecoration(
                      labelText: 'Invitation Link or Token',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _isSubmitting ? null : _accept,
                    child: _isSubmitting
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Accept Invitation'),
                  ),
                  if (!_isError && _statusMessage != null) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => context.pop(),
                      child: const Text('Done'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
