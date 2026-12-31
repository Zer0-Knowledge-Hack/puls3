import 'package:puls3_flutter/src/wallet/expected_call.dart';

/// A comparable text of [call], to assert what a screen expects to sign.
String describeCall(ExpectedCall call) => switch (call) {
  DemoCall() => 'demo',
  CreateJobCall(:final agentId, :final priceUsdcStroops) =>
    'createJob agent=$agentId price=$priceUsdcStroops',
  FundCall(
    :final jobId,
    :final agentId,
    :final priceUsdcStroops,
    :final reserveUsdcStroops,
  ) =>
    'fund job=$jobId agent=$agentId price=$priceUsdcStroops reserve=$reserveUsdcStroops',
  CompleteJobCall(
    :final jobId,
    :final agentId,
    :final priceUsdcStroops,
    :final result,
  ) =>
    'complete job=$jobId agent=$agentId price=$priceUsdcStroops result=$result',
  RejectJobCall(
    :final jobId,
    :final agentId,
    :final priceUsdcStroops,
    :final result,
    :final reason,
  ) =>
    'reject job=$jobId agent=$agentId price=$priceUsdcStroops result=$result '
        'reason=$reason',
  ClaimRefundCall(:final jobId) => 'claimRefund job=$jobId',
  GiveFeedbackCall(:final agentId, :final score) =>
    'feedback agent=$agentId score=$score',
  RegisterAgentCall(
    :final catalogId,
    :final name,
    :final skillIds,
    :final modelId,
    :final priceUsdcStroops,
  ) =>
    'register $catalogId $name $skillIds $modelId price=$priceUsdcStroops',
  UpdateAgentCall(:final agentId, :final catalogId, :final step) =>
    'update $catalogId agent=$agentId ${step.name}',
};
