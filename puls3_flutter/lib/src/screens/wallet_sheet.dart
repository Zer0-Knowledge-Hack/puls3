import 'dart:async';

import 'package:flutter/material.dart';
import 'package:puls3_client/puls3_client.dart' as api;
import 'package:url_launcher/url_launcher.dart';

import '../cli/cli_session_dialog.dart';
import '../cli/cli_session_issuer.dart';
import '../domain/project_links.dart';
import '../state/app_scope.dart';
import '../state/wallet_controller.dart';
import '../theme/breakpoints.dart';
import '../theme/puls3_theme.dart';
import '../ui/organisms/wallet_panel.dart';

/// Opens the wallet sheet (S09). It connects, shows the connected account
/// with Disconnect, and keeps every failure as a recoverable state.
Future<void> showWalletSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    // Above the whole app, so the phone's bottom navigation bar does not
    // cover the end of the sheet.
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (_) => const WalletSheet(),
  );
}

/// Container for [WalletPanel]: listens to the app's wallet controller and
/// loads the CLI sessions of the connected wallet (#344).
class WalletSheet extends StatefulWidget {
  const WalletSheet({super.key});

  @override
  State<WalletSheet> createState() => _WalletSheetState();
}

class _WalletSheetState extends State<WalletSheet> {
  WalletController? _wallet;
  String? _cliWallet;
  List<api.CliSession>? _cliSessions;
  String? _cliSessionsError;

  /// What "Revoke all" did, until the next action on the sessions.
  String? _cliSessionsNotice;
  bool _loadingCliSessions = false;
  bool _reloadRequested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wallet = AppScope.of(context).wallet;
    if (identical(wallet, _wallet)) return;
    _wallet?.removeListener(_onWallet);
    _wallet = wallet..addListener(_onWallet);
    // Clears a sign-in failure that another flow has already solved.
    if (wallet.signInFailed) unawaited(wallet.hasSession());
    _syncCliWallet();
  }

  @override
  void dispose() {
    _wallet?.removeListener(_onWallet);
    super.dispose();
  }

  void _onWallet() {
    if (!mounted) return;
    _syncCliWallet();
    setState(() {});
  }

  /// Starts over when the connected address changes, and clears the list on
  /// disconnect.
  void _syncCliWallet() {
    final address = _wallet?.address;
    if (address == _cliWallet) return;
    _cliWallet = address;
    _cliSessions = null;
    _cliSessionsError = null;
    _cliSessionsNotice = null;
    if (address != null) unawaited(_loadCliSessions(force: true));
  }

  CliSessionIssuer? get _cli => AppScope.of(context).cliSessions;

  Future<void> _loadCliSessions({bool force = false}) async {
    final cli = _cli;
    final address = _wallet?.address;
    if (cli == null || address == null) return;
    if (_loadingCliSessions) {
      if (force) _reloadRequested = true;
      return;
    }
    if (!force && _cliSessions != null) return;
    _loadingCliSessions = true;
    try {
      final sessions = await cli.list(address);
      if (!mounted || _cliWallet != address) return;
      setState(() {
        _cliSessions = sessions;
        _cliSessionsError = null;
      });
    } on api.ServerpodClientUnauthorized {
      // The wallet is connected but the app has no session yet. The copy
      // action signs in; until then there is nothing to list.
      if (!mounted || _cliWallet != address) return;
      setState(() {
        _cliSessions = const [];
        _cliSessionsError = null;
      });
    } on Object catch (e) {
      if (!mounted || _cliWallet != address) return;
      debugPrint('CLI sessions: could not load: $e');
      setState(() {
        _cliSessionsError = _cliSessions == null
            ? 'Could not load CLI sessions. The server did not answer.'
            : 'Could not refresh CLI sessions. The list below may be stale.';
      });
    } finally {
      _loadingCliSessions = false;
      if (_reloadRequested && mounted) {
        _reloadRequested = false;
        unawaited(_loadCliSessions(force: true));
      }
    }
  }

  Future<void> _copyCliSession() async {
    final cli = _cli;
    final address = _wallet?.address;
    if (cli == null || address == null) return;
    setState(() => _cliSessionsNotice = null);
    await showCliSessionDialog(
      context,
      wallet: address,
      onOpenQuickstart: () => _open(Uri.parse(cliQuickstartUrl)),
      issue: (label) async {
        final grant = await cli.issue(address, label: label);
        // Reload while the dialog is open, so the new session is listed as
        // soon as the token is shown.
        unawaited(_loadCliSessions(force: true));
        return grant;
      },
    );
    if (mounted) unawaited(_loadCliSessions(force: true));
  }

  Future<void> _revokeCliSession(api.CliSession session) async {
    final cli = _cli;
    final address = _wallet?.address;
    if (cli == null || address == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (context) => AlertDialog(
        title: const Text('Revoke CLI session?'),
        content: const Text(
          'A revoked session can still answer for up to 10 minutes. '
          'Revoking it does not sign out this app.',
        ),
        actions: [
          TextButton(
            key: const ValueKey('cli-session-revoke-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('cli-session-revoke-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Revoke'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _wallet?.address != address) {
      return;
    }
    try {
      final revoked = await cli.revoke(address, session.id);
      if (!mounted || _wallet?.address != address) return;
      if (!revoked) {
        setState(
          () => _cliSessionsError =
              'That CLI session is no longer live. The list was refreshed.',
        );
        unawaited(_loadCliSessions(force: true));
        return;
      }
      setState(() {
        _cliSessions = [
          for (final other in _cliSessions ?? const <api.CliSession>[])
            if (other.id != session.id) other,
        ];
        _cliSessionsError = null;
      });
    } on api.ServerpodClientUnauthorized {
      if (!mounted || _wallet?.address != address) return;
      setState(() {
        _cliSessions = const [];
        _cliSessionsError =
            'Your app session ended. Copy a new session for the CLI.';
      });
    } on Object catch (e) {
      if (!mounted || _wallet?.address != address) return;
      debugPrint('CLI sessions: could not revoke: $e');
      setState(
        () => _cliSessionsError =
            'Could not revoke the CLI session. The server did not answer.',
      );
    }
  }

  Future<void> _revokeAllCliSessions() async {
    final cli = _cli;
    final address = _wallet?.address;
    final count = _cliSessions?.length ?? 0;
    if (cli == null || address == null || count == 0) return;
    setState(() => _cliSessionsNotice = null);
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: true,
      builder: (context) => AlertDialog(
        title: const Text('Revoke all CLI sessions?'),
        content: Text(
          '${count == 1 ? '1 session' : '$count sessions'} will end. A '
          'revoked session can still answer for up to 10 minutes. This app '
          'stays signed in.',
        ),
        actions: [
          TextButton(
            key: const ValueKey('cli-sessions-revoke-all-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('cli-sessions-revoke-all-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Revoke all'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _wallet?.address != address) {
      return;
    }
    try {
      final ended = await cli.revokeAll(address);
      if (!mounted || _wallet?.address != address) return;
      setState(() {
        _cliSessions = const [];
        _cliSessionsError = null;
        _cliSessionsNotice = ended == 1
            ? '1 CLI session ended.'
            : '$ended CLI sessions ended.';
      });
      // The server's list has the last word.
      unawaited(_loadCliSessions(force: true));
    } on api.ServerpodClientUnauthorized {
      if (!mounted || _wallet?.address != address) return;
      setState(() {
        _cliSessions = const [];
        _cliSessionsError =
            'Your app session ended, so nothing was revoked. Copy a new '
            'session for the CLI to sign in again.';
      });
    } on Object catch (e) {
      if (!mounted || _wallet?.address != address) return;
      debugPrint('CLI sessions: could not revoke all: $e');
      setState(
        () => _cliSessionsError =
            'Could not revoke the CLI sessions. The server did not answer. '
            'Some may still be live.',
      );
    }
  }

  void _open(Uri url) =>
      unawaited(launchUrl(url, mode: LaunchMode.externalApplication));

  @override
  Widget build(BuildContext context) {
    final wallet = _wallet;
    if (wallet == null) return const SizedBox.shrink();
    final narrow =
        MediaQuery.sizeOf(context).width < Puls3Breakpoints.narrowGutter;
    final gutter = narrow ? Puls3Spacing.md : Puls3Spacing.lg;
    final installUrl = wallet.installUrl;
    final address = wallet.address;
    final cli = _cli;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(gutter, 0, gutter, Puls3Spacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: WalletPanel(
            status: wallet.status,
            walletName: wallet.walletName,
            address: address,
            isOnAppNetwork: wallet.isOnAppNetwork,
            signInFailed: wallet.signInFailed,
            retryingSignIn: wallet.isRetryingSignIn,
            error: wallet.lastError,
            onConnect: () => unawaited(wallet.tryConnect()),
            onDisconnect: () => unawaited(wallet.disconnect()),
            onCopyCliSession: cli == null || address == null
                ? null
                : () => unawaited(_copyCliSession()),
            cliSessions: cli == null ? null : _cliSessions,
            onRevokeCliSession: cli == null
                ? null
                : (session) => unawaited(_revokeCliSession(session)),
            onRevokeAllCliSessions: cli == null
                ? null
                : () => unawaited(_revokeAllCliSessions()),
            onOpenCliQuickstart: cli == null
                ? null
                : () => _open(Uri.parse(cliQuickstartUrl)),
            onOpenMcpSetup: cli == null
                ? null
                : () => _open(Uri.parse(mcpSetupUrl)),
            onRetryCliSessions: cli == null
                ? null
                : () => unawaited(_loadCliSessions(force: true)),
            cliSessionsError: _cliSessionsError,
            cliSessionsNotice: _cliSessionsNotice,
            onInstall: installUrl == null ? null : () => _open(installUrl),
          ),
        ),
      ),
    );
  }
}
