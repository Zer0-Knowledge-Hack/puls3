import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:puls3_client/puls3_client.dart' as api;

import '../domain/stellar_format.dart';
import '../theme/puls3_theme.dart';
import '../ui/molecules/copyable_value_row.dart';

/// Creates a CLI session with an optional name.
typedef IssueCliSession = Future<api.CliSessionGrant> Function(String? label);

/// The longest name the server accepts.
const maxCliSessionLabelLength = 32;

/// Creates and shows a new CLI session once (#259, #469). The dialog says
/// which [wallet] the session acts for and asks for an optional name. [issue]
/// creates it on "Create session"; the dialog then shows its refresh token
/// with a copy button, and forgets it on close. The token is never stored,
/// logged or shown again.
Future<void> showCliSessionDialog(
  BuildContext context, {
  required String wallet,
  required IssueCliSession issue,
  required VoidCallback onOpenQuickstart,
}) {
  return showDialog<void>(
    context: context,
    useRootNavigator: true,
    builder: (_) => CliSessionDialog(
      wallet: wallet,
      issue: issue,
      onOpenQuickstart: onOpenQuickstart,
    ),
  );
}

/// The dialog of [showCliSessionDialog].
class CliSessionDialog extends StatefulWidget {
  const CliSessionDialog({
    super.key,
    required this.wallet,
    required this.issue,
    required this.onOpenQuickstart,
  });

  final String wallet;
  final IssueCliSession issue;
  final VoidCallback onOpenQuickstart;

  @override
  State<CliSessionDialog> createState() => _CliSessionDialogState();
}

class _CliSessionDialogState extends State<CliSessionDialog> {
  final _name = TextEditingController();
  api.CliSessionGrant? _grant;
  String? _error;
  var _creating = false;
  var _copied = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_creating || _grant != null) return;
    setState(() {
      _creating = true;
      _error = null;
    });
    final name = _name.text.trim();
    api.CliSessionGrant? grant;
    String? error;
    try {
      grant = await widget.issue(name.isEmpty ? null : name);
    } on api.Puls3ApiException catch (e) {
      error = e.code == 'InvalidCliSessionLabel'
          ? 'Use a name of at most $maxCliSessionLabelLength characters, '
                'without control characters.'
          : _failed;
    } on Object {
      error = _failed;
    }
    if (!mounted) return;
    setState(() {
      _creating = false;
      _grant = grant;
      _error = error;
    });
  }

  static const _failed =
      'Could not create a CLI session. Your wallet stays signed in; '
      'try again.';

  Future<void> _copy(String token) async {
    await Clipboard.setData(ClipboardData(text: token));
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final grant = _grant;
    return AlertDialog(
      title: const Text('Session for CLI'),
      scrollable: true,
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CopyableValueRow(
              key: const ValueKey('cli-session-wallet'),
              label: 'Acts for wallet',
              value: widget.wallet,
              display: shortenAddress(widget.wallet),
              copyLabel: 'Copy wallet address',
            ),
            const SizedBox(height: Puls3Spacing.xs),
            if (grant == null)
              ..._form()
            else
              _Grant(
                grant: grant,
                copied: _copied,
                onCopy: () => _copy(grant.refreshToken),
              ),
            // Below the token, so its copy button shows without scrolling.
            const SizedBox(height: Puls3Spacing.sm),
            _Guidance(onOpenQuickstart: widget.onOpenQuickstart),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('cli-session-close'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(grant == null ? 'Cancel' : 'Done'),
        ),
        if (grant == null)
          FilledButton(
            key: const ValueKey('cli-session-create'),
            onPressed: _creating ? null : _create,
            child: Text(_creating ? 'Creating…' : 'Create session'),
          ),
      ],
    );
  }

  List<Widget> _form() => [
    TextField(
      key: const ValueKey('cli-session-name'),
      controller: _name,
      enabled: !_creating,
      maxLength: maxCliSessionLabelLength,
      decoration: const InputDecoration(
        labelText: 'Name (optional)',
        hintText: 'laptop',
      ),
      onSubmitted: (_) => _create(),
    ),
    const Text(
      'It ends 72 hours after you create it.',
      style: TextStyle(fontSize: 12),
    ),
    if (_error case final error?) ...[
      const SizedBox(height: Puls3Spacing.xs),
      Text(
        error,
        key: const ValueKey('cli-session-error'),
        style: Puls3Text.caption.copyWith(color: Puls3Colors.accent),
      ),
    ],
  ];
}

class _Guidance extends StatelessWidget {
  const _Guidance({required this.onOpenQuickstart});

  final VoidCallback onOpenQuickstart;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 12, height: 1.4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Paste it in the terminal when puls3 or the MCP server asks for it. '
          'Never in a chat or a file in a repository.',
          style: style,
        ),
        const SizedBox(height: Puls3Spacing.xxs),
        const Text(
          "This is a session, not your wallet's secret key (S…).",
          style: style,
        ),
        TextButton(
          key: const ValueKey('cli-session-quickstart'),
          onPressed: onOpenQuickstart,
          child: const Text('CLI quickstart'),
        ),
      ],
    );
  }
}

class _Grant extends StatelessWidget {
  const _Grant({
    required this.grant,
    required this.copied,
    required this.onCopy,
  });

  final api.CliSessionGrant grant;
  final bool copied;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final expires = grant.expiresAt.toUtc().toIso8601String();
    return Column(
      key: const ValueKey('cli-session-grant'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Anyone with this token can act as your wallet in puls3 until '
          '$expires. Treat it like a password: do not share it, paste it '
          'in chat or commit it. It is shown only now.',
          style: Puls3Text.caption.copyWith(color: Puls3Colors.accent),
        ),
        const SizedBox(height: Puls3Spacing.sm),
        Container(
          padding: const EdgeInsets.all(Puls3Spacing.sm),
          decoration: BoxDecoration(
            color: Puls3Colors.surface,
            borderRadius: Puls3Radius.mdAll,
            border: Border.all(color: Puls3Colors.hairline),
          ),
          child: SelectableText(
            grant.refreshToken,
            key: const ValueKey('cli-session-token'),
            maxLines: 3,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        const SizedBox(height: Puls3Spacing.sm),
        OutlinedButton.icon(
          key: const ValueKey('cli-session-copy'),
          onPressed: onCopy,
          icon: Icon(copied ? Icons.check_rounded : Icons.copy_rounded),
          label: Text(copied ? 'Copied' : 'Copy token'),
        ),
        const SizedBox(height: Puls3Spacing.sm),
        const Text(
          'Then, in your terminal: export PULS3_REFRESH_TOKEN=<token>. Your '
          'app session is not affected. Revoking this session stops it within '
          '10 minutes.',
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}
