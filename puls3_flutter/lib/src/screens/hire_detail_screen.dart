import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/stellar_explorer.dart';
import '../hire/hire_flow_controller.dart' show walletErrorMessage;
import '../hire/hire_gateway.dart';
import '../l10n/l10n.dart';
import '../state/app_scope.dart';
import '../state/wallet_controller.dart';
import '../theme/puls3_theme.dart';
import '../ui/atoms/content_width.dart';
import '../ui/molecules/empty_state.dart';
import '../ui/molecules/error_banner.dart';
import '../ui/organisms/hire_detail_view.dart';
import '../ui/organisms/site_footer.dart';
import '../wallet/expected_call.dart';
import '../wallet/wallet_port.dart';
import 'rate_hire_sheet.dart';

Future<void> _launch(Uri url) async {
  await launchUrl(url, mode: LaunchMode.externalApplication);
}

Future<void> _copy(String text) => Clipboard.setData(ClipboardData(text: text));

enum _Status { loading, ready, notFound, needsWallet, needsSignIn, error }

/// `/hires/:id` (S06, flows F6 and F7): the container. It reads the hire
/// with the connected wallet (`HireEndpoint.getHire`) and polls it every
/// [pollInterval] until the hire is terminal and its rating, if any, is
/// confirmed. Approve and Reject sign `complete` / `reject` through
/// [HireGateway]; Rate opens S10. The presentational view never calls the
/// client.
class HireDetailScreen extends StatefulWidget {
  const HireDetailScreen({
    super.key,
    required this.hireId,
    this.openUrl = _launch,
    this.copyText = _copy,
    this.pollInterval = const Duration(seconds: 4),
    this.now = DateTime.now,
  });

  /// The `:id` path parameter, unparsed.
  final String hireId;
  final Future<void> Function(Uri url) openUrl;
  final Future<void> Function(String text) copyText;
  final Duration pollInterval;
  final DateTime Function() now;

  @override
  State<HireDetailScreen> createState() => _HireDetailScreenState();
}

class _HireDetailScreenState extends State<HireDetailScreen> {
  _Status _status = _Status.loading;
  HireProgress? _hire;

  /// Why the last refresh or sign-in failed, until the next attempt.
  String? _error;

  /// True when [_error] came from a failed `_pay()` attempt, so scheduled
  /// background polls keep showing it until the user acts or the hire moves
  /// past [HireStage.awaitingPayment].
  bool _payError = false;
  bool _busy = false;
  bool _approving = false;
  bool _rejecting = false;
  bool _claiming = false;
  bool _paying = false;
  bool _createJobSent = false;
  bool _fundSent = false;

  bool get _acting => _approving || _rejecting || _claiming || _paying;

  /// The score sent from S10 in this visit, before the next poll returns the
  /// one stored by the server (#242).
  int? _ratedScore;
  Timer? _poll;
  WalletController? _wallet;
  String? _address;

  /// The wallet's [WalletController.sessionEpoch] when this screen loaded:
  /// a sign-in that completes after the address appeared reloads it.
  int? _epoch;
  final _reason = TextEditingController();

  /// The typed reason, or [defaultRejectReason] when the user gave none:
  /// the field is optional, the server needs a reason (#334 T8.4).
  String get _rejectReason {
    final typed = _reason.text.trim();
    return typed.isEmpty ? defaultRejectReason : typed;
  }

  /// Bumped per request, so a stale answer never overwrites a newer one.
  int _request = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wallet = AppScope.of(context).wallet;
    if (identical(wallet, _wallet)) return;
    _wallet?.removeListener(_onWallet);
    _wallet = wallet..addListener(_onWallet);
    _address = wallet.address;
    _epoch = wallet.sessionEpoch;
    unawaited(_load());
  }

  @override
  void didUpdateWidget(HireDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hireId != widget.hireId) _restart();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _reason.dispose();
    _wallet?.removeListener(_onWallet);
    super.dispose();
  }

  /// Another account can read other hires only, and a new session can read
  /// what a missing one could not: start over with it.
  void _onWallet() {
    final address = _wallet?.address;
    final epoch = _wallet?.sessionEpoch;
    if (address == _address && epoch == _epoch) return;
    _address = address;
    _epoch = epoch;
    _restart();
  }

  void _restart() {
    _createJobSent = false;
    _fundSent = false;
    setState(() {
      _hire = null;
      _ratedScore = null;
      _error = null;
      _payError = false;
      _status = _Status.loading;
    });
    unawaited(_load());
  }

  Future<void> _load({bool preserveError = false}) async {
    _poll?.cancel();
    final request = ++_request;
    final id = int.tryParse(widget.hireId);
    if (id == null || id < 1) {
      setState(() => _status = _Status.notFound);
      return;
    }
    final consumer = _wallet?.address;
    if (consumer == null) {
      setState(() => _status = _Status.needsWallet);
      return;
    }
    setState(() => _busy = true);
    try {
      final hire = await AppScope.of(
        context,
      ).hireGateway.getHire(id, consumer);
      if (!mounted || request != _request) return;
      setState(() {
        final clearPayError =
            _payError && hire.stage != HireStage.awaitingPayment;
        _hire = hire;
        if (hire.fundFailed) _fundSent = false;
        if (!preserveError || clearPayError) {
          _error = null;
          _payError = false;
        }
        _busy = false;
        _status = _Status.ready;
      });
      if (!hire.stage.isFinal || hire.feedbackPending) {
        _poll = Timer(
          widget.pollInterval,
          () => unawaited(_load(preserveError: true)),
        );
      }
    } on HireGatewayException catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _busy = false;
        switch (e) {
          case HireNotFound():
            _hire = null;
            _status = _Status.notFound;
          case HireNotSignedIn():
            _status = _Status.needsSignIn;
          default:
            _error = e.message;
            _status = _hire == null ? _Status.error : _Status.ready;
        }
      });
    }
  }

  Future<void> _connect() async {
    // A connected wallet notifies [_onWallet], which loads the hire.
    await _wallet!.tryConnect();
  }

  Future<void> _signIn() async {
    final wallet = _wallet!;
    final address = wallet.address;
    if (address == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _payError = false;
    });
    try {
      await AppScope.of(
        context,
      ).hireGateway.ensureSignedIn(address, wallet.signChallenge);
    } on WalletException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is WalletSignatureRejected
            ? 'You cancelled the sign-in in your wallet.'
            : walletErrorMessage(e);
      });
      return;
    } on HireGatewayException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
      return;
    }
    if (!mounted) return;
    setState(() => _status = _Status.loading);
    await _load();
  }

  void _back() => context.go('/market');

  void _openPayment(HireProgress hire) {
    final url =
        hire.paymentExplorerUrl ?? stellarExpertTxUrl(hire.paymentTransaction!);
    unawaited(widget.openUrl(Uri.parse(url)));
  }

  void _openDecision(HireProgress hire) {
    final url =
        hire.decisionExplorerUrl ??
        stellarExpertTxUrl(hire.decisionTransaction!);
    unawaited(widget.openUrl(Uri.parse(url)));
  }

  void _openFeedback(HireProgress hire) {
    final url =
        hire.feedbackExplorerUrl ??
        stellarExpertTxUrl(hire.feedbackTransaction!);
    unawaited(widget.openUrl(Uri.parse(url)));
  }

  Future<void> _rate(HireProgress hire) async {
    final consumer = _address;
    if (consumer == null) return;
    final score = await showRateHireSheet(
      context,
      hire: hire,
      consumer: consumer,
    );
    if (score == null || !mounted) return;
    setState(() => _ratedScore = score);
    // Polls until the tracker confirms the `give_feedback`.
    await _load();
  }

  /// The agent the signed call must name.
  int _agentIdOf(HireProgress hire) =>
      hire.agentRegistryId ??
      (throw const WalletInvalidPayload('The hire names no agent.'));

  Future<void> _decide({required bool approve}) async {
    if (_acting) return;
    final hire = _hire;
    final wallet = _wallet;
    final address = wallet?.address;
    if (hire == null || wallet == null || address == null) return;
    _poll?.cancel();
    setState(() {
      if (approve) {
        _approving = true;
      } else {
        _rejecting = true;
      }
      _error = null;
      _payError = false;
    });
    try {
      final gateway = AppScope.of(context).hireGateway;
      await gateway.ensureSignedIn(address, wallet.signChallenge);
      final preparation = approve
          ? await gateway.prepareComplete(hire.hireId)
          : await gateway.prepareReject(hire.hireId, _rejectReason);
      final signed = await wallet.signTransaction(
        preparation.unsignedTransaction,
        gateway.isDemo
            ? const DemoCall()
            : approve
            ? CompleteJobCall(
                jobId: hire.requiredJobId,
                agentId: _agentIdOf(hire),
                priceUsdcStroops: hire.priceUsdcStroops,
                result: hire.result,
              )
            : RejectJobCall(
                jobId: hire.requiredJobId,
                agentId: _agentIdOf(hire),
                priceUsdcStroops: hire.priceUsdcStroops,
                result: hire.result,
                reason: _rejectReason,
              ),
      );
      await gateway.submit(hire.hireId, preparation, signed);
      if (!mounted) return;
      setState(() {
        _approving = false;
        _rejecting = false;
      });
      await _load();
    } on WalletException catch (e) {
      if (!mounted) return;
      setState(() {
        _approving = false;
        _rejecting = false;
        _error = e is WalletSignatureRejected
            ? context.l10n.hireDecisionCancelled
            : walletErrorMessage(e);
      });
      // The hire on screen may be out of date: show its current state.
      if (e is WalletInvalidPayload) await _load(preserveError: true);
    } on HireGatewayException catch (e) {
      if (!mounted) return;
      setState(() {
        _approving = false;
        _rejecting = false;
        _error = e.message;
      });
    }
  }

  Future<void> _claimRefund() async {
    if (_acting) return;
    final hire = _hire;
    final wallet = _wallet;
    final address = wallet?.address;
    if (hire == null || wallet == null || address == null) return;
    _poll?.cancel();
    setState(() {
      _claiming = true;
      _error = null;
      _payError = false;
    });
    try {
      final gateway = AppScope.of(context).hireGateway;
      await gateway.ensureSignedIn(address, wallet.signChallenge);
      final preparation = await gateway.prepareClaimRefund(hire.hireId);
      final signed = await wallet.signTransaction(
        preparation.unsignedTransaction,
        gateway.isDemo
            ? const DemoCall()
            : ClaimRefundCall(jobId: hire.requiredJobId),
      );
      await gateway.submit(hire.hireId, preparation, signed);
      if (!mounted) return;
      setState(() => _claiming = false);
      await _load();
    } on WalletException catch (e) {
      if (!mounted) return;
      setState(() {
        _claiming = false;
        _error = e is WalletSignatureRejected
            ? context.l10n.hireDecisionCancelled
            : walletErrorMessage(e);
      });
    } on HireGatewayException catch (e) {
      if (!mounted) return;
      setState(() {
        _claiming = false;
        _error = e.message;
      });
    }
  }

  Future<void> _pay() async {
    if (_acting) return;
    final hire = _hire;
    final wallet = _wallet;
    final address = wallet?.address;
    if (hire == null || wallet == null || address == null) return;
    _poll?.cancel();
    setState(() {
      _paying = true;
      _error = null;
      _payError = false;
    });
    try {
      final gateway = AppScope.of(context).hireGateway;
      if (hire.paymentTransaction == null) {
        await gateway.checkFunds(
          address,
          hire.priceUsdcStroops + hire.subcontractReserveUsdcStroops,
        );
      }
      await gateway.ensureSignedIn(address, wallet.signChallenge);
      if (hire.status == null && !_createJobSent) {
        try {
          final createPrep = await gateway.prepareCreateJob(hire.hireId);
          final signedCreate = await wallet.signTransaction(
            createPrep.unsignedTransaction,
            gateway.isDemo
                ? const DemoCall()
                : CreateJobCall(
                    agentId: _agentIdOf(hire),
                    priceUsdcStroops: hire.priceUsdcStroops,
                  ),
          );
          await gateway.submit(hire.hireId, createPrep, signedCreate);
        } on HireCreateJobPending {
          // An earlier create_job is in flight: prepareFund waits for it.
        }
        _createJobSent = true;
      }
      final EscrowPreparation fundPrep;
      try {
        fundPrep = await gateway.prepareFund(hire.hireId);
      } on Object {
        _createJobSent = false;
        rethrow;
      }
      // The job of a hire first signed here has a number only now.
      final funded = gateway.isDemo || hire.jobId != null
          ? hire
          : await gateway.getHire(hire.hireId, address);
      // Closed while the job was read: ask for no signature.
      if (!mounted) return;
      final signedFund = await wallet.signTransaction(
        fundPrep.unsignedTransaction,
        gateway.isDemo
            ? const DemoCall()
            : FundCall(
                jobId: funded.requiredJobId,
                agentId: _agentIdOf(hire),
                priceUsdcStroops: hire.priceUsdcStroops,
                reserveUsdcStroops: hire.subcontractReserveUsdcStroops,
              ),
      );
      await gateway.submit(hire.hireId, fundPrep, signedFund);
      _fundSent = true;
      if (!mounted) return;
      setState(() => _paying = false);
      await _load();
    } on WalletException catch (e) {
      if (!mounted) return;
      setState(() {
        _paying = false;
        _payError = true;
        _error = e is WalletSignatureRejected
            ? context.l10n.hirePayCancelled
            : walletErrorMessage(e);
      });
      await _load(preserveError: true);
    } on HireGatewayException catch (e) {
      if (!mounted) return;
      setState(() {
        _paying = false;
        _payError = true;
        _error = e is HireApprovalWindowTooShort
            ? context.l10n.hireApprovalWindowTooShort
            : e.message;
      });
      await _load(preserveError: true);
    } on Object {
      if (!mounted) return;
      setState(() {
        _paying = false;
        _payError = true;
        _error = context.l10n.hirePayFailed;
      });
      await _load(preserveError: true);
    }
  }

  Future<void> _copyResult(String result) async {
    await widget.copyText(result);
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(const SnackBar(content: Text('Result copied')));
  }

  @override
  Widget build(BuildContext context) {
    final hire = _hire;
    final error = _error;
    final Widget body = switch (_status) {
      _Status.notFound => EmptyState(
        key: const ValueKey('hire-detail-not-found'),
        icon: Icons.receipt_long_outlined,
        title: 'Hire not found',
        message:
            'No hire with this id belongs to the connected wallet. The link '
            'may be wrong, or the hire was made with another account.',
        actionLabel: 'Back to Marketplace',
        onAction: _back,
      ),
      _Status.needsWallet => EmptyState(
        key: const ValueKey('hire-detail-connect'),
        icon: Icons.account_balance_wallet_outlined,
        title: 'Connect your wallet',
        message: 'Only the wallet that paid for this hire can see it.',
        actionLabel: 'Connect wallet',
        onAction: () => unawaited(_connect()),
      ),
      _Status.needsSignIn => Column(
        key: const ValueKey('hire-detail-sign-in'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EmptyState(
            icon: Icons.lock_outline_rounded,
            title: 'Sign in to see this hire',
            message:
                'Your wallet signs a sign-in message. It only proves the '
                'account is yours and moves no funds.',
            actionLabel: _busy ? 'Signing in…' : 'Sign in with wallet',
            onAction: _busy ? () {} : () => unawaited(_signIn()),
          ),
          if (error != null)
            Text(
              error,
              textAlign: TextAlign.center,
              style: Puls3Text.bodyMuted.copyWith(color: Puls3Colors.accent),
            ),
          const SizedBox(height: Puls3Spacing.xl),
        ],
      ),
      _Status.error => Column(
        key: const ValueKey('hire-detail-error'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: Puls3Spacing.xl),
          ErrorBanner(
            title: 'Could not load this hire',
            message: error ?? 'The puls3 server did not answer.',
            retrying: _busy,
            onRetry: () => unawaited(_load()),
          ),
          const SizedBox(height: Puls3Spacing.xxl),
        ],
      ),
      _ when hire == null => const Padding(
        key: ValueKey('hire-detail-loading'),
        padding: EdgeInsets.symmetric(vertical: Puls3Spacing.xxl),
        child: Center(child: CircularProgressIndicator()),
      ),
      _ => HireDetailView(
        key: const ValueKey('hire-detail'),
        hire: hire,
        onBackToMarketplace: _back,
        onOpenPayment: hire.paymentTransaction == null
            ? null
            : () => _openPayment(hire),
        onCopyResult: hire.result == null
            ? null
            : () => unawaited(_copyResult(hire.result!)),
        onOpenDecision: hire.decisionTransaction == null
            ? null
            : () => _openDecision(hire),
        onApprove: () => unawaited(_decide(approve: true)),
        onReject: () => unawaited(_decide(approve: false)),
        onClaimRefund: () => unawaited(_claimRefund()),
        onPay: () => unawaited(_pay()),
        rejectReasonController: _reason,
        showApprove: hire.showApproveAt(widget.now()),
        showReject: hire.showRejectAt(widget.now()),
        showClaimRefund: hire.canClaimRefundAt(widget.now()),
        showPay: hire.canPay && !_fundSent && hire.paymentTransaction == null,
        claiming: _claiming,
        paying: _paying,
        deadlinePassed:
            hire.stage == HireStage.submitted &&
            !hire.approvalWindowOpen(widget.now()),
        approving: _approving,
        rejecting: _rejecting,
        onRate: hire.canRate ? () => unawaited(_rate(hire)) : null,
        onOpenFeedback: hire.feedbackTransaction == null
            ? null
            : () => _openFeedback(hire),
        onOpenReceiptUrl: (url) => unawaited(widget.openUrl(Uri.parse(url))),
        ratedScore: _ratedScore,
        isDemo: AppScope.of(context).hireGateway.isDemo,
        banner: error == null
            ? null
            : ErrorBanner(
                key: const ValueKey('hire-detail-stale'),
                title: 'Showing the last known status',
                message: error,
                retrying: _busy,
                onRetry: () => unawaited(_load()),
              ),
      ),
    };
    return SingleChildScrollView(
      child: Column(
        children: [
          ContentWidth(child: body),
          const SiteFooter(),
        ],
      ),
    );
  }
}
