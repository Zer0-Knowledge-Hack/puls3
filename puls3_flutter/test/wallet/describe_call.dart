import 'package:puls3_flutter/src/wallet/expected_call.dart';

/// A comparable text of [call], to assert what a screen expects to sign.
String describeCall(ExpectedCall call) => switch (call) {
  DemoCall() => 'demo',
  CreateJobCall(:final agentId, :final priceUsdcStroops) =>
    'createJob agent=$agentId price=$priceUsdcStroops',
  FundCall(
    :final agentId,
    :final priceUsdcStroops,
    :final reserveUsdcStroops,
  ) =>
    'fund agent=$agentId price=$priceUsdcStroops reserve=$reserveUsdcStroops',
  CompleteJobCall(:final agentId, :final priceUsdcStroops) =>
    'complete agent=$agentId price=$priceUsdcStroops',
  RejectJobCall(:final agentId, :final priceUsdcStroops, :final reason) =>
    'reject agent=$agentId price=$priceUsdcStroops reason=$reason',
  ClaimRefundCall() => 'claimRefund',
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
