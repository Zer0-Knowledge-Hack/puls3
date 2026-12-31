import 'package:flutter/material.dart';

import '../../domain/puls3_network.dart';
import '../../domain/stellar_explorer.dart';
import '../../domain/stellar_format.dart';
import '../../hire/hire_gateway.dart';
import '../../l10n/l10n.dart';
import '../../theme/puls3_theme.dart';
import '../atoms/address_badge.dart';
import '../atoms/price_tag.dart';
import '../atoms/primary_button.dart';
import '../atoms/section_label.dart';
import '../molecules/key_value_row.dart';
import '../molecules/progress_step_row.dart';
import '../molecules/score_picker.dart';
import '../molecules/screen_header.dart';
import 'hire_receipt_view.dart';

/// S06 hire detail (flows F6 and F7): the hire's status, the agent run, the
/// result, the payment link and the rating. Presentational: the container polls the hire and
/// passes it with the callbacks. It never calls the client.
class HireDetailView extends StatelessWidget {
  const HireDetailView({
    super.key,
    required this.hire,
    required this.onBackToMarketplace,
    this.onOpenPayment,
    this.onCopyResult,
    this.onOpenDecision,
    this.onApprove,
    this.onReject,
    this.onClaimRefund,
    this.onPay,
    this.rejectReasonController,
    this.showApprove = false,
    this.showReject = false,
    this.showClaimRefund = false,
    this.showPay = false,
    this.deadlinePassed = false,
    this.approving = false,
    this.rejecting = false,
    this.claiming = false,
    this.paying = false,
    this.onRate,
    this.onOpenFeedback,
    this.onOpenReceiptUrl,
    this.ratedScore,
    this.isDemo = false,
    this.banner,
  });

  final HireProgress hire;
  final VoidCallback onBackToMarketplace;

  /// Opens the `fund` transaction on StellarExpert.
  final VoidCallback? onOpenPayment;

  /// Copies the result.
  final VoidCallback? onCopyResult;

  /// Opens the `complete` or `reject` transaction on StellarExpert.
  final VoidCallback? onOpenDecision;

  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  /// Recovers a `funded` job past `expired_at` with the consumer's signature.
  final VoidCallback? onClaimRefund;

  /// Signs and funds an unpaid hire (`awaitingPayment`) with the consumer's wallet.
  final VoidCallback? onPay;
  final TextEditingController? rejectReasonController;
  final bool showApprove;
  final bool showReject;
  final bool showClaimRefund;
  final bool showPay;
  final bool deadlinePassed;
  final bool approving;
  final bool rejecting;
  final bool claiming;
  final bool paying;

  /// Opens S10. Null hides **Rate** (the hire is not completed, or it is
  /// already rated).
  final VoidCallback? onRate;

  /// Opens the `give_feedback` transaction on StellarExpert.
  final VoidCallback? onOpenFeedback;

  /// Opens an explorer link of a subcontract receipt line (#334).
  final ValueChanged<String>? onOpenReceiptUrl;

  /// The score sent from this screen before the next poll. The server also
  /// returns the stored score (`hire.feedbackScore`), which wins on a reload.
  final int? ratedScore;
  final bool isDemo;

  bool get _acting => approving || rejecting || claiming || paying;

  /// Shown above the steps, for example when a refresh failed.
  final Widget? banner;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final stage = hire.stage;
    final result = hire.result;
    final note = _note(stage, l10n);
    final payment = hire.paymentTransaction;
    final banner = this.banner;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Puls3Spacing.lg),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onBackToMarketplace,
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text('Marketplace'),
          ),
        ),
        const SizedBox(height: Puls3Spacing.sm),
        ScreenHeader(
          title: 'Hire #${hire.hireId}',
          subtitle: hire.agentName,
          trailing: _StatusChip(label: statusLabel(hire, l10n), stage: stage),
        ),
        const SizedBox(height: Puls3Spacing.lg),
        if (banner != null) ...[
          banner,
          const SizedBox(height: Puls3Spacing.md),
        ],
        const SectionLabel('Progress'),
        const SizedBox(height: Puls3Spacing.xs),
        ..._steps(l10n),
        if (note != null) ...[
          const SizedBox(height: Puls3Spacing.sm),
          Text(
            note,
            key: const ValueKey('hire-detail-note'),
            style: Puls3Text.bodyMuted,
          ),
        ],
        if (hire.submitErrorCode != null) ...[
          const SizedBox(height: Puls3Spacing.sm),
          Text(
            hire.submitBlockedReason ?? l10n.hireSubmitBlocked,
            key: const ValueKey('hire-detail-submit-blocked'),
            style: Puls3Text.bodyMuted.copyWith(color: Puls3Colors.accent),
          ),
        ],
        if (!stage.isFinal) ...[
          const SizedBox(height: Puls3Spacing.xs),
          Text(
            'Updates by itself every few seconds.',
            style: Puls3Text.caption.copyWith(color: Puls3Colors.muted),
          ),
        ],
        if (result != null) ...[
          const SizedBox(height: Puls3Spacing.lg),
          Row(
            children: [
              const Expanded(child: SectionLabel('Result')),
              if (onCopyResult != null)
                TextButton.icon(
                  key: const ValueKey('hire-detail-copy'),
                  onPressed: onCopyResult,
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy'),
                ),
            ],
          ),
          const SizedBox(height: Puls3Spacing.xs),
          Container(
            key: const ValueKey('hire-detail-result'),
            constraints: const BoxConstraints(maxHeight: 420),
            padding: const EdgeInsets.all(Puls3Spacing.md),
            decoration: BoxDecoration(
              color: Puls3Colors.surface,
              borderRadius: Puls3Radius.mdAll,
              border: Border.all(color: Puls3Colors.hairline),
            ),
            child: SingleChildScrollView(
              child: SelectableText(result, style: Puls3Text.body),
            ),
          ),
        ],
        const SizedBox(height: Puls3Spacing.lg),
        const SectionLabel('Task'),
        const SizedBox(height: Puls3Spacing.xs),
        Text(hire.input, style: Puls3Text.body),
        const SizedBox(height: Puls3Spacing.lg),
        Container(
          padding: const EdgeInsets.all(Puls3Spacing.md),
          decoration: BoxDecoration(
            color: Puls3Colors.background,
            borderRadius: Puls3Radius.mdAll,
            border: Border.all(color: Puls3Colors.hairline),
          ),
          child: Column(
            children: [
              KeyValueRow(label: 'Agent', value: hire.agentName),
              if (hire.agentRegistryId case final registryId?)
                KeyValueRow(label: 'Registry ID', value: '#$registryId'),
              if (hire.agentWallet case final wallet?)
                KeyValueRow(
                  label: l10n.hireDestination,
                  value: '',
                  valueWidget: AddressBadge(address: wallet),
                ),
              KeyValueRow(
                label: _holdsFunds(stage) ? 'Held in escrow' : 'Price',
                value: '',
                valueWidget: PriceTag(
                  stroops: hire.priceUsdcStroops,
                  perTask: false,
                ),
              ),
              if (hire.subcontractReserveUsdcStroops > 0) ...[
                KeyValueRow(
                  label: l10n.hireSubcontractReserveRow,
                  value: '',
                  valueWidget: PriceTag(
                    stroops: hire.subcontractReserveUsdcStroops,
                    perTask: false,
                  ),
                ),
                KeyValueRow(
                  key: const ValueKey('hire-detail-total'),
                  label: l10n.hireSubcontractTotal,
                  value: '',
                  valueWidget: PriceTag(
                    stroops:
                        hire.priceUsdcStroops +
                        hire.subcontractReserveUsdcStroops,
                    perTask: false,
                  ),
                ),
              ],
              KeyValueRow(
                label: l10n.hireEscrow,
                value: '',
                valueWidget: AddressBadge(
                  icon: Icons.shield_outlined,
                  address:
                      hire.escrowContractAddress ??
                      defaultEscrowContractAddress,
                ),
              ),
              KeyValueRow(label: 'Network', value: activeNetwork.name),
              if (payment != null)
                KeyValueRow(
                  label: 'Payment tx',
                  value: shortenAddress(payment, head: 8, tail: 8),
                  mono: true,
                ),
            ],
          ),
        ),
        if (payment != null && onOpenPayment != null) ...[
          const SizedBox(height: Puls3Spacing.md),
          PrimaryButton(
            label: 'View payment on StellarExpert',
            icon: Icons.open_in_new_rounded,
            variant: PrimaryButtonVariant.outline,
            expand: true,
            onPressed: onOpenPayment,
          ),
        ],
        if (HireReceiptView.shows(
          reserveUsdcStroops: hire.subcontractReserveUsdcStroops,
          lines: hire.receipt,
        )) ...[
          const SizedBox(height: Puls3Spacing.lg),
          HireReceiptView(
            reserveUsdcStroops: hire.subcontractReserveUsdcStroops,
            lines: hire.receipt,
            onOpenUrl: onOpenReceiptUrl,
          ),
        ],
        if (showPay) ...[
          const SizedBox(height: Puls3Spacing.md),
          Text(
            l10n.hirePayNote,
            key: const ValueKey('hire-detail-pay-note'),
            style: Puls3Text.bodyMuted,
          ),
          const SizedBox(height: Puls3Spacing.sm),
          PrimaryButton(
            key: const ValueKey('hire-detail-pay'),
            label: paying ? l10n.hirePaying : l10n.hirePay,
            icon: Icons.account_balance_wallet_outlined,
            expand: true,
            isLoading: paying,
            onPressed: _acting ? null : onPay,
          ),
        ],
        if (showClaimRefund) ...[
          const SizedBox(height: Puls3Spacing.md),
          Text(
            l10n.hireClaimNote,
            key: const ValueKey('hire-detail-claim-note'),
            style: Puls3Text.bodyMuted,
          ),
          const SizedBox(height: Puls3Spacing.sm),
          PrimaryButton(
            key: const ValueKey('hire-detail-claim'),
            label: claiming ? l10n.hireClaimingRefund : l10n.hireClaimRefund,
            icon: Icons.savings_outlined,
            expand: true,
            isLoading: claiming,
            onPressed: _acting ? null : onClaimRefund,
          ),
        ],
        ..._decision(context),
        ..._rating(context),
        const SizedBox(height: Puls3Spacing.xxl),
      ],
    );
  }

  List<Widget> _decision(BuildContext context) {
    final l10n = context.l10n;
    final deadline = hire.approvalDeadline;
    final decision = hire.decisionTransaction;
    return [
      if (isDemo && (showApprove || showReject)) ...[
        const SizedBox(height: Puls3Spacing.md),
        Text(
          l10n.hireDemoDecision,
          key: const ValueKey('hire-detail-demo'),
          style: Puls3Text.bodyMuted,
        ),
      ],
      if (showApprove && deadline != null) ...[
        const SizedBox(height: Puls3Spacing.md),
        Text(
          l10n.hireApprovalDeadline(deadline.toUtc().toIso8601String()),
          key: const ValueKey('hire-detail-deadline'),
          style: Puls3Text.bodyMuted,
        ),
      ],
      if (deadlinePassed) ...[
        const SizedBox(height: Puls3Spacing.md),
        Text(
          l10n.hireDeadlinePassed,
          key: const ValueKey('hire-detail-deadline-passed'),
          style: Puls3Text.bodyMuted,
        ),
      ],
      if (showReject) ...[
        const SizedBox(height: Puls3Spacing.md),
        TextField(
          key: const ValueKey('hire-detail-reject-reason'),
          enabled: !_acting,
          controller: rejectReasonController,
          decoration: InputDecoration(hintText: l10n.hireRejectReasonHint),
          minLines: 1,
          maxLines: 3,
        ),
      ],
      if (showApprove) ...[
        const SizedBox(height: Puls3Spacing.md),
        PrimaryButton(
          key: const ValueKey('hire-detail-approve'),
          label: approving ? l10n.hireApproving : l10n.hireApprove,
          icon: Icons.check_rounded,
          expand: true,
          isLoading: approving,
          onPressed: _acting ? null : onApprove,
        ),
      ],
      if (showReject) ...[
        const SizedBox(height: Puls3Spacing.sm),
        PrimaryButton(
          key: const ValueKey('hire-detail-reject'),
          label: rejecting ? l10n.hireRejecting : l10n.hireRejectRefund,
          icon: Icons.undo_rounded,
          variant: PrimaryButtonVariant.outline,
          expand: true,
          isLoading: rejecting,
          onPressed: _acting ? null : onReject,
        ),
      ],
      if (decision != null && onOpenDecision != null) ...[
        const SizedBox(height: Puls3Spacing.md),
        PrimaryButton(
          key: const ValueKey('hire-detail-decision'),
          label: l10n.hireViewDecisionExplorer,
          icon: Icons.open_in_new_rounded,
          variant: PrimaryButtonVariant.outline,
          expand: true,
          onPressed: onOpenDecision,
        ),
      ],
    ];
  }

  /// F7: **Rate** on a completed hire with no rating, then the rating.
  /// A rating that failed on chain says so: **Rate** again, or, when its
  /// outcome is unknown, why rating is paused.
  List<Widget> _rating(BuildContext context) {
    final l10n = context.l10n;
    final rated = hire.feedbackTransaction != null;
    // The server's stored score survives a reload; the local one only fills
    // the gap until the next getHire.
    final score = hire.feedbackScore ?? ratedScore;
    return [
      if (hire.feedbackFailed) ...[
        const SizedBox(height: Puls3Spacing.lg),
        SectionLabel(l10n.rateSection),
        const SizedBox(height: Puls3Spacing.xs),
        Text(
          hire.feedbackOutcomeUnknown
              ? l10n.rateOutcomeUnknown
              : l10n.rateFailed(hire.feedbackErrorCode ?? 'failed'),
          key: const ValueKey('hire-detail-rating-failed'),
          style: Puls3Text.bodyMuted.copyWith(color: Puls3Colors.accent),
        ),
      ],
      if (rated) ...[
        const SizedBox(height: Puls3Spacing.lg),
        SectionLabel(l10n.rateSection),
        const SizedBox(height: Puls3Spacing.xs),
        if (score != null)
          ScorePicker(
            key: const ValueKey('hire-detail-score'),
            score: score,
            size: 24,
          ),
        Text(
          hire.feedbackPending
              ? l10n.rateConfirming
              : score != null
              ? l10n.rateSaved
              : l10n.rateAlreadyRated,
          key: const ValueKey('hire-detail-rating'),
          style: Puls3Text.bodyMuted,
        ),
        if (onOpenFeedback != null && !isDemo) ...[
          const SizedBox(height: Puls3Spacing.md),
          PrimaryButton(
            key: const ValueKey('hire-detail-feedback'),
            label: l10n.rateViewExplorer,
            icon: Icons.open_in_new_rounded,
            variant: PrimaryButtonVariant.outline,
            expand: true,
            onPressed: onOpenFeedback,
          ),
        ],
      ],
      if (onRate != null) ...[
        const SizedBox(height: Puls3Spacing.md),
        PrimaryButton(
          key: const ValueKey('hire-detail-rate'),
          label: l10n.rateHire,
          icon: Icons.star_outline_rounded,
          expand: true,
          onPressed: onRate,
        ),
      ],
    ];
  }

  /// The status as #10 names it, with the run while the hire is funded.
  static String statusLabel(HireProgress hire, AppLocalizations l10n) =>
      switch (hire.stage) {
        HireStage.awaitingPayment => 'Awaiting payment',
        HireStage.queued => 'Funded · Queued',
        HireStage.running => 'Funded · Running',
        HireStage.recording => l10n.hireStatusRecording,
        HireStage.delivered => 'Funded · Result ready',
        HireStage.runFailed => 'Funded · Run failed',
        HireStage.submitted => 'Submitted',
        HireStage.completed => 'Completed',
        HireStage.rejected => hire.isCancelled ? 'Cancelled' : 'Rejected',
        HireStage.expired => 'Expired',
      };

  static bool _holdsFunds(HireStage stage) => switch (stage) {
    HireStage.queued ||
    HireStage.running ||
    HireStage.recording ||
    HireStage.delivered ||
    HireStage.runFailed ||
    HireStage.submitted => true,
    _ => false,
  };

  List<Widget> _steps(AppLocalizations l10n) {
    final stage = hire.stage;
    final paid = switch (stage) {
      HireStage.awaitingPayment => StepStatus.active,
      HireStage.rejected when hire.isCancelled => StepStatus.pending,
      _ => StepStatus.done,
    };
    final run = switch (stage) {
      HireStage.queued || HireStage.running => StepStatus.active,
      HireStage.recording || HireStage.delivered => StepStatus.done,
      HireStage.runFailed => StepStatus.failed,
      HireStage.submitted || HireStage.completed => StepStatus.done,
      _ => hire.result != null ? StepStatus.done : StepStatus.pending,
    };
    final submitted =
        stage == HireStage.submitted ||
            stage == HireStage.completed ||
            (stage == HireStage.rejected && hire.rejectedFrom == 'submitted')
        ? StepStatus.done
        : StepStatus.pending;
    final approved = stage == HireStage.completed
        ? StepStatus.done
        : StepStatus.pending;
    return [
      ProgressStepRow(
        label: 'Paid into the escrow',
        icon: Icons.shield_outlined,
        status: paid,
        description: 'Waiting for the payment to confirm on Stellar.',
      ),
      ProgressStepRow(
        label: 'Agent run',
        icon: Icons.smart_toy_outlined,
        status: run,
        description: switch (stage) {
          HireStage.queued => 'Queued: the agent starts shortly.',
          HireStage.running => 'The agent is working on your task.',
          HireStage.recording => l10n.hireStepRecording,
          _ => hire.failureReason ?? 'The agent could not finish this task.',
        },
      ),
      ProgressStepRow(
        label: 'Result recorded on Stellar',
        icon: Icons.link_rounded,
        status: submitted,
      ),
      ProgressStepRow(
        label: 'Approved, agent paid',
        icon: Icons.verified_outlined,
        status: approved,
      ),
    ];
  }

  String? _note(HireStage stage, AppLocalizations l10n) => switch (stage) {
    HireStage.recording => l10n.hireNoteRecording,
    HireStage.delivered =>
      'The agent finished. Your USDC stays in the escrow until the result '
          'is recorded on Stellar and approved.',
    HireStage.runFailed => l10n.hireNoteRunFailed,
    HireStage.rejected when hire.isCancelled =>
      'This hire was cancelled before any payment.',
    HireStage.rejected =>
      'This hire was rejected. The escrow returned the USDC to you.',
    HireStage.expired =>
      'This hire expired. Any USDC held by the escrow returned to you.',
    _ => null,
  };
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.stage});

  final String label;
  final HireStage stage;

  @override
  Widget build(BuildContext context) {
    final color = switch (stage) {
      HireStage.completed || HireStage.delivered => Puls3Colors.success,
      HireStage.recording || HireStage.running => Puls3Colors.lavender,
      HireStage.runFailed ||
      HireStage.rejected ||
      HireStage.expired => Puls3Colors.accent,
      _ => Puls3Colors.lavender,
    };
    return Container(
      key: const ValueKey('hire-detail-status'),
      padding: const EdgeInsets.symmetric(
        horizontal: Puls3Spacing.sm,
        vertical: Puls3Spacing.xs,
      ),
      decoration: BoxDecoration(
        borderRadius: Puls3Radius.mdAll,
        border: Border.all(color: color),
      ),
      child: Text(label, style: Puls3Text.caption.copyWith(color: color)),
    );
  }
}
