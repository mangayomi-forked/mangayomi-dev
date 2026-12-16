import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mangayomi_core/modules/more/settings/security/providers/app_lock_delay_provider.dart';
import 'package:mangayomi_core/modules/more/settings/security/providers/hide_notification_content_provider.dart';
import 'package:mangayomi_core/modules/more/settings/security/providers/security_state_provider.dart';
import 'package:mangayomi_core/modules/more/settings/security/providers/secure_screen_provider.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/secure_screen.dart';
import 'package:mangayomi_core/utils/app_lock.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';

class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _canCheckBiometrics = false;
  late final l10n = context.l10n;
  @override
  void initState() {
    super.initState();
    _checkBiometricAvailability();
  }

  Future<void> _checkBiometricAvailability() async {
    try {
      final canAuth = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      if (mounted) {
        setState(() {
          _canCheckBiometrics = canAuth || isDeviceSupported;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _canCheckBiometrics = false);
      }
    }
  }

  Future<bool> _authenticate() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: l10n.auth_to_change_security_setting,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }

  /// Lock delays offered, in the words of the settings screen.
  String _delayLabel(int minutes) => switch (minutes) {
    appLockOnLaunchOnly => l10n.lock_on_launch_only,
    0 => l10n.lock_immediately,
    _ => l10n.lock_after_minutes(minutes),
  };

  Future<void> _chooseDelay(int current) async {
    final chosen = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.lock_after),
        content: RadioGroup<int>(
          groupValue: current,
          onChanged: (value) => Navigator.pop(context, value),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final minutes in appLockDelays)
                RadioListTile<int>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: minutes,
                  title: Text(_delayLabel(minutes)),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null || chosen == current) return;
    // Loosening the lock asks, as turning it off does.
    if (!await _authenticate() || !mounted) return;
    ref.read(appLockDelayStateProvider.notifier).set(chosen);
  }

  /// The secure-screen choices, in their own words.
  String _secureScreenLabel(SecureScreenMode mode) => switch (mode) {
    SecureScreenMode.never => 'Never',
    SecureScreenMode.incognito => 'In incognito mode',
    SecureScreenMode.always => 'Always',
  };

  Future<void> _chooseSecureScreen(SecureScreenMode current) async {
    final chosen = await showDialog<SecureScreenMode>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Secure screen'),
        content: RadioGroup<SecureScreenMode>(
          groupValue: current,
          onChanged: (value) => Navigator.pop(context, value),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final mode in SecureScreenMode.values)
                RadioListTile<SecureScreenMode>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: mode,
                  title: Text(_secureScreenLabel(mode)),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null || chosen == current) return;
    ref.read(secureScreenStateProvider.notifier).set(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final appLockEnabled = ref.watch(appLockEnabledStateProvider);
    final appLockDelay = ref.watch(appLockDelayStateProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.security)),
      body: SingleChildScrollView(
        padding: pageInsets(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              value: appLockEnabled,
              title: Text(l10n.app_lock),
              subtitle: Text(
                _canCheckBiometrics
                    ? l10n.require_biometric_or_device_credential
                    : l10n.biometric_or_device_credential_not_available,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).hintColor,
                ),
              ),
              onChanged: _canCheckBiometrics
                  ? (value) async {
                      if (value) {
                        final authenticated = await _authenticate();
                        if (authenticated) {
                          ref
                              .read(appLockEnabledStateProvider.notifier)
                              .set(true);
                        }
                      } else {
                        final authenticated = await _authenticate();
                        if (authenticated) {
                          ref
                              .read(appLockEnabledStateProvider.notifier)
                              .set(false);
                          ref.read(appUnlockedStateProvider.notifier).unlock();
                        }
                      }
                    }
                  : null,
            ),

            if (appLockEnabled)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.lock_after),
                subtitle: Text(
                  _delayLabel(appLockDelay),
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).hintColor,
                  ),
                ),
                onTap: () => _chooseDelay(appLockDelay),
              ),

            if (Platform.isAndroid)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: ref.watch(hideNotificationContentStateProvider),
                title: const Text('Hide notification content'),
                subtitle: Text(
                  'Keeps series and chapter names out of the background '
                  'download and update notification.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).hintColor,
                  ),
                ),
                onChanged: (value) => ref
                    .read(hideNotificationContentStateProvider.notifier)
                    .set(value),
              ),

            if (Platform.isAndroid)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Secure screen'),
                subtitle: Text(
                  '${_secureScreenLabel(ref.watch(secureScreenStateProvider))}'
                  ' - keeps the app out of screenshots and the app switcher.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).hintColor,
                  ),
                ),
                onTap: () => _chooseSecureScreen(
                  ref.read(secureScreenStateProvider),
                ),
              ),

            const Divider(),

            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                l10n.app_lock_description,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).hintColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
