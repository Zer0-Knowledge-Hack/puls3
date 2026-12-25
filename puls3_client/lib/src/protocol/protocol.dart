/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_type_check

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:puls3_client/src/protocol/agent/agent_summary.dart'
    as _i78wn19p;
import 'package:puls3_client/src/protocol/auth/cli_session.dart' as _ioc4diwu;
import 'package:puls3_client/src/protocol/hire/hire_summary.dart' as _i295g4r8;
import 'package:puls3_client/src/protocol/studio/studio_draft.dart'
    as _ixd6q1kd;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'agent/agent_catalog_unavailable.dart' as _it6c3ckv;
import 'agent/agent_summary.dart' as _ipe500bk;
import 'auth/cli_session.dart' as _iu0b4rj2;
import 'auth/cli_session_grant.dart' as _i4vjaol5;
import 'auth/wallet_challenge.dart' as _idvb5xlo;
import 'chain/chain_submission.dart' as _iz6hnyrm;
import 'create_hire_result.dart' as _i4si20vg;
import 'deploy_session.dart' as _i4f19055;
import 'feedback/feedback_eligibility.dart' as _i640bgq8;
import 'greetings/greeting.dart' as _izw8z7ou;
import 'health/backend_health.dart' as _ikpil6ki;
import 'hire.dart' as _ibbrviw7;
import 'hire/agent_cannot_deliver.dart' as _ialkjq09;
import 'hire/agent_unavailable.dart' as _i3db3d86;
import 'hire/hire_configuration_missing.dart' as _izyyjkbb;
import 'hire/hire_ledger_unavailable.dart' as _izuscvxu;
import 'hire/hire_request_invalid.dart' as _i1txwkfs;
import 'hire/hire_summary.dart' as _izumcaty;
import 'hire/hire_view.dart' as _ivruwodq;
import 'hire_detail.dart' as _ipbsq2gs;
import 'hire_receipt_line_view.dart' as _i404ykkm;
import 'hire_terms.dart' as _ij38jwy0;
import 'payment.dart' as _ikmm2vup;
import 'prepared_transaction.dart' as _i83uy5s0;
import 'puls3_api_exception.dart' as _i5rj3edu;
import 'studio/agent_hire_started.dart' as _i3ggywhi;
import 'studio/agent_manifest_draft.dart' as _i1fcn02s;
import 'studio/manifest_model.dart' as _ihtr58tu;
import 'studio/manifest_price.dart' as _iyhnvuqa;
import 'studio/manifest_skill.dart' as _ige837u7;
import 'studio/manifest_subcontract.dart' as _i44dhrk0;
import 'studio/studio_draft.dart' as _iakoztug;
import 'studio/test_run_result.dart' as _if6sgnfl;
import 'studio/tool_float.dart' as _iqb5m14j;
export 'agent/agent_catalog_unavailable.dart';
export 'agent/agent_summary.dart';
export 'auth/cli_session.dart';
export 'auth/cli_session_grant.dart';
export 'auth/wallet_challenge.dart';
export 'chain/chain_submission.dart';
export 'create_hire_result.dart';
export 'deploy_session.dart';
export 'feedback/feedback_eligibility.dart';
export 'greetings/greeting.dart';
export 'health/backend_health.dart';
export 'hire.dart';
export 'hire/agent_cannot_deliver.dart';
export 'hire/agent_unavailable.dart';
export 'hire/hire_configuration_missing.dart';
export 'hire/hire_ledger_unavailable.dart';
export 'hire/hire_request_invalid.dart';
export 'hire/hire_summary.dart';
export 'hire/hire_view.dart';
export 'hire_detail.dart';
export 'hire_receipt_line_view.dart';
export 'hire_terms.dart';
export 'payment.dart';
export 'prepared_transaction.dart';
export 'puls3_api_exception.dart';
export 'studio/agent_hire_started.dart';
export 'studio/agent_manifest_draft.dart';
export 'studio/manifest_model.dart';
export 'studio/manifest_price.dart';
export 'studio/manifest_skill.dart';
export 'studio/manifest_subcontract.dart';
export 'studio/studio_draft.dart';
export 'studio/test_run_result.dart';
export 'studio/tool_float.dart';
export 'client.dart';

class Protocol extends _isc.SerializationManager
    implements _isc.ProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _isc.ProtocolDeserialization get deserializationMetadata =>
      _isc.ProtocolDeserialization.cached(
        this,
        types: const [
          _isc.getType<_it6c3ckv.AgentCatalogUnavailable>,
          _isc.getType<_ipe500bk.AgentSummary>,
          _isc.getType<_iu0b4rj2.CliSession>,
          _isc.getType<_i4vjaol5.CliSessionGrant>,
          _isc.getType<_idvb5xlo.WalletChallenge>,
          _isc.getType<_iz6hnyrm.ChainSubmission>,
          _isc.getType<_i4si20vg.CreateHireResult>,
          _isc.getType<_i4f19055.DeploySession>,
          _isc.getType<_i640bgq8.FeedbackEligibility>,
          _isc.getType<_izw8z7ou.Greeting>,
          _isc.getType<_ikpil6ki.BackendHealth>,
          _isc.getType<_ibbrviw7.Hire>,
          _isc.getType<_ialkjq09.AgentCannotDeliver>,
          _isc.getType<_i3db3d86.AgentUnavailable>,
          _isc.getType<_izyyjkbb.HireConfigurationMissing>,
          _isc.getType<_izuscvxu.HireLedgerUnavailable>,
          _isc.getType<_i1txwkfs.HireRequestInvalid>,
          _isc.getType<_izumcaty.HireSummary>,
          _isc.getType<_ivruwodq.HireView>,
          _isc.getType<_ipbsq2gs.HireDetail>,
          _isc.getType<_i404ykkm.HireReceiptLine>,
          _isc.getType<_ij38jwy0.HireTerms>,
          _isc.getType<_ikmm2vup.Payment>,
          _isc.getType<_i83uy5s0.PreparedTransaction>,
          _isc.getType<_i5rj3edu.Puls3ApiException>,
          _isc.getType<_i3ggywhi.AgentHireStarted>,
          _isc.getType<_i1fcn02s.AgentManifestDraft>,
          _isc.getType<_ihtr58tu.ManifestModel>,
          _isc.getType<_iyhnvuqa.ManifestPrice>,
          _isc.getType<_ige837u7.ManifestSkill>,
          _isc.getType<_i44dhrk0.ManifestSubcontract>,
          _isc.getType<_iakoztug.StudioDraft>,
          _isc.getType<_if6sgnfl.TestRunResult>,
          _isc.getType<_iqb5m14j.ToolFloat>,
          _isc.getType<_it6c3ckv.AgentCatalogUnavailable?>,
          _isc.getType<_ipe500bk.AgentSummary?>,
          _isc.getType<_iu0b4rj2.CliSession?>,
          _isc.getType<_i4vjaol5.CliSessionGrant?>,
          _isc.getType<_idvb5xlo.WalletChallenge?>,
          _isc.getType<_iz6hnyrm.ChainSubmission?>,
          _isc.getType<_i4si20vg.CreateHireResult?>,
          _isc.getType<_i4f19055.DeploySession?>,
          _isc.getType<_i640bgq8.FeedbackEligibility?>,
          _isc.getType<_izw8z7ou.Greeting?>,
          _isc.getType<_ikpil6ki.BackendHealth?>,
          _isc.getType<_ibbrviw7.Hire?>,
          _isc.getType<_ialkjq09.AgentCannotDeliver?>,
          _isc.getType<_i3db3d86.AgentUnavailable?>,
          _isc.getType<_izyyjkbb.HireConfigurationMissing?>,
          _isc.getType<_izuscvxu.HireLedgerUnavailable?>,
          _isc.getType<_i1txwkfs.HireRequestInvalid?>,
          _isc.getType<_izumcaty.HireSummary?>,
          _isc.getType<_ivruwodq.HireView?>,
          _isc.getType<_ipbsq2gs.HireDetail?>,
          _isc.getType<_i404ykkm.HireReceiptLine?>,
          _isc.getType<_ij38jwy0.HireTerms?>,
          _isc.getType<_ikmm2vup.Payment?>,
          _isc.getType<_i83uy5s0.PreparedTransaction?>,
          _isc.getType<_i5rj3edu.Puls3ApiException?>,
          _isc.getType<_i3ggywhi.AgentHireStarted?>,
          _isc.getType<_i1fcn02s.AgentManifestDraft?>,
          _isc.getType<_ihtr58tu.ManifestModel?>,
          _isc.getType<_iyhnvuqa.ManifestPrice?>,
          _isc.getType<_ige837u7.ManifestSkill?>,
          _isc.getType<_i44dhrk0.ManifestSubcontract?>,
          _isc.getType<_iakoztug.StudioDraft?>,
          _isc.getType<_if6sgnfl.TestRunResult?>,
          _isc.getType<_iqb5m14j.ToolFloat?>,
          _isc.getType<List<String>>,
          _isc.getType<List<_i404ykkm.HireReceiptLine>>,
          _isc.getType<List<_i404ykkm.HireReceiptLine>?>,
          _isc.getType<Map<String, String>>,
          _isc.getType<Map<String, String>?>,
          _isc.getType<List<_ige837u7.ManifestSkill>>,
          _isc.getType<List<_ige837u7.ManifestSkill>?>,
          _isc.getType<List<String>?>,
          _isc.getType<List<_i78wn19p.AgentSummary>>,
          _isc.getType<List<_ioc4diwu.CliSession>>,
          _isc.getType<List<_i295g4r8.HireSummary>>,
          _isc.getType<List<_ixd6q1kd.StudioDraft>>,
        ],
        modules: const [
          _iaic.Protocol.new,
          _iacc.Protocol.new,
        ],
        classNames: const [
          'AgentCatalogUnavailable',
          'AgentSummary',
          'CliSession',
          'CliSessionGrant',
          'WalletChallenge',
          'ChainSubmission',
          'CreateHireResult',
          'DeploySession',
          'FeedbackEligibility',
          'Greeting',
          'BackendHealth',
          'Hire',
          'AgentCannotDeliver',
          'AgentUnavailable',
          'HireConfigurationMissing',
          'HireLedgerUnavailable',
          'HireRequestInvalid',
          'HireSummary',
          'HireView',
          'HireDetail',
          'HireReceiptLine',
          'HireTerms',
          'Payment',
          'PreparedTransaction',
          'Puls3ApiException',
          'AgentHireStarted',
          'AgentManifestDraft',
          'ManifestModel',
          'ManifestPrice',
          'ManifestSkill',
          'ManifestSubcontract',
          'StudioDraft',
          'TestRunResult',
          'ToolFloat',
        ],
      );

  static String? getClassNameFromObjectJson(dynamic data) =>
      _isc.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _isc.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _isc.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _it6c3ckv.AgentCatalogUnavailable) {
      return _it6c3ckv.AgentCatalogUnavailable.fromJson(data) as T;
    }
    if (t == _ipe500bk.AgentSummary) {
      return _ipe500bk.AgentSummary.fromJson(data) as T;
    }
    if (t == _iu0b4rj2.CliSession) {
      return _iu0b4rj2.CliSession.fromJson(data) as T;
    }
    if (t == _i4vjaol5.CliSessionGrant) {
      return _i4vjaol5.CliSessionGrant.fromJson(data) as T;
    }
    if (t == _idvb5xlo.WalletChallenge) {
      return _idvb5xlo.WalletChallenge.fromJson(data) as T;
    }
    if (t == _iz6hnyrm.ChainSubmission) {
      return _iz6hnyrm.ChainSubmission.fromJson(data) as T;
    }
    if (t == _i4si20vg.CreateHireResult) {
      return _i4si20vg.CreateHireResult.fromJson(data) as T;
    }
    if (t == _i4f19055.DeploySession) {
      return _i4f19055.DeploySession.fromJson(data) as T;
    }
    if (t == _i640bgq8.FeedbackEligibility) {
      return _i640bgq8.FeedbackEligibility.fromJson(data) as T;
    }
    if (t == _izw8z7ou.Greeting) {
      return _izw8z7ou.Greeting.fromJson(data) as T;
    }
    if (t == _ikpil6ki.BackendHealth) {
      return _ikpil6ki.BackendHealth.fromJson(data) as T;
    }
    if (t == _ibbrviw7.Hire) {
      return _ibbrviw7.Hire.fromJson(data) as T;
    }
    if (t == _ialkjq09.AgentCannotDeliver) {
      return _ialkjq09.AgentCannotDeliver.fromJson(data) as T;
    }
    if (t == _i3db3d86.AgentUnavailable) {
      return _i3db3d86.AgentUnavailable.fromJson(data) as T;
    }
    if (t == _izyyjkbb.HireConfigurationMissing) {
      return _izyyjkbb.HireConfigurationMissing.fromJson(data) as T;
    }
    if (t == _izuscvxu.HireLedgerUnavailable) {
      return _izuscvxu.HireLedgerUnavailable.fromJson(data) as T;
    }
    if (t == _i1txwkfs.HireRequestInvalid) {
      return _i1txwkfs.HireRequestInvalid.fromJson(data) as T;
    }
    if (t == _izumcaty.HireSummary) {
      return _izumcaty.HireSummary.fromJson(data) as T;
    }
    if (t == _ivruwodq.HireView) {
      return _ivruwodq.HireView.fromJson(data) as T;
    }
    if (t == _ipbsq2gs.HireDetail) {
      return _ipbsq2gs.HireDetail.fromJson(data) as T;
    }
    if (t == _i404ykkm.HireReceiptLine) {
      return _i404ykkm.HireReceiptLine.fromJson(data) as T;
    }
    if (t == _ij38jwy0.HireTerms) {
      return _ij38jwy0.HireTerms.fromJson(data) as T;
    }
    if (t == _ikmm2vup.Payment) {
      return _ikmm2vup.Payment.fromJson(data) as T;
    }
    if (t == _i83uy5s0.PreparedTransaction) {
      return _i83uy5s0.PreparedTransaction.fromJson(data) as T;
    }
    if (t == _i5rj3edu.Puls3ApiException) {
      return _i5rj3edu.Puls3ApiException.fromJson(data) as T;
    }
    if (t == _i3ggywhi.AgentHireStarted) {
      return _i3ggywhi.AgentHireStarted.fromJson(data) as T;
    }
    if (t == _i1fcn02s.AgentManifestDraft) {
      return _i1fcn02s.AgentManifestDraft.fromJson(data) as T;
    }
    if (t == _ihtr58tu.ManifestModel) {
      return _ihtr58tu.ManifestModel.fromJson(data) as T;
    }
    if (t == _iyhnvuqa.ManifestPrice) {
      return _iyhnvuqa.ManifestPrice.fromJson(data) as T;
    }
    if (t == _ige837u7.ManifestSkill) {
      return _ige837u7.ManifestSkill.fromJson(data) as T;
    }
    if (t == _i44dhrk0.ManifestSubcontract) {
      return _i44dhrk0.ManifestSubcontract.fromJson(data) as T;
    }
    if (t == _iakoztug.StudioDraft) {
      return _iakoztug.StudioDraft.fromJson(data) as T;
    }
    if (t == _if6sgnfl.TestRunResult) {
      return _if6sgnfl.TestRunResult.fromJson(data) as T;
    }
    if (t == _iqb5m14j.ToolFloat) {
      return _iqb5m14j.ToolFloat.fromJson(data) as T;
    }
    if (t == _isc.getType<_it6c3ckv.AgentCatalogUnavailable?>()) {
      return (data != null
              ? _it6c3ckv.AgentCatalogUnavailable.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ipe500bk.AgentSummary?>()) {
      return (data != null ? _ipe500bk.AgentSummary.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iu0b4rj2.CliSession?>()) {
      return (data != null ? _iu0b4rj2.CliSession.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i4vjaol5.CliSessionGrant?>()) {
      return (data != null ? _i4vjaol5.CliSessionGrant.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_idvb5xlo.WalletChallenge?>()) {
      return (data != null ? _idvb5xlo.WalletChallenge.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iz6hnyrm.ChainSubmission?>()) {
      return (data != null ? _iz6hnyrm.ChainSubmission.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i4si20vg.CreateHireResult?>()) {
      return (data != null ? _i4si20vg.CreateHireResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i4f19055.DeploySession?>()) {
      return (data != null ? _i4f19055.DeploySession.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i640bgq8.FeedbackEligibility?>()) {
      return (data != null
              ? _i640bgq8.FeedbackEligibility.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_izw8z7ou.Greeting?>()) {
      return (data != null ? _izw8z7ou.Greeting.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ikpil6ki.BackendHealth?>()) {
      return (data != null ? _ikpil6ki.BackendHealth.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ibbrviw7.Hire?>()) {
      return (data != null ? _ibbrviw7.Hire.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ialkjq09.AgentCannotDeliver?>()) {
      return (data != null ? _ialkjq09.AgentCannotDeliver.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i3db3d86.AgentUnavailable?>()) {
      return (data != null ? _i3db3d86.AgentUnavailable.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_izyyjkbb.HireConfigurationMissing?>()) {
      return (data != null
              ? _izyyjkbb.HireConfigurationMissing.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_izuscvxu.HireLedgerUnavailable?>()) {
      return (data != null
              ? _izuscvxu.HireLedgerUnavailable.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i1txwkfs.HireRequestInvalid?>()) {
      return (data != null ? _i1txwkfs.HireRequestInvalid.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_izumcaty.HireSummary?>()) {
      return (data != null ? _izumcaty.HireSummary.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ivruwodq.HireView?>()) {
      return (data != null ? _ivruwodq.HireView.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ipbsq2gs.HireDetail?>()) {
      return (data != null ? _ipbsq2gs.HireDetail.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i404ykkm.HireReceiptLine?>()) {
      return (data != null ? _i404ykkm.HireReceiptLine.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ij38jwy0.HireTerms?>()) {
      return (data != null ? _ij38jwy0.HireTerms.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ikmm2vup.Payment?>()) {
      return (data != null ? _ikmm2vup.Payment.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i83uy5s0.PreparedTransaction?>()) {
      return (data != null
              ? _i83uy5s0.PreparedTransaction.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i5rj3edu.Puls3ApiException?>()) {
      return (data != null ? _i5rj3edu.Puls3ApiException.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i3ggywhi.AgentHireStarted?>()) {
      return (data != null ? _i3ggywhi.AgentHireStarted.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i1fcn02s.AgentManifestDraft?>()) {
      return (data != null ? _i1fcn02s.AgentManifestDraft.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ihtr58tu.ManifestModel?>()) {
      return (data != null ? _ihtr58tu.ManifestModel.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iyhnvuqa.ManifestPrice?>()) {
      return (data != null ? _iyhnvuqa.ManifestPrice.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ige837u7.ManifestSkill?>()) {
      return (data != null ? _ige837u7.ManifestSkill.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i44dhrk0.ManifestSubcontract?>()) {
      return (data != null
              ? _i44dhrk0.ManifestSubcontract.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_iakoztug.StudioDraft?>()) {
      return (data != null ? _iakoztug.StudioDraft.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_if6sgnfl.TestRunResult?>()) {
      return (data != null ? _if6sgnfl.TestRunResult.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iqb5m14j.ToolFloat?>()) {
      return (data != null ? _iqb5m14j.ToolFloat.fromJson(data) : null) as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == List<_i404ykkm.HireReceiptLine>) {
      return (data as List)
              .map((e) => deserialize<_i404ykkm.HireReceiptLine>(e))
              .toList()
          as T;
    }
    if (t == _isc.getType<List<_i404ykkm.HireReceiptLine>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_i404ykkm.HireReceiptLine>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == Map<String, String>) {
      return (data as Map).map(
            (k, v) => MapEntry(deserialize<String>(k), deserialize<String>(v)),
          )
          as T;
    }
    if (t == _isc.getType<Map<String, String>?>()) {
      return (data != null
              ? (data as Map).map(
                  (k, v) =>
                      MapEntry(deserialize<String>(k), deserialize<String>(v)),
                )
              : null)
          as T;
    }
    if (t == List<_ige837u7.ManifestSkill>) {
      return (data as List)
              .map((e) => deserialize<_ige837u7.ManifestSkill>(e))
              .toList()
          as T;
    }
    if (t == _isc.getType<List<_ige837u7.ManifestSkill>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_ige837u7.ManifestSkill>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == _isc.getType<List<String>?>()) {
      return (data != null
              ? (data as List).map((e) => deserialize<String>(e)).toList()
              : null)
          as T;
    }
    if (t == List<_i78wn19p.AgentSummary>) {
      return (data as List)
              .map((e) => deserialize<_i78wn19p.AgentSummary>(e))
              .toList()
          as T;
    }
    if (t == List<_ioc4diwu.CliSession>) {
      return (data as List)
              .map((e) => deserialize<_ioc4diwu.CliSession>(e))
              .toList()
          as T;
    }
    if (t == List<_i295g4r8.HireSummary>) {
      return (data as List)
              .map((e) => deserialize<_i295g4r8.HireSummary>(e))
              .toList()
          as T;
    }
    if (t == List<_ixd6q1kd.StudioDraft>) {
      return (data as List)
              .map((e) => deserialize<_ixd6q1kd.StudioDraft>(e))
              .toList()
          as T;
    }
    final modules = deserializationMetadata.modulesForDeserialization(
      t,
      className: rawDataClassName,
    );
    for (final module in modules) {
      try {
        return module.deserialize<T>(data, t);
      } on _isc.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _it6c3ckv.AgentCatalogUnavailable => 'AgentCatalogUnavailable',
      _ipe500bk.AgentSummary => 'AgentSummary',
      _iu0b4rj2.CliSession => 'CliSession',
      _i4vjaol5.CliSessionGrant => 'CliSessionGrant',
      _idvb5xlo.WalletChallenge => 'WalletChallenge',
      _iz6hnyrm.ChainSubmission => 'ChainSubmission',
      _i4si20vg.CreateHireResult => 'CreateHireResult',
      _i4f19055.DeploySession => 'DeploySession',
      _i640bgq8.FeedbackEligibility => 'FeedbackEligibility',
      _izw8z7ou.Greeting => 'Greeting',
      _ikpil6ki.BackendHealth => 'BackendHealth',
      _ibbrviw7.Hire => 'Hire',
      _ialkjq09.AgentCannotDeliver => 'AgentCannotDeliver',
      _i3db3d86.AgentUnavailable => 'AgentUnavailable',
      _izyyjkbb.HireConfigurationMissing => 'HireConfigurationMissing',
      _izuscvxu.HireLedgerUnavailable => 'HireLedgerUnavailable',
      _i1txwkfs.HireRequestInvalid => 'HireRequestInvalid',
      _izumcaty.HireSummary => 'HireSummary',
      _ivruwodq.HireView => 'HireView',
      _ipbsq2gs.HireDetail => 'HireDetail',
      _i404ykkm.HireReceiptLine => 'HireReceiptLine',
      _ij38jwy0.HireTerms => 'HireTerms',
      _ikmm2vup.Payment => 'Payment',
      _i83uy5s0.PreparedTransaction => 'PreparedTransaction',
      _i5rj3edu.Puls3ApiException => 'Puls3ApiException',
      _i3ggywhi.AgentHireStarted => 'AgentHireStarted',
      _i1fcn02s.AgentManifestDraft => 'AgentManifestDraft',
      _ihtr58tu.ManifestModel => 'ManifestModel',
      _iyhnvuqa.ManifestPrice => 'ManifestPrice',
      _ige837u7.ManifestSkill => 'ManifestSkill',
      _i44dhrk0.ManifestSubcontract => 'ManifestSubcontract',
      _iakoztug.StudioDraft => 'StudioDraft',
      _if6sgnfl.TestRunResult => 'TestRunResult',
      _iqb5m14j.ToolFloat => 'ToolFloat',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst('puls3.', '');
    }

    switch (data) {
      case _it6c3ckv.AgentCatalogUnavailable():
        return 'AgentCatalogUnavailable';
      case _ipe500bk.AgentSummary():
        return 'AgentSummary';
      case _iu0b4rj2.CliSession():
        return 'CliSession';
      case _i4vjaol5.CliSessionGrant():
        return 'CliSessionGrant';
      case _idvb5xlo.WalletChallenge():
        return 'WalletChallenge';
      case _iz6hnyrm.ChainSubmission():
        return 'ChainSubmission';
      case _i4si20vg.CreateHireResult():
        return 'CreateHireResult';
      case _i4f19055.DeploySession():
        return 'DeploySession';
      case _i640bgq8.FeedbackEligibility():
        return 'FeedbackEligibility';
      case _izw8z7ou.Greeting():
        return 'Greeting';
      case _ikpil6ki.BackendHealth():
        return 'BackendHealth';
      case _ibbrviw7.Hire():
        return 'Hire';
      case _ialkjq09.AgentCannotDeliver():
        return 'AgentCannotDeliver';
      case _i3db3d86.AgentUnavailable():
        return 'AgentUnavailable';
      case _izyyjkbb.HireConfigurationMissing():
        return 'HireConfigurationMissing';
      case _izuscvxu.HireLedgerUnavailable():
        return 'HireLedgerUnavailable';
      case _i1txwkfs.HireRequestInvalid():
        return 'HireRequestInvalid';
      case _izumcaty.HireSummary():
        return 'HireSummary';
      case _ivruwodq.HireView():
        return 'HireView';
      case _ipbsq2gs.HireDetail():
        return 'HireDetail';
      case _i404ykkm.HireReceiptLine():
        return 'HireReceiptLine';
      case _ij38jwy0.HireTerms():
        return 'HireTerms';
      case _ikmm2vup.Payment():
        return 'Payment';
      case _i83uy5s0.PreparedTransaction():
        return 'PreparedTransaction';
      case _i5rj3edu.Puls3ApiException():
        return 'Puls3ApiException';
      case _i3ggywhi.AgentHireStarted():
        return 'AgentHireStarted';
      case _i1fcn02s.AgentManifestDraft():
        return 'AgentManifestDraft';
      case _ihtr58tu.ManifestModel():
        return 'ManifestModel';
      case _iyhnvuqa.ManifestPrice():
        return 'ManifestPrice';
      case _ige837u7.ManifestSkill():
        return 'ManifestSkill';
      case _i44dhrk0.ManifestSubcontract():
        return 'ManifestSubcontract';
      case _iakoztug.StudioDraft():
        return 'StudioDraft';
      case _if6sgnfl.TestRunResult():
        return 'TestRunResult';
      case _iqb5m14j.ToolFloat():
        return 'ToolFloat';
    }
    className = _iaic.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _iacc.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'AgentCatalogUnavailable') {
      return deserialize<_it6c3ckv.AgentCatalogUnavailable>(data['data']);
    }
    if (dataClassName == 'AgentSummary') {
      return deserialize<_ipe500bk.AgentSummary>(data['data']);
    }
    if (dataClassName == 'CliSession') {
      return deserialize<_iu0b4rj2.CliSession>(data['data']);
    }
    if (dataClassName == 'CliSessionGrant') {
      return deserialize<_i4vjaol5.CliSessionGrant>(data['data']);
    }
    if (dataClassName == 'WalletChallenge') {
      return deserialize<_idvb5xlo.WalletChallenge>(data['data']);
    }
    if (dataClassName == 'ChainSubmission') {
      return deserialize<_iz6hnyrm.ChainSubmission>(data['data']);
    }
    if (dataClassName == 'CreateHireResult') {
      return deserialize<_i4si20vg.CreateHireResult>(data['data']);
    }
    if (dataClassName == 'DeploySession') {
      return deserialize<_i4f19055.DeploySession>(data['data']);
    }
    if (dataClassName == 'FeedbackEligibility') {
      return deserialize<_i640bgq8.FeedbackEligibility>(data['data']);
    }
    if (dataClassName == 'Greeting') {
      return deserialize<_izw8z7ou.Greeting>(data['data']);
    }
    if (dataClassName == 'BackendHealth') {
      return deserialize<_ikpil6ki.BackendHealth>(data['data']);
    }
    if (dataClassName == 'Hire') {
      return deserialize<_ibbrviw7.Hire>(data['data']);
    }
    if (dataClassName == 'AgentCannotDeliver') {
      return deserialize<_ialkjq09.AgentCannotDeliver>(data['data']);
    }
    if (dataClassName == 'AgentUnavailable') {
      return deserialize<_i3db3d86.AgentUnavailable>(data['data']);
    }
    if (dataClassName == 'HireConfigurationMissing') {
      return deserialize<_izyyjkbb.HireConfigurationMissing>(data['data']);
    }
    if (dataClassName == 'HireLedgerUnavailable') {
      return deserialize<_izuscvxu.HireLedgerUnavailable>(data['data']);
    }
    if (dataClassName == 'HireRequestInvalid') {
      return deserialize<_i1txwkfs.HireRequestInvalid>(data['data']);
    }
    if (dataClassName == 'HireSummary') {
      return deserialize<_izumcaty.HireSummary>(data['data']);
    }
    if (dataClassName == 'HireView') {
      return deserialize<_ivruwodq.HireView>(data['data']);
    }
    if (dataClassName == 'HireDetail') {
      return deserialize<_ipbsq2gs.HireDetail>(data['data']);
    }
    if (dataClassName == 'HireReceiptLine') {
      return deserialize<_i404ykkm.HireReceiptLine>(data['data']);
    }
    if (dataClassName == 'HireTerms') {
      return deserialize<_ij38jwy0.HireTerms>(data['data']);
    }
    if (dataClassName == 'Payment') {
      return deserialize<_ikmm2vup.Payment>(data['data']);
    }
    if (dataClassName == 'PreparedTransaction') {
      return deserialize<_i83uy5s0.PreparedTransaction>(data['data']);
    }
    if (dataClassName == 'Puls3ApiException') {
      return deserialize<_i5rj3edu.Puls3ApiException>(data['data']);
    }
    if (dataClassName == 'AgentHireStarted') {
      return deserialize<_i3ggywhi.AgentHireStarted>(data['data']);
    }
    if (dataClassName == 'AgentManifestDraft') {
      return deserialize<_i1fcn02s.AgentManifestDraft>(data['data']);
    }
    if (dataClassName == 'ManifestModel') {
      return deserialize<_ihtr58tu.ManifestModel>(data['data']);
    }
    if (dataClassName == 'ManifestPrice') {
      return deserialize<_iyhnvuqa.ManifestPrice>(data['data']);
    }
    if (dataClassName == 'ManifestSkill') {
      return deserialize<_ige837u7.ManifestSkill>(data['data']);
    }
    if (dataClassName == 'ManifestSubcontract') {
      return deserialize<_i44dhrk0.ManifestSubcontract>(data['data']);
    }
    if (dataClassName == 'StudioDraft') {
      return deserialize<_iakoztug.StudioDraft>(data['data']);
    }
    if (dataClassName == 'TestRunResult') {
      return deserialize<_if6sgnfl.TestRunResult>(data['data']);
    }
    if (dataClassName == 'ToolFloat') {
      return deserialize<_iqb5m14j.ToolFloat>(data['data']);
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      return _iaic.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacc.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _iaic.Protocol().registerHostProtocol('puls3', this);
    _iacc.Protocol().registerHostProtocol('puls3', this);
  }

  @override
  String getModuleName() => 'puls3';

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    try {
      return _iaic.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacc.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
