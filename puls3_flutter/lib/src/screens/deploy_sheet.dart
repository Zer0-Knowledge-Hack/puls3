import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../deploy/deploy_flow.dart';
import '../deploy/deploy_flow_controller.dart';
import '../domain/agent.dart';
import '../domain/agent_draft.dart';
import '../state/app_scope.dart';
import '../theme/breakpoints.dart';
import '../theme/puls3_theme.dart';

/// Opens the deploy flow for [draft] in a bottom sheet. It is not
/// dismissible by tapping outside or dragging: [DeployFlow] decides when
/// leaving is safe. [onLive] also runs when the agent goes live, for the
/// Studio to record the deploy on its draft.
Future<void> showDeploySheet(
  BuildContext context,
  AgentDraft draft, {
  ValueChanged<DeployResult>? onLive,
}) {
  return showModalBottomSheet<void>(
    context: context,
    // Above the whole app, so the phone's bottom navigation bar does not
    // cover the end of the sheet.
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Puls3Colors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(Puls3Radius.lg),
      ),
    ),
    builder: (_) => DeploySheet(draft: draft, onLive: onLive),
  );
}

/// Hosts [DeployFlow] for the Studio and publishes the agent to the catalog
/// when it goes live.
class DeploySheet extends StatelessWidget {
  const DeploySheet({super.key, required this.draft, this.onLive});

  final AgentDraft draft;
  final ValueChanged<DeployResult>? onLive;

  void _publish(BuildContext context, DeployResult result) {
    onLive?.call(result);
    // A demo deploy created nothing: never list it as a real agent.
    if (result.isDemo) return;
    final catalog = AppScope.of(context).catalog;
    final previous = catalog.byId(_catalogId(result));
    catalog.publish(
      Agent(
        id: _catalogId(result),
        registryId: result.agentId,
        // An update does not change what the registry says about the agent
        // yet (#684): clients still see and pay what it was published with.
        name: previous?.name ?? draft.name,
        description: previous?.description ?? draft.description,
        skills: previous?.skills ?? draft.skills,
        priceUsdcStroops: previous?.priceUsdcStroops ?? draft.priceUsdcStroops,
        // A new version keeps the agent's ratings. A new agent has none yet:
        // RatingBadge hides a 0.0 rating.
        rating: previous?.rating ?? 0.0,
        paidHireCount: previous?.paidHireCount,
        stellarAddress: result.agentWallet,
        model: previous?.model ?? draft.model,
      ),
    );
  }

  /// The catalog id of the deployed agent: `studio-<draftId>` for a saved
  /// draft, as the server catalog lists it; the registry id otherwise.
  String _catalogId(DeployResult result) {
    final draftId = draft.draftId;
    return draftId == null ? '${result.agentId}' : studioCatalogId(draftId);
  }

  void _close(BuildContext context, {String? goTo}) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    if (goTo != null) router.go(goTo);
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final narrow =
        MediaQuery.sizeOf(context).width < Puls3Breakpoints.narrowGutter;
    final gutter = narrow ? Puls3Spacing.md : Puls3Spacing.lg;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, gutter),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: DeployFlow(
            draft: draft,
            gateway: scope.deployGateway,
            wallet: scope.wallet,
            onLive: (result) => _publish(context, result),
            onViewAgent: (result) =>
                _close(context, goTo: '/agent/${_catalogId(result)}'),
            onClose: () => _close(context),
          ),
        ),
      ),
    );
  }
}
