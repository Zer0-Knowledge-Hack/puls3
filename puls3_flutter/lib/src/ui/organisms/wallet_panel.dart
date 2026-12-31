import 'package:flutter/material.dart';
import 'package:puls3_client/puls3_client.dart' as api;

import '../../l10n/l10n.dart';
import '../../domain/puls3_network.dart';
import '../../domain/stellar_format.dart';
import '../../state/wallet_controller.dart';
import '../../theme/puls3_theme.dart';
import '../../wallet/wallet_port.dart';
import '../atoms/primary_button.dart';
import '../molecules/copyable_value_row.dart';
import 'cli_help_section.dart';

/// The wallet sheet (S09, flow F1): connect, connecting, connected (short
/// address, network, copy, disconnect) and every recoverable error.
/// Presentational: the container passes the state and the callbacks.
class WalletPanel extends StatelessWidget {
  const WalletPanel({
    super.key,
    required this.status,
    required this.walletName,
    required this.onConnect,
    required this.onDisconnect,
    this.address,
    this.isOnAppNetwork = true,
    this.signInFailed = false,
    this.retryingSignIn = false,
    this.error,
    this.onInstall,
    this.onCopyCliSession,
    this.cliSessions,
    this.onRevokeCliSession,
    this.onRevokeAllCliSessions,
    this.onOpenCliQuickstart,
    this.onOpenMcpSetup,
    this.onRetryCliSessions,
    this.cliSessionsError,
    this.cliSessionsNotice,
  });

  final WalletStatus status;
  final String walletName;
  final String? address;
  final bool isOnAppNetwork;

  /// The wallet is connected, but the server gave it no session. [onConnect]
  /// tries again.
  final bool signInFailed;

  /// The retry is running: it shows progress and takes no second tap.
  final bool retryingSignIn;
  final WalletException? error;
  final VoidCallback onConnect;
  final VoidCallback onDisconnect;

  /// Opens the wallet's install page; null when there is none.
  final VoidCallback? onInstall;

  /// Creates a session for the puls3 CLI (#259); null hides the action.
  final VoidCallback? onCopyCliSession;

  /// The caller's live CLI sessions, oldest first; null while there is no
  /// server session or they have not loaded.
  final List<api.CliSession>? cliSessions;

  /// Revokes one CLI session after the container confirms it.
  final ValueChanged<api.CliSession>? onRevokeCliSession;

  /// Revokes every CLI session after the container confirms it.
  final VoidCallback? onRevokeAllCliSessions;

  /// The links of [CliHelpSection]; null hides it.
  final VoidCallback? onOpenCliQuickstart;
  final VoidCallback? onOpenMcpSetup;

  /// Loads the list again after an error.
  final VoidCallback? onRetryCliSessions;

  /// Why the CLI session list could not be refreshed; the list is kept.
  final String? cliSessionsError;

  /// What the last action on the sessions did, such as "Revoke all".
  final String? cliSessionsNotice;

  @override
  Widget build(BuildContext context) {
    final address = this.address;
    final Widget body = switch (status) {
      WalletStatus.connected ||
      WalletStatus.signed when address != null => _Connected(
        address: address,
        walletName: walletName,
        isOnAppNetwork: isOnAppNetwork,
        signed: status == WalletStatus.signed,
        onRetrySignIn: signInFailed && status != WalletStatus.signed
            ? onConnect
            : null,
        retryingSignIn: retryingSignIn,
        onDisconnect: onDisconnect,
        onCopyCliSession: onCopyCliSession,
        cliSessions: cliSessions,
        onRevokeCliSession: onRevokeCliSession,
        onRevokeAllCliSessions: onRevokeAllCliSessions,
        onOpenCliQuickstart: onOpenCliQuickstart,
        onOpenMcpSetup: onOpenMcpSetup,
        onRetryCliSessions: onRetryCliSessions,
        cliSessionsError: cliSessionsError,
        cliSessionsNotice: cliSessionsNotice,
      ),
      WalletStatus.connecting => _Connecting(walletName: walletName),
      WalletStatus.signing => _Signing(walletName: walletName),
      WalletStatus.signingIn => _SigningIn(walletName: walletName),
      WalletStatus.rejected ||
      WalletStatus.wrongNetwork ||
      WalletStatus.error => _Error(
        error: error,
        walletName: walletName,
        // Connected means the failure came from a signature, not a
        // connection.
        whileSigning: address != null,
        onRetry: onConnect,
        onInstall: onInstall,
      ),
      _ => _Disconnected(walletName: walletName, onConnect: onConnect),
    };
    return AnimatedSwitcher(duration: Puls3Durations.fast, child: body);
  }
}

TextStyle get _title => Puls3Text.title.copyWith(fontSize: 17);
TextStyle get _muted => Puls3Text.bodyMuted.copyWith(fontSize: 13, height: 1.4);

class _Header extends StatelessWidget {
  const _Header({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.color = Puls3Colors.lavender,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Puls3Colors.surface,
              border: Border.all(color: Puls3Colors.hairline),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: Puls3Spacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _title),
                const SizedBox(height: 2),
                Text(message, style: _muted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Disconnected extends StatelessWidget {
  const _Disconnected({required this.walletName, required this.onConnect});

  final String walletName;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('wallet-state-disconnected'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Header(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Connect a wallet',
          message:
              'Your wallet signs deploys and payments. puls3 never sees '
              'your secret key.',
        ),
        const SizedBox(height: Puls3Spacing.md),
        PrimaryButton(
          label: 'Connect $walletName',
          icon: Icons.account_balance_wallet_outlined,
          expand: true,
          onPressed: onConnect,
        ),
        const SizedBox(height: Puls3Spacing.xs),
        Text(
          activeNetwork.isMainnet
              ? context.l10n.walletMainnetOnly
              : context.l10n.walletTestnetOnly,
          textAlign: TextAlign.center,
          style: _muted.copyWith(fontSize: 12),
        ),
      ],
    );
  }
}

class _Connecting extends StatelessWidget {
  const _Connecting({required this.walletName});

  final String walletName;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('wallet-state-connecting'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          icon: Icons.hourglass_top_rounded,
          title: 'Waiting for $walletName…',
          message: 'Approve the connection in the $walletName window.',
          color: Puls3Colors.accent,
        ),
        const SizedBox(height: Puls3Spacing.md),
        const _WaitingBar(),
      ],
    );
  }
}

/// Progress shown while a wallet prompt is open.
class _WaitingBar extends StatelessWidget {
  const _WaitingBar();

  @override
  Widget build(BuildContext context) {
    return const ClipRRect(
      borderRadius: Puls3Radius.pillAll,
      child: LinearProgressIndicator(
        minHeight: 3,
        color: Puls3Colors.accent,
        backgroundColor: Puls3Colors.hairline,
      ),
    );
  }
}

class _Signing extends StatelessWidget {
  const _Signing({required this.walletName});

  final String walletName;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('wallet-state-signing'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          icon: Icons.draw_outlined,
          title: 'Waiting for wallet confirmation…',
          message:
              'Review the transaction in $walletName and approve it. '
              'puls3 sends it exactly as prepared.',
          color: Puls3Colors.accent,
        ),
        const SizedBox(height: Puls3Spacing.md),
        const _WaitingBar(),
      ],
    );
  }
}

/// The sign-in prompt is open. The wallet shows it as a transaction with a
/// fee, so the copy says what it really is before the user decides.
class _SigningIn extends StatelessWidget {
  const _SigningIn({required this.walletName});

  final String walletName;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('wallet-state-signing-in'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          icon: Icons.verified_user_outlined,
          title: 'Sign in with $walletName',
          message: signInNotice(walletName),
          color: Puls3Colors.accent,
        ),
        const SizedBox(height: Puls3Spacing.md),
        const _WaitingBar(),
      ],
    );
  }
}

/// What the sign-in prompt is, wherever the app asks for it (#334 T8.3).
String signInNotice(String walletName) =>
    '$walletName asks you to confirm a sign-in. It only proves this account '
    'is yours: it is not a payment, it is never sent to the network and the '
    'fee it shows is never charged.';

class _Connected extends StatelessWidget {
  const _Connected({
    required this.address,
    required this.walletName,
    required this.isOnAppNetwork,
    required this.onDisconnect,
    this.signed = false,
    this.onRetrySignIn,
    this.retryingSignIn = false,
    this.onCopyCliSession,
    this.cliSessions,
    this.onRevokeCliSession,
    this.onRevokeAllCliSessions,
    this.onOpenCliQuickstart,
    this.onOpenMcpSetup,
    this.onRetryCliSessions,
    this.cliSessionsError,
    this.cliSessionsNotice,
  });

  final String address;
  final String walletName;
  final bool isOnAppNetwork;
  final bool signed;

  /// Set when the sign-in failed: the panel says so and offers to retry.
  final VoidCallback? onRetrySignIn;
  final bool retryingSignIn;
  final VoidCallback onDisconnect;
  final VoidCallback? onCopyCliSession;
  final List<api.CliSession>? cliSessions;
  final ValueChanged<api.CliSession>? onRevokeCliSession;
  final VoidCallback? onRevokeAllCliSessions;
  final VoidCallback? onOpenCliQuickstart;
  final VoidCallback? onOpenMcpSetup;
  final VoidCallback? onRetryCliSessions;
  final String? cliSessionsError;
  final String? cliSessionsNotice;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: ValueKey(signed ? 'wallet-state-signed' : 'wallet-state-connected'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (onRetrySignIn case final retry?) ...[
          _Header(
            key: const ValueKey('wallet-sign-in-failed'),
            icon: Icons.error_outline_rounded,
            title: 'Connected, not signed in',
            message:
                '$walletName is connected, but puls3 could not sign you in. '
                'Hires and deploys need it.',
            color: Puls3Colors.accent,
          ),
          const SizedBox(height: Puls3Spacing.md),
          PrimaryButton(
            key: const ValueKey('wallet-retry-sign-in'),
            label: retryingSignIn ? 'Signing in…' : 'Try again',
            icon: Icons.refresh_rounded,
            expand: true,
            isLoading: retryingSignIn,
            onPressed: retry,
          ),
        ] else
          _Header(
            icon: Icons.check_circle_rounded,
            title: signed ? 'Transaction signed' : 'Connected',
            message: signed
                ? 'Signed with $walletName. puls3 submits it for you.'
                : 'Signing with $walletName.',
            color: Puls3Colors.success,
          ),
        const SizedBox(height: Puls3Spacing.md),
        Container(
          padding: const EdgeInsets.only(
            left: Puls3Spacing.sm,
            top: Puls3Spacing.xxs,
            bottom: Puls3Spacing.xxs,
          ),
          decoration: BoxDecoration(
            color: Puls3Colors.surface,
            borderRadius: Puls3Radius.mdAll,
            border: Border.all(color: Puls3Colors.hairline),
          ),
          child: Column(
            children: [
              CopyableValueRow(
                label: 'Address',
                value: address,
                display: shortenAddress(address),
                copyLabel: 'Copy address',
              ),
              Padding(
                padding: const EdgeInsets.only(
                  right: Puls3Spacing.sm,
                  bottom: Puls3Spacing.xs,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Network',
                        style: _muted.copyWith(fontSize: 12),
                      ),
                    ),
                    _NetworkBadge(onAppNetwork: isOnAppNetwork),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Puls3Spacing.md),
        if (onCopyCliSession case final copy?) ...[
          PrimaryButton(
            key: const ValueKey('wallet-copy-cli-session'),
            label: 'Copy session for CLI',
            icon: Icons.terminal_rounded,
            variant: PrimaryButtonVariant.outline,
            expand: true,
            onPressed: copy,
          ),
          const SizedBox(height: Puls3Spacing.sm),
        ],
        if (cliSessions case final sessions? when sessions.isNotEmpty) ...[
          const SizedBox(height: Puls3Spacing.xs),
          Row(
            children: [
              Expanded(
                child: Text(
                  'CLI sessions',
                  style: _title.copyWith(fontSize: 14),
                ),
              ),
              if (onRevokeAllCliSessions != null)
                TextButton(
                  key: const ValueKey('cli-sessions-revoke-all'),
                  onPressed: onRevokeAllCliSessions,
                  child: const Text('Revoke all'),
                ),
            ],
          ),
          const SizedBox(height: Puls3Spacing.xs),
          for (final session in sessions)
            _CliSessionRow(
              session: session,
              onRevoke: onRevokeCliSession == null
                  ? null
                  : () => onRevokeCliSession!(session),
            ),
          const SizedBox(height: Puls3Spacing.xs),
          Text(
            'A revoked session can still answer for up to 10 minutes. '
            'Revoking it does not sign out this app.',
            style: _muted.copyWith(fontSize: 12),
          ),
          const SizedBox(height: Puls3Spacing.sm),
        ],
        if (cliSessionsNotice case final notice?) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              notice,
              key: const ValueKey('cli-sessions-notice'),
              style: _muted.copyWith(fontSize: 12, color: Puls3Colors.success),
            ),
          ),
          const SizedBox(height: Puls3Spacing.sm),
        ],
        if (cliSessionsError case final error?) ...[
          Text(
            error,
            key: const ValueKey('cli-sessions-error'),
            style: _muted.copyWith(fontSize: 12, color: Puls3Colors.accent),
          ),
          if (onRetryCliSessions != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const ValueKey('cli-sessions-retry'),
                onPressed: onRetryCliSessions,
                child: const Text('Retry'),
              ),
            ),
          const SizedBox(height: Puls3Spacing.sm),
        ],
        if ((onOpenCliQuickstart, onOpenMcpSetup) case (
          final quickstart?,
          final setup?,
        )) ...[
          CliHelpSection(
            onOpenCliQuickstart: quickstart,
            onOpenMcpSetup: setup,
          ),
          const SizedBox(height: Puls3Spacing.sm),
        ],
        PrimaryButton(
          label: 'Disconnect',
          icon: Icons.logout_rounded,
          variant: PrimaryButtonVariant.outline,
          expand: true,
          onPressed: onDisconnect,
        ),
      ],
    );
  }
}

class _NetworkBadge extends StatelessWidget {
  const _NetworkBadge({required this.onAppNetwork});

  final bool onAppNetwork;

  @override
  Widget build(BuildContext context) {
    final color = onAppNetwork && !activeNetwork.isMainnet
        ? Puls3Colors.success
        : Puls3Colors.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: Puls3Radius.pillAll,
        border: Border.all(color: color),
      ),
      child: Text(
        onAppNetwork ? activeNetwork.shortName : 'Wrong network',
        style: Puls3Text.caption.copyWith(fontSize: 12, color: color),
      ),
    );
  }
}

/// One live CLI session: its name, when it was created, last used and when it
/// ends. It never shows the token or the full session id.
class _CliSessionRow extends StatelessWidget {
  const _CliSessionRow({required this.session, this.onRevoke});

  final api.CliSession session;
  final VoidCallback? onRevoke;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('cli-session-${session.id}'),
      padding: const EdgeInsets.all(Puls3Spacing.sm),
      margin: const EdgeInsets.only(bottom: Puls3Spacing.xs),
      decoration: BoxDecoration(
        color: Puls3Colors.surface,
        borderRadius: Puls3Radius.mdAll,
        border: Border.all(color: Puls3Colors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            session.label ?? 'CLI session',
            style: _title.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 2),
          Text(
            'Created ${_sessionDate(session.createdAt)} · '
            'Last used ${_sessionDate(session.lastUsedAt)} · '
            'Ends ${_sessionDate(session.expiresAt)}',
            style: _muted.copyWith(fontSize: 12, height: 1.5),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: ValueKey('cli-session-revoke-${session.id}'),
              onPressed: onRevoke,
              child: const Text('Revoke'),
            ),
          ),
        ],
      ),
    );
  }
}

String _sessionDate(DateTime value) {
  final text = value.toUtc().toIso8601String().substring(0, 16);
  return '${text.replaceFirst('T', ' ')} UTC';
}

class _Error extends StatelessWidget {
  const _Error({
    required this.error,
    required this.walletName,
    required this.onRetry,
    this.whileSigning = false,
    this.onInstall,
  });

  final WalletException? error;
  final String walletName;
  final bool whileSigning;
  final VoidCallback onRetry;
  final VoidCallback? onInstall;

  @override
  Widget build(BuildContext context) {
    final (key, icon, title, message) = switch (error) {
      WalletSignatureRejected() when whileSigning => (
        'rejected',
        Icons.block_rounded,
        'Signature rejected',
        'You rejected the transaction in $walletName. Nothing was sent.',
      ),
      WalletSignatureRejected() => (
        'rejected',
        Icons.block_rounded,
        'Connection cancelled',
        'You declined the request in $walletName. Nothing was shared.',
      ),
      WalletWrongNetwork() => (
        'wrong-network',
        Icons.swap_horiz_rounded,
        'Wrong network',
        'Your wallet is on another network. Switch $walletName to '
            '${activeNetwork.name} to continue.',
      ),
      WalletAccountChanged() => (
        'account-changed',
        Icons.manage_accounts_outlined,
        'Account changed',
        'The account in $walletName changed. Connect again to continue.',
      ),
      WalletTimedOut() => (
        'timed-out',
        Icons.hourglass_disabled_rounded,
        'No answer from $walletName',
        'The $walletName window was closed or never opened. Open '
            '$walletName, then try again.',
      ),
      WalletLedgerUnavailable() => (
        'ledger-unavailable',
        Icons.cloud_off_rounded,
        'Stellar could not be reached',
        'puls3 could not check the latest Stellar ledger. Nothing was '
            'signed. Check your connection, then try again.',
      ),
      WalletPayloadExpired() => (
        'payload-expired',
        Icons.timer_off_outlined,
        'Transaction expired',
        'The transaction expired before it was signed. Nothing was signed. '
            'Try again to prepare a new one.',
      ),
      WalletInvalidPayload() => (
        'invalid-payload',
        Icons.gpp_bad_outlined,
        'Transaction refused',
        'puls3 refused to ask $walletName to sign this transaction. '
            'Nothing was signed.',
      ),
      WalletNotInstalled() => (
        'not-installed',
        Icons.extension_off_outlined,
        '$walletName not found',
        'Install the $walletName extension, reload this page, then '
            'connect.',
      ),
      WalletConnectorUnavailable() => (
        'connector-unavailable',
        Icons.cloud_off_rounded,
        'Could not load the wallet connector',
        'puls3 could not load what it needs to talk to $walletName. Check '
            'your connection or ad blocker, then reload this page.',
      ),
      WalletUnavailable() => (
        'unavailable',
        Icons.lock_outline_rounded,
        '$walletName is locked',
        'Unlock $walletName, then try again.',
      ),
      _ => (
        'failed',
        Icons.error_outline_rounded,
        'Wallet connection failed',
        'Something went wrong with $walletName. Try again.',
      ),
    };
    final install = error is WalletNotInstalled ? onInstall : null;
    return Column(
      key: ValueKey('wallet-state-$key'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          icon: icon,
          title: title,
          message: message,
          color: Puls3Colors.accent,
        ),
        const SizedBox(height: Puls3Spacing.md),
        if (install != null) ...[
          PrimaryButton(
            label: 'Install $walletName',
            icon: Icons.open_in_new_rounded,
            expand: true,
            onPressed: install,
          ),
          const SizedBox(height: Puls3Spacing.xs),
        ],
        PrimaryButton(
          label: 'Try again',
          icon: Icons.refresh_rounded,
          variant: install == null
              ? PrimaryButtonVariant.filled
              : PrimaryButtonVariant.outline,
          expand: true,
          onPressed: onRetry,
        ),
      ],
    );
  }
}
