import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mangayomi_core/modules/more/settings/security/providers/security_state_provider.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/utils/error_toast.dart';

class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key});

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isAuthenticating = false;
  late final l10n = context.l10n;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
  }

  Future<void> _authenticate() async {
    if (_isAuthenticating) return;
    setState(() => _isAuthenticating = true);
    // Taken now: this screen can be gone by the time the user is done, as
    // the system's prompt takes the app off screen. Their success still
    // unlocks the app, rather than being dropped and asked for again.
    final unlocked = ref.read(appUnlockedStateProvider.notifier);

    try {
      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: l10n.auth_unlock_msg,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      if (didAuthenticate) unlocked.unlock();
    } catch (error, stack) {
      // No way to authenticate, or a prompt already up: the button stays for
      // another try, and the reason is kept.
      recordError(error, stack: stack, source: 'app_lock');
    } finally {
      if (mounted) {
        setState(() => _isAuthenticating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline,
                size: 80,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                l10n.app_locked,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.auth_unlock_msg,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: Theme.of(context).hintColor),
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: _isAuthenticating ? null : _authenticate,
                icon: const Icon(Icons.fingerprint),
                label: Text(
                  _isAuthenticating ? l10n.authenticating : l10n.unlock,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
