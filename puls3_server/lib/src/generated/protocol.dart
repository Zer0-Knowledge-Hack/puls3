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
import 'package:puls3_server/src/generated/agent/agent_summary.dart'
    as _ih3rdrku;
import 'package:puls3_server/src/generated/auth/cli_session.dart' as _i0cajwtn;
import 'package:puls3_server/src/generated/hire/hire_summary.dart' as _iyt3gzh8;
import 'package:puls3_server/src/generated/studio/studio_draft.dart'
    as _i3089e9p;
import 'package:serverpod/protocol.dart' as _isp;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
import 'agent/agent_catalog_unavailable.dart' as _it6c3ckv;
import 'agent/agent_page_revision.dart' as _i1m0cc07;
import 'agent/agent_record.dart' as _ia7sdlqn;
import 'agent/agent_summary.dart' as _ipe500bk;
import 'agent/agent_wallet.dart' as _ickya0iq;
import 'agent/catalog_index_state.dart' as _ixu8n9dt;
import 'auth/cli_session.dart' as _iu0b4rj2;
import 'auth/cli_session_grant.dart' as _i4vjaol5;
import 'auth/cli_session_label.dart' as _i00emql3;
import 'auth/wallet_account.dart' as _izqstcym;
import 'auth/wallet_challenge.dart' as _idvb5xlo;
import 'auth/wallet_challenge_record.dart' as _i1hfx2wv;
import 'chain/chain_submission.dart' as _iz6hnyrm;
import 'create_hire_result.dart' as _i4si20vg;
import 'deploy_session.dart' as _i4f19055;
import 'feedback/feedback_eligibility.dart' as _i640bgq8;
import 'greetings/greeting.dart' as _izw8z7ou;
import 'health/backend_health.dart' as _ikpil6ki;
import 'hire.dart' as _ibbrviw7;
import 'hire/agent_cannot_deliver.dart' as _ialkjq09;
import 'hire/agent_unavailable.dart' as _i3db3d86;
import 'hire/escrow_preparation.dart' as _ir9uo1i9;
import 'hire/hire.dart' as _ikb6z54u;
import 'hire/hire_configuration_missing.dart' as _izyyjkbb;
import 'hire/hire_ledger_unavailable.dart' as _izuscvxu;
import 'hire/hire_payment.dart' as _i7gyvijy;
import 'hire/hire_receipt_line.dart' as _iuo7hy2q;
import 'hire/hire_request_invalid.dart' as _i1txwkfs;
import 'hire/hire_summary.dart' as _izumcaty;
import 'hire/hire_view.dart' as _ivruwodq;
import 'hire_detail.dart' as _ipbsq2gs;
import 'hire_receipt_line_view.dart' as _i404ykkm;
import 'hire_terms.dart' as _ij38jwy0;
import 'ledger/terminal_job_fact.dart' as _itxj7opn;
import 'payment.dart' as _ikmm2vup;
import 'payment/tool_spend_record.dart' as _icpipsz4;
import 'prepared_transaction.dart' as _i83uy5s0;
import 'puls3_api_exception.dart' as _i5rj3edu;
import 'runtime/hire_run.dart' as _iw9spjs5;
import 'studio/agent_hire_started.dart' as _i3ggywhi;
import 'studio/agent_manifest_draft.dart' as _i1fcn02s;
import 'studio/builder_credential_record.dart' as _i4wr3q5v;
import 'studio/manifest_model.dart' as _ihtr58tu;
import 'studio/manifest_price.dart' as _iyhnvuqa;
import 'studio/manifest_skill.dart' as _ige837u7;
import 'studio/manifest_subcontract.dart' as _i44dhrk0;
import 'studio/studio_agent_version_record.dart' as _irxkujl5;
import 'studio/studio_deploy_record.dart' as _ie0z856o;
import 'studio/studio_draft.dart' as _iakoztug;
import 'studio/studio_draft_record.dart' as _iofpgncb;
import 'studio/test_run_result.dart' as _if6sgnfl;
import 'studio/test_run_usage.dart' as _ilhuvyc7;
import 'studio/tool_float.dart' as _iqb5m14j;
export 'agent/agent_catalog_unavailable.dart';
export 'agent/agent_page_revision.dart';
export 'agent/agent_record.dart';
export 'agent/agent_summary.dart';
export 'agent/agent_wallet.dart';
export 'agent/catalog_index_state.dart';
export 'auth/cli_session.dart';
export 'auth/cli_session_grant.dart';
export 'auth/cli_session_label.dart';
export 'auth/wallet_account.dart';
export 'auth/wallet_challenge.dart';
export 'auth/wallet_challenge_record.dart';
export 'chain/chain_submission.dart';
export 'create_hire_result.dart';
export 'deploy_session.dart';
export 'feedback/feedback_eligibility.dart';
export 'greetings/greeting.dart';
export 'health/backend_health.dart';
export 'hire.dart';
export 'hire/agent_cannot_deliver.dart';
export 'hire/agent_unavailable.dart';
export 'hire/escrow_preparation.dart';
export 'hire/hire.dart';
export 'hire/hire_configuration_missing.dart';
export 'hire/hire_ledger_unavailable.dart';
export 'hire/hire_payment.dart';
export 'hire/hire_receipt_line.dart';
export 'hire/hire_request_invalid.dart';
export 'hire/hire_summary.dart';
export 'hire/hire_view.dart';
export 'hire_detail.dart';
export 'hire_receipt_line_view.dart';
export 'hire_terms.dart';
export 'ledger/terminal_job_fact.dart';
export 'payment.dart';
export 'payment/tool_spend_record.dart';
export 'prepared_transaction.dart';
export 'puls3_api_exception.dart';
export 'runtime/hire_run.dart';
export 'studio/agent_hire_started.dart';
export 'studio/agent_manifest_draft.dart';
export 'studio/builder_credential_record.dart';
export 'studio/manifest_model.dart';
export 'studio/manifest_price.dart';
export 'studio/manifest_skill.dart';
export 'studio/manifest_subcontract.dart';
export 'studio/studio_agent_version_record.dart';
export 'studio/studio_deploy_record.dart';
export 'studio/studio_draft.dart';
export 'studio/studio_draft_record.dart';
export 'studio/test_run_result.dart';
export 'studio/test_run_usage.dart';
export 'studio/tool_float.dart';

class Protocol extends _is.DatabaseSerializationManager
    implements _is.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _is.ProtocolDeserialization get deserializationMetadata =>
      _is.ProtocolDeserialization.cached(
        this,
        types: const [
          _is.getType<_it6c3ckv.AgentCatalogUnavailable>,
          _is.getType<_i1m0cc07.AgentPageRevisionRecord>,
          _is.getType<_ia7sdlqn.AgentRecord>,
          _is.getType<_ipe500bk.AgentSummary>,
          _is.getType<_ickya0iq.AgentWallet>,
          _is.getType<_ixu8n9dt.CatalogIndexState>,
          _is.getType<_iu0b4rj2.CliSession>,
          _is.getType<_i4vjaol5.CliSessionGrant>,
          _is.getType<_i00emql3.CliSessionLabel>,
          _is.getType<_izqstcym.WalletAccount>,
          _is.getType<_idvb5xlo.WalletChallenge>,
          _is.getType<_i1hfx2wv.WalletChallengeRecord>,
          _is.getType<_iz6hnyrm.ChainSubmission>,
          _is.getType<_i4si20vg.CreateHireResult>,
          _is.getType<_i4f19055.DeploySession>,
          _is.getType<_i640bgq8.FeedbackEligibility>,
          _is.getType<_izw8z7ou.Greeting>,
          _is.getType<_ikpil6ki.BackendHealth>,
          _is.getType<_ibbrviw7.Hire>,
          _is.getType<_ialkjq09.AgentCannotDeliver>,
          _is.getType<_i3db3d86.AgentUnavailable>,
          _is.getType<_ir9uo1i9.EscrowPreparation>,
          _is.getType<_ikb6z54u.HireRecord>,
          _is.getType<_izyyjkbb.HireConfigurationMissing>,
          _is.getType<_izuscvxu.HireLedgerUnavailable>,
          _is.getType<_i7gyvijy.HirePaymentRecord>,
          _is.getType<_iuo7hy2q.HireReceiptLineRecord>,
          _is.getType<_i1txwkfs.HireRequestInvalid>,
          _is.getType<_izumcaty.HireSummary>,
          _is.getType<_ivruwodq.HireView>,
          _is.getType<_ipbsq2gs.HireDetail>,
          _is.getType<_i404ykkm.HireReceiptLine>,
          _is.getType<_ij38jwy0.HireTerms>,
          _is.getType<_itxj7opn.TerminalJobFact>,
          _is.getType<_ikmm2vup.Payment>,
          _is.getType<_icpipsz4.ToolSpendRecord>,
          _is.getType<_i83uy5s0.PreparedTransaction>,
          _is.getType<_i5rj3edu.Puls3ApiException>,
          _is.getType<_iw9spjs5.HireRunRecord>,
          _is.getType<_i3ggywhi.AgentHireStarted>,
          _is.getType<_i1fcn02s.AgentManifestDraft>,
          _is.getType<_i4wr3q5v.BuilderCredentialRecord>,
          _is.getType<_ihtr58tu.ManifestModel>,
          _is.getType<_iyhnvuqa.ManifestPrice>,
          _is.getType<_ige837u7.ManifestSkill>,
          _is.getType<_i44dhrk0.ManifestSubcontract>,
          _is.getType<_irxkujl5.StudioAgentVersionRecord>,
          _is.getType<_ie0z856o.StudioDeployRecord>,
          _is.getType<_iakoztug.StudioDraft>,
          _is.getType<_iofpgncb.StudioDraftRecord>,
          _is.getType<_if6sgnfl.TestRunResult>,
          _is.getType<_ilhuvyc7.TestRunUsageRecord>,
          _is.getType<_iqb5m14j.ToolFloat>,
          _is.getType<_it6c3ckv.AgentCatalogUnavailable?>,
          _is.getType<_i1m0cc07.AgentPageRevisionRecord?>,
          _is.getType<_ia7sdlqn.AgentRecord?>,
          _is.getType<_ipe500bk.AgentSummary?>,
          _is.getType<_ickya0iq.AgentWallet?>,
          _is.getType<_ixu8n9dt.CatalogIndexState?>,
          _is.getType<_iu0b4rj2.CliSession?>,
          _is.getType<_i4vjaol5.CliSessionGrant?>,
          _is.getType<_i00emql3.CliSessionLabel?>,
          _is.getType<_izqstcym.WalletAccount?>,
          _is.getType<_idvb5xlo.WalletChallenge?>,
          _is.getType<_i1hfx2wv.WalletChallengeRecord?>,
          _is.getType<_iz6hnyrm.ChainSubmission?>,
          _is.getType<_i4si20vg.CreateHireResult?>,
          _is.getType<_i4f19055.DeploySession?>,
          _is.getType<_i640bgq8.FeedbackEligibility?>,
          _is.getType<_izw8z7ou.Greeting?>,
          _is.getType<_ikpil6ki.BackendHealth?>,
          _is.getType<_ibbrviw7.Hire?>,
          _is.getType<_ialkjq09.AgentCannotDeliver?>,
          _is.getType<_i3db3d86.AgentUnavailable?>,
          _is.getType<_ir9uo1i9.EscrowPreparation?>,
          _is.getType<_ikb6z54u.HireRecord?>,
          _is.getType<_izyyjkbb.HireConfigurationMissing?>,
          _is.getType<_izuscvxu.HireLedgerUnavailable?>,
          _is.getType<_i7gyvijy.HirePaymentRecord?>,
          _is.getType<_iuo7hy2q.HireReceiptLineRecord?>,
          _is.getType<_i1txwkfs.HireRequestInvalid?>,
          _is.getType<_izumcaty.HireSummary?>,
          _is.getType<_ivruwodq.HireView?>,
          _is.getType<_ipbsq2gs.HireDetail?>,
          _is.getType<_i404ykkm.HireReceiptLine?>,
          _is.getType<_ij38jwy0.HireTerms?>,
          _is.getType<_itxj7opn.TerminalJobFact?>,
          _is.getType<_ikmm2vup.Payment?>,
          _is.getType<_icpipsz4.ToolSpendRecord?>,
          _is.getType<_i83uy5s0.PreparedTransaction?>,
          _is.getType<_i5rj3edu.Puls3ApiException?>,
          _is.getType<_iw9spjs5.HireRunRecord?>,
          _is.getType<_i3ggywhi.AgentHireStarted?>,
          _is.getType<_i1fcn02s.AgentManifestDraft?>,
          _is.getType<_i4wr3q5v.BuilderCredentialRecord?>,
          _is.getType<_ihtr58tu.ManifestModel?>,
          _is.getType<_iyhnvuqa.ManifestPrice?>,
          _is.getType<_ige837u7.ManifestSkill?>,
          _is.getType<_i44dhrk0.ManifestSubcontract?>,
          _is.getType<_irxkujl5.StudioAgentVersionRecord?>,
          _is.getType<_ie0z856o.StudioDeployRecord?>,
          _is.getType<_iakoztug.StudioDraft?>,
          _is.getType<_iofpgncb.StudioDraftRecord?>,
          _is.getType<_if6sgnfl.TestRunResult?>,
          _is.getType<_ilhuvyc7.TestRunUsageRecord?>,
          _is.getType<_iqb5m14j.ToolFloat?>,
          _is.getType<List<String>>,
          _is.getType<List<_i404ykkm.HireReceiptLine>>,
          _is.getType<List<_i404ykkm.HireReceiptLine>?>,
          _is.getType<Map<String, String>>,
          _is.getType<Map<String, String>?>,
          _is.getType<List<_ige837u7.ManifestSkill>>,
          _is.getType<List<_ige837u7.ManifestSkill>?>,
          _is.getType<List<String>?>,
          _is.getType<List<_ih3rdrku.AgentSummary>>,
          _is.getType<List<_i0cajwtn.CliSession>>,
          _is.getType<List<_iyt3gzh8.HireSummary>>,
          _is.getType<List<_i3089e9p.StudioDraft>>,
        ],
        modules: const [
          _iais.Protocol.new,
          _iacs.Protocol.new,
          _isp.Protocol.new,
        ],
        classNames: const [
          'AgentCatalogUnavailable',
          'AgentPageRevisionRecord',
          'AgentRecord',
          'AgentSummary',
          'AgentWallet',
          'CatalogIndexState',
          'CliSession',
          'CliSessionGrant',
          'CliSessionLabel',
          'WalletAccount',
          'WalletChallenge',
          'WalletChallengeRecord',
          'ChainSubmission',
          'CreateHireResult',
          'DeploySession',
          'FeedbackEligibility',
          'Greeting',
          'BackendHealth',
          'Hire',
          'AgentCannotDeliver',
          'AgentUnavailable',
          'EscrowPreparation',
          'HireRecord',
          'HireConfigurationMissing',
          'HireLedgerUnavailable',
          'HirePaymentRecord',
          'HireReceiptLineRecord',
          'HireRequestInvalid',
          'HireSummary',
          'HireView',
          'HireDetail',
          'HireReceiptLine',
          'HireTerms',
          'TerminalJobFact',
          'Payment',
          'ToolSpendRecord',
          'PreparedTransaction',
          'Puls3ApiException',
          'HireRunRecord',
          'AgentHireStarted',
          'AgentManifestDraft',
          'BuilderCredentialRecord',
          'ManifestModel',
          'ManifestPrice',
          'ManifestSkill',
          'ManifestSubcontract',
          'StudioAgentVersionRecord',
          'StudioDeployRecord',
          'StudioDraft',
          'StudioDraftRecord',
          'TestRunResult',
          'TestRunUsageRecord',
          'ToolFloat',
        ],
      );

  static List<_isp.TableDefinition> get targetTableDefinitions => [
    ..._ownTableDefinitions,
    ..._iais.Protocol().getOwnTableDefinitions(),
    ..._iacs.Protocol().getOwnTableDefinitions(),
    ..._isp.Protocol.targetTableDefinitions,
  ];

  static List<_isp.TableDefinition> get _ownTableDefinitions => [
    _isp.TableDefinition(
      name: 'agent_page_revision',
      dartName: 'AgentPageRevisionRecord',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'registryAgentId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'owner',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'longDescription',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'exampleInput',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'exampleOutput',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'authorName',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'agent_page_revision_agent_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'registryAgentId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'revision',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'agent_record',
      dartName: 'AgentRecord',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'registryId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'agentId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'description',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'skills',
          columnType: _isp.ColumnType.json,
          isNullable: false,
          dartType: 'List<String>',
        ),
        _isp.ColumnDefinition(
          name: 'priceUsdcStroops',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'wallet',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'model',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'agent_record_registry_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'registryId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'agent_record_agent_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'agentId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'agent_wallet',
      dartName: 'AgentWallet',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'owner',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'address',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'idempotencyKey',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'ciphertext',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'mac',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'keyVersion',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'agentId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'agent_wallet_address_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'address',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'agent_wallet_idempotency_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'idempotencyKey',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'agent_wallet_owner_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'owner',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'builder_credential',
      dartName: 'BuilderCredentialRecord',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'owner',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'provider',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'accountId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'ciphertext',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'nonce',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'mac',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'keyVersion',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'builder_credential_owner_provider_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'owner',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'provider',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'catalog_index_state',
      dartName: 'CatalogIndexState',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'network',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'lastProcessedLedger',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'catalog_index_network_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'network',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'chain_submission',
      dartName: 'ChainSubmission',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'preparationId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'purpose',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'transaction',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'state',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'errorCode',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'explorerUrl',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'hireId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'signedEnvelopeXdr',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'validUntil',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'lastSentAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'sendAttempts',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'lastCheckedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'chain_submission_preparation_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'preparationId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'chain_submission_transaction_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'transaction',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'chain_submission_state_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'state',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'lastCheckedAt',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'chain_submission_hire_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'hireId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'cli_session_label',
      dartName: 'CliSessionLabel',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'refreshTokenId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'label',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'cli_session_label_fk_0',
          columns: ['refreshTokenId'],
          referenceTable: 'serverpod_auth_core_jwt_refresh_token',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'cli_session_label_refresh_token_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'refreshTokenId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'escrow_preparation',
      dartName: 'EscrowPreparation',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'preparationId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'hireId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'purpose',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'signer',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'unsignedEnvelopeXdr',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'transactionHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'sequence',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'validUntil',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'jobExpiredAt',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'rejectReason',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'feedbackScore',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'supersededAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'submittedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'escrow_preparation_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'preparationId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'escrow_preparation_hire_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'hireId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'escrow_preparation_transaction_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'transactionHash',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'hire',
      dartName: 'HireRecord',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'consumer',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'agentId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'price',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'manifestVersion',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'expiredAt',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'requestId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'input',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'jobId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'escrow',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'subcontractReserve',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'allowRelatedParty',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'true',
        ),
        _isp.ColumnDefinition(
          name: 'parentHireId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'hire_consumer_request_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'consumer',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'requestId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'hire_job_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'jobId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'hire_parent_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'parentHireId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'hire_payment',
      dartName: 'HirePaymentRecord',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'hireId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'transactionHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'jobId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'payer',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'payee',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'amount',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'hire_id',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'hireId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'transaction_hash',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'transactionHash',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'job_id',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'jobId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'hire_receipt_line',
      dartName: 'HireReceiptLineRecord',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'parentHireId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'childHireId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'childJobId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'providerAgentId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'providerWallet',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'budget',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'fee',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'payout',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'state',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'deliverableHash',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'createTransaction',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'settleTransaction',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'relatedParty',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'justification',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'hire_receipt_line_parent_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'parentHireId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'hire_receipt_line_child_job_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'childJobId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'hire_run',
      dartName: 'HireRunRecord',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'hireId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'state',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'queuedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'startedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'finishedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'result',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'failureReason',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'attempts',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'notBefore',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'lastError',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'loopState',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'pendingToolCallId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'childHireId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'childRequest',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'modelProvider',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'modelId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'inputTokens',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'outputTokens',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'hire_run_hire_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'hireId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'hire_run_state_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'state',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'studio_agent_version',
      dartName: 'StudioAgentVersionRecord',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'registryAgentId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'version',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'owner',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'manifestJson',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'manifestSalt',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'studio_agent_version_agent_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'registryAgentId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'version',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'studio_deploy',
      dartName: 'StudioDeployRecord',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'draftId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'owner',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'state',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'agentWallet',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'registrationUri',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'manifestJson',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'preparationId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'unsignedEnvelopeXdr',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'authorizationEntryXdr',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'signatureExpirationLedger',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'registrationHash',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'walletTxHash',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'registryAgentId',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'expiresAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
        _isp.ColumnDefinition(
          name: 'failureCode',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'retryFromStep',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'walletAuthJson',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'manifestSalt',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'studio_deploy_draft_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'draftId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'studio_draft',
      dartName: 'StudioDraftRecord',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'owner',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'revision',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'manifestJson',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'deployState',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'liveVersion',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'agentId',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'retryFromStep',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'studio_draft_owner_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'owner',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'terminal_job_fact',
      dartName: 'TerminalJobFact',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'escrow',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'jobId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'client',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'agentId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'state',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'observedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'terminal_job_fact_job_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'escrow',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'jobId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'test_run_usage',
      dartName: 'TestRunUsageRecord',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'draftId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'modelProvider',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'modelId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'inputTokens',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'outputTokens',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'tool_spend',
      dartName: 'ToolSpendRecord',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'agentWallet',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'hireId',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'integrationId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'operationId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'amount',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'status',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'payTo',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'transaction',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'ledgerAtSigning',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'expirationLedger',
          columnType: _isp.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isp.ColumnDefinition(
          name: 'requestHash',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'answered',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'authNonce',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'checkedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'tool_spend_hire_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'hireId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'tool_spend_agent_created_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'agentWallet',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'createdAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'tool_spend_status_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'status',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'checkedAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'tool_spend_transaction_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'transaction',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'wallet_account',
      dartName: 'WalletAccount',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'wallet',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'wallet_account_fk_0',
          columns: ['authUserId'],
          referenceTable: 'serverpod_auth_core_user',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'wallet_account_wallet_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'wallet',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'wallet_account_auth_user_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'wallet_challenge',
      dartName: 'WalletChallengeRecord',
      schema: 'public',
      module: 'puls3',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'challengeId',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'wallet',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'challengeXdr',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'transactionHash',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'expiresAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'consumedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'wallet_challenge_id_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'challengeId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'wallet_challenge_wallet_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'wallet',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
  ];

  static String? getClassNameFromObjectJson(dynamic data) =>
      _is.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _is.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _is.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _it6c3ckv.AgentCatalogUnavailable) {
      return _it6c3ckv.AgentCatalogUnavailable.fromJson(data) as T;
    }
    if (t == _i1m0cc07.AgentPageRevisionRecord) {
      return _i1m0cc07.AgentPageRevisionRecord.fromJson(data) as T;
    }
    if (t == _ia7sdlqn.AgentRecord) {
      return _ia7sdlqn.AgentRecord.fromJson(data) as T;
    }
    if (t == _ipe500bk.AgentSummary) {
      return _ipe500bk.AgentSummary.fromJson(data) as T;
    }
    if (t == _ickya0iq.AgentWallet) {
      return _ickya0iq.AgentWallet.fromJson(data) as T;
    }
    if (t == _ixu8n9dt.CatalogIndexState) {
      return _ixu8n9dt.CatalogIndexState.fromJson(data) as T;
    }
    if (t == _iu0b4rj2.CliSession) {
      return _iu0b4rj2.CliSession.fromJson(data) as T;
    }
    if (t == _i4vjaol5.CliSessionGrant) {
      return _i4vjaol5.CliSessionGrant.fromJson(data) as T;
    }
    if (t == _i00emql3.CliSessionLabel) {
      return _i00emql3.CliSessionLabel.fromJson(data) as T;
    }
    if (t == _izqstcym.WalletAccount) {
      return _izqstcym.WalletAccount.fromJson(data) as T;
    }
    if (t == _idvb5xlo.WalletChallenge) {
      return _idvb5xlo.WalletChallenge.fromJson(data) as T;
    }
    if (t == _i1hfx2wv.WalletChallengeRecord) {
      return _i1hfx2wv.WalletChallengeRecord.fromJson(data) as T;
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
    if (t == _ir9uo1i9.EscrowPreparation) {
      return _ir9uo1i9.EscrowPreparation.fromJson(data) as T;
    }
    if (t == _ikb6z54u.HireRecord) {
      return _ikb6z54u.HireRecord.fromJson(data) as T;
    }
    if (t == _izyyjkbb.HireConfigurationMissing) {
      return _izyyjkbb.HireConfigurationMissing.fromJson(data) as T;
    }
    if (t == _izuscvxu.HireLedgerUnavailable) {
      return _izuscvxu.HireLedgerUnavailable.fromJson(data) as T;
    }
    if (t == _i7gyvijy.HirePaymentRecord) {
      return _i7gyvijy.HirePaymentRecord.fromJson(data) as T;
    }
    if (t == _iuo7hy2q.HireReceiptLineRecord) {
      return _iuo7hy2q.HireReceiptLineRecord.fromJson(data) as T;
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
    if (t == _itxj7opn.TerminalJobFact) {
      return _itxj7opn.TerminalJobFact.fromJson(data) as T;
    }
    if (t == _ikmm2vup.Payment) {
      return _ikmm2vup.Payment.fromJson(data) as T;
    }
    if (t == _icpipsz4.ToolSpendRecord) {
      return _icpipsz4.ToolSpendRecord.fromJson(data) as T;
    }
    if (t == _i83uy5s0.PreparedTransaction) {
      return _i83uy5s0.PreparedTransaction.fromJson(data) as T;
    }
    if (t == _i5rj3edu.Puls3ApiException) {
      return _i5rj3edu.Puls3ApiException.fromJson(data) as T;
    }
    if (t == _iw9spjs5.HireRunRecord) {
      return _iw9spjs5.HireRunRecord.fromJson(data) as T;
    }
    if (t == _i3ggywhi.AgentHireStarted) {
      return _i3ggywhi.AgentHireStarted.fromJson(data) as T;
    }
    if (t == _i1fcn02s.AgentManifestDraft) {
      return _i1fcn02s.AgentManifestDraft.fromJson(data) as T;
    }
    if (t == _i4wr3q5v.BuilderCredentialRecord) {
      return _i4wr3q5v.BuilderCredentialRecord.fromJson(data) as T;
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
    if (t == _irxkujl5.StudioAgentVersionRecord) {
      return _irxkujl5.StudioAgentVersionRecord.fromJson(data) as T;
    }
    if (t == _ie0z856o.StudioDeployRecord) {
      return _ie0z856o.StudioDeployRecord.fromJson(data) as T;
    }
    if (t == _iakoztug.StudioDraft) {
      return _iakoztug.StudioDraft.fromJson(data) as T;
    }
    if (t == _iofpgncb.StudioDraftRecord) {
      return _iofpgncb.StudioDraftRecord.fromJson(data) as T;
    }
    if (t == _if6sgnfl.TestRunResult) {
      return _if6sgnfl.TestRunResult.fromJson(data) as T;
    }
    if (t == _ilhuvyc7.TestRunUsageRecord) {
      return _ilhuvyc7.TestRunUsageRecord.fromJson(data) as T;
    }
    if (t == _iqb5m14j.ToolFloat) {
      return _iqb5m14j.ToolFloat.fromJson(data) as T;
    }
    if (t == _is.getType<_it6c3ckv.AgentCatalogUnavailable?>()) {
      return (data != null
              ? _it6c3ckv.AgentCatalogUnavailable.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i1m0cc07.AgentPageRevisionRecord?>()) {
      return (data != null
              ? _i1m0cc07.AgentPageRevisionRecord.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ia7sdlqn.AgentRecord?>()) {
      return (data != null ? _ia7sdlqn.AgentRecord.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ipe500bk.AgentSummary?>()) {
      return (data != null ? _ipe500bk.AgentSummary.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ickya0iq.AgentWallet?>()) {
      return (data != null ? _ickya0iq.AgentWallet.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ixu8n9dt.CatalogIndexState?>()) {
      return (data != null ? _ixu8n9dt.CatalogIndexState.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iu0b4rj2.CliSession?>()) {
      return (data != null ? _iu0b4rj2.CliSession.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i4vjaol5.CliSessionGrant?>()) {
      return (data != null ? _i4vjaol5.CliSessionGrant.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i00emql3.CliSessionLabel?>()) {
      return (data != null ? _i00emql3.CliSessionLabel.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_izqstcym.WalletAccount?>()) {
      return (data != null ? _izqstcym.WalletAccount.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_idvb5xlo.WalletChallenge?>()) {
      return (data != null ? _idvb5xlo.WalletChallenge.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i1hfx2wv.WalletChallengeRecord?>()) {
      return (data != null
              ? _i1hfx2wv.WalletChallengeRecord.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iz6hnyrm.ChainSubmission?>()) {
      return (data != null ? _iz6hnyrm.ChainSubmission.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i4si20vg.CreateHireResult?>()) {
      return (data != null ? _i4si20vg.CreateHireResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i4f19055.DeploySession?>()) {
      return (data != null ? _i4f19055.DeploySession.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i640bgq8.FeedbackEligibility?>()) {
      return (data != null
              ? _i640bgq8.FeedbackEligibility.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_izw8z7ou.Greeting?>()) {
      return (data != null ? _izw8z7ou.Greeting.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ikpil6ki.BackendHealth?>()) {
      return (data != null ? _ikpil6ki.BackendHealth.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ibbrviw7.Hire?>()) {
      return (data != null ? _ibbrviw7.Hire.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ialkjq09.AgentCannotDeliver?>()) {
      return (data != null ? _ialkjq09.AgentCannotDeliver.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i3db3d86.AgentUnavailable?>()) {
      return (data != null ? _i3db3d86.AgentUnavailable.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ir9uo1i9.EscrowPreparation?>()) {
      return (data != null ? _ir9uo1i9.EscrowPreparation.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ikb6z54u.HireRecord?>()) {
      return (data != null ? _ikb6z54u.HireRecord.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_izyyjkbb.HireConfigurationMissing?>()) {
      return (data != null
              ? _izyyjkbb.HireConfigurationMissing.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_izuscvxu.HireLedgerUnavailable?>()) {
      return (data != null
              ? _izuscvxu.HireLedgerUnavailable.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i7gyvijy.HirePaymentRecord?>()) {
      return (data != null ? _i7gyvijy.HirePaymentRecord.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iuo7hy2q.HireReceiptLineRecord?>()) {
      return (data != null
              ? _iuo7hy2q.HireReceiptLineRecord.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i1txwkfs.HireRequestInvalid?>()) {
      return (data != null ? _i1txwkfs.HireRequestInvalid.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_izumcaty.HireSummary?>()) {
      return (data != null ? _izumcaty.HireSummary.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ivruwodq.HireView?>()) {
      return (data != null ? _ivruwodq.HireView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ipbsq2gs.HireDetail?>()) {
      return (data != null ? _ipbsq2gs.HireDetail.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i404ykkm.HireReceiptLine?>()) {
      return (data != null ? _i404ykkm.HireReceiptLine.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ij38jwy0.HireTerms?>()) {
      return (data != null ? _ij38jwy0.HireTerms.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_itxj7opn.TerminalJobFact?>()) {
      return (data != null ? _itxj7opn.TerminalJobFact.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ikmm2vup.Payment?>()) {
      return (data != null ? _ikmm2vup.Payment.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_icpipsz4.ToolSpendRecord?>()) {
      return (data != null ? _icpipsz4.ToolSpendRecord.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i83uy5s0.PreparedTransaction?>()) {
      return (data != null
              ? _i83uy5s0.PreparedTransaction.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i5rj3edu.Puls3ApiException?>()) {
      return (data != null ? _i5rj3edu.Puls3ApiException.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iw9spjs5.HireRunRecord?>()) {
      return (data != null ? _iw9spjs5.HireRunRecord.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i3ggywhi.AgentHireStarted?>()) {
      return (data != null ? _i3ggywhi.AgentHireStarted.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i1fcn02s.AgentManifestDraft?>()) {
      return (data != null ? _i1fcn02s.AgentManifestDraft.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i4wr3q5v.BuilderCredentialRecord?>()) {
      return (data != null
              ? _i4wr3q5v.BuilderCredentialRecord.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ihtr58tu.ManifestModel?>()) {
      return (data != null ? _ihtr58tu.ManifestModel.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iyhnvuqa.ManifestPrice?>()) {
      return (data != null ? _iyhnvuqa.ManifestPrice.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ige837u7.ManifestSkill?>()) {
      return (data != null ? _ige837u7.ManifestSkill.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_i44dhrk0.ManifestSubcontract?>()) {
      return (data != null
              ? _i44dhrk0.ManifestSubcontract.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_irxkujl5.StudioAgentVersionRecord?>()) {
      return (data != null
              ? _irxkujl5.StudioAgentVersionRecord.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ie0z856o.StudioDeployRecord?>()) {
      return (data != null ? _ie0z856o.StudioDeployRecord.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iakoztug.StudioDraft?>()) {
      return (data != null ? _iakoztug.StudioDraft.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iofpgncb.StudioDraftRecord?>()) {
      return (data != null ? _iofpgncb.StudioDraftRecord.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_if6sgnfl.TestRunResult?>()) {
      return (data != null ? _if6sgnfl.TestRunResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ilhuvyc7.TestRunUsageRecord?>()) {
      return (data != null ? _ilhuvyc7.TestRunUsageRecord.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iqb5m14j.ToolFloat?>()) {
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
    if (t == _is.getType<List<_i404ykkm.HireReceiptLine>?>()) {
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
    if (t == _is.getType<Map<String, String>?>()) {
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
    if (t == _is.getType<List<_ige837u7.ManifestSkill>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_ige837u7.ManifestSkill>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == _is.getType<List<String>?>()) {
      return (data != null
              ? (data as List).map((e) => deserialize<String>(e)).toList()
              : null)
          as T;
    }
    if (t == List<_ih3rdrku.AgentSummary>) {
      return (data as List)
              .map((e) => deserialize<_ih3rdrku.AgentSummary>(e))
              .toList()
          as T;
    }
    if (t == List<_i0cajwtn.CliSession>) {
      return (data as List)
              .map((e) => deserialize<_i0cajwtn.CliSession>(e))
              .toList()
          as T;
    }
    if (t == List<_iyt3gzh8.HireSummary>) {
      return (data as List)
              .map((e) => deserialize<_iyt3gzh8.HireSummary>(e))
              .toList()
          as T;
    }
    if (t == List<_i3089e9p.StudioDraft>) {
      return (data as List)
              .map((e) => deserialize<_i3089e9p.StudioDraft>(e))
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
      } on _is.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _it6c3ckv.AgentCatalogUnavailable => 'AgentCatalogUnavailable',
      _i1m0cc07.AgentPageRevisionRecord => 'AgentPageRevisionRecord',
      _ia7sdlqn.AgentRecord => 'AgentRecord',
      _ipe500bk.AgentSummary => 'AgentSummary',
      _ickya0iq.AgentWallet => 'AgentWallet',
      _ixu8n9dt.CatalogIndexState => 'CatalogIndexState',
      _iu0b4rj2.CliSession => 'CliSession',
      _i4vjaol5.CliSessionGrant => 'CliSessionGrant',
      _i00emql3.CliSessionLabel => 'CliSessionLabel',
      _izqstcym.WalletAccount => 'WalletAccount',
      _idvb5xlo.WalletChallenge => 'WalletChallenge',
      _i1hfx2wv.WalletChallengeRecord => 'WalletChallengeRecord',
      _iz6hnyrm.ChainSubmission => 'ChainSubmission',
      _i4si20vg.CreateHireResult => 'CreateHireResult',
      _i4f19055.DeploySession => 'DeploySession',
      _i640bgq8.FeedbackEligibility => 'FeedbackEligibility',
      _izw8z7ou.Greeting => 'Greeting',
      _ikpil6ki.BackendHealth => 'BackendHealth',
      _ibbrviw7.Hire => 'Hire',
      _ialkjq09.AgentCannotDeliver => 'AgentCannotDeliver',
      _i3db3d86.AgentUnavailable => 'AgentUnavailable',
      _ir9uo1i9.EscrowPreparation => 'EscrowPreparation',
      _ikb6z54u.HireRecord => 'HireRecord',
      _izyyjkbb.HireConfigurationMissing => 'HireConfigurationMissing',
      _izuscvxu.HireLedgerUnavailable => 'HireLedgerUnavailable',
      _i7gyvijy.HirePaymentRecord => 'HirePaymentRecord',
      _iuo7hy2q.HireReceiptLineRecord => 'HireReceiptLineRecord',
      _i1txwkfs.HireRequestInvalid => 'HireRequestInvalid',
      _izumcaty.HireSummary => 'HireSummary',
      _ivruwodq.HireView => 'HireView',
      _ipbsq2gs.HireDetail => 'HireDetail',
      _i404ykkm.HireReceiptLine => 'HireReceiptLine',
      _ij38jwy0.HireTerms => 'HireTerms',
      _itxj7opn.TerminalJobFact => 'TerminalJobFact',
      _ikmm2vup.Payment => 'Payment',
      _icpipsz4.ToolSpendRecord => 'ToolSpendRecord',
      _i83uy5s0.PreparedTransaction => 'PreparedTransaction',
      _i5rj3edu.Puls3ApiException => 'Puls3ApiException',
      _iw9spjs5.HireRunRecord => 'HireRunRecord',
      _i3ggywhi.AgentHireStarted => 'AgentHireStarted',
      _i1fcn02s.AgentManifestDraft => 'AgentManifestDraft',
      _i4wr3q5v.BuilderCredentialRecord => 'BuilderCredentialRecord',
      _ihtr58tu.ManifestModel => 'ManifestModel',
      _iyhnvuqa.ManifestPrice => 'ManifestPrice',
      _ige837u7.ManifestSkill => 'ManifestSkill',
      _i44dhrk0.ManifestSubcontract => 'ManifestSubcontract',
      _irxkujl5.StudioAgentVersionRecord => 'StudioAgentVersionRecord',
      _ie0z856o.StudioDeployRecord => 'StudioDeployRecord',
      _iakoztug.StudioDraft => 'StudioDraft',
      _iofpgncb.StudioDraftRecord => 'StudioDraftRecord',
      _if6sgnfl.TestRunResult => 'TestRunResult',
      _ilhuvyc7.TestRunUsageRecord => 'TestRunUsageRecord',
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
      case _i1m0cc07.AgentPageRevisionRecord():
        return 'AgentPageRevisionRecord';
      case _ia7sdlqn.AgentRecord():
        return 'AgentRecord';
      case _ipe500bk.AgentSummary():
        return 'AgentSummary';
      case _ickya0iq.AgentWallet():
        return 'AgentWallet';
      case _ixu8n9dt.CatalogIndexState():
        return 'CatalogIndexState';
      case _iu0b4rj2.CliSession():
        return 'CliSession';
      case _i4vjaol5.CliSessionGrant():
        return 'CliSessionGrant';
      case _i00emql3.CliSessionLabel():
        return 'CliSessionLabel';
      case _izqstcym.WalletAccount():
        return 'WalletAccount';
      case _idvb5xlo.WalletChallenge():
        return 'WalletChallenge';
      case _i1hfx2wv.WalletChallengeRecord():
        return 'WalletChallengeRecord';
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
      case _ir9uo1i9.EscrowPreparation():
        return 'EscrowPreparation';
      case _ikb6z54u.HireRecord():
        return 'HireRecord';
      case _izyyjkbb.HireConfigurationMissing():
        return 'HireConfigurationMissing';
      case _izuscvxu.HireLedgerUnavailable():
        return 'HireLedgerUnavailable';
      case _i7gyvijy.HirePaymentRecord():
        return 'HirePaymentRecord';
      case _iuo7hy2q.HireReceiptLineRecord():
        return 'HireReceiptLineRecord';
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
      case _itxj7opn.TerminalJobFact():
        return 'TerminalJobFact';
      case _ikmm2vup.Payment():
        return 'Payment';
      case _icpipsz4.ToolSpendRecord():
        return 'ToolSpendRecord';
      case _i83uy5s0.PreparedTransaction():
        return 'PreparedTransaction';
      case _i5rj3edu.Puls3ApiException():
        return 'Puls3ApiException';
      case _iw9spjs5.HireRunRecord():
        return 'HireRunRecord';
      case _i3ggywhi.AgentHireStarted():
        return 'AgentHireStarted';
      case _i1fcn02s.AgentManifestDraft():
        return 'AgentManifestDraft';
      case _i4wr3q5v.BuilderCredentialRecord():
        return 'BuilderCredentialRecord';
      case _ihtr58tu.ManifestModel():
        return 'ManifestModel';
      case _iyhnvuqa.ManifestPrice():
        return 'ManifestPrice';
      case _ige837u7.ManifestSkill():
        return 'ManifestSkill';
      case _i44dhrk0.ManifestSubcontract():
        return 'ManifestSubcontract';
      case _irxkujl5.StudioAgentVersionRecord():
        return 'StudioAgentVersionRecord';
      case _ie0z856o.StudioDeployRecord():
        return 'StudioDeployRecord';
      case _iakoztug.StudioDraft():
        return 'StudioDraft';
      case _iofpgncb.StudioDraftRecord():
        return 'StudioDraftRecord';
      case _if6sgnfl.TestRunResult():
        return 'TestRunResult';
      case _ilhuvyc7.TestRunUsageRecord():
        return 'TestRunUsageRecord';
      case _iqb5m14j.ToolFloat():
        return 'ToolFloat';
    }
    className = _iais.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _iacs.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
    }
    className = _isp.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'serverpod.$className';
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
    if (dataClassName == 'AgentPageRevisionRecord') {
      return deserialize<_i1m0cc07.AgentPageRevisionRecord>(data['data']);
    }
    if (dataClassName == 'AgentRecord') {
      return deserialize<_ia7sdlqn.AgentRecord>(data['data']);
    }
    if (dataClassName == 'AgentSummary') {
      return deserialize<_ipe500bk.AgentSummary>(data['data']);
    }
    if (dataClassName == 'AgentWallet') {
      return deserialize<_ickya0iq.AgentWallet>(data['data']);
    }
    if (dataClassName == 'CatalogIndexState') {
      return deserialize<_ixu8n9dt.CatalogIndexState>(data['data']);
    }
    if (dataClassName == 'CliSession') {
      return deserialize<_iu0b4rj2.CliSession>(data['data']);
    }
    if (dataClassName == 'CliSessionGrant') {
      return deserialize<_i4vjaol5.CliSessionGrant>(data['data']);
    }
    if (dataClassName == 'CliSessionLabel') {
      return deserialize<_i00emql3.CliSessionLabel>(data['data']);
    }
    if (dataClassName == 'WalletAccount') {
      return deserialize<_izqstcym.WalletAccount>(data['data']);
    }
    if (dataClassName == 'WalletChallenge') {
      return deserialize<_idvb5xlo.WalletChallenge>(data['data']);
    }
    if (dataClassName == 'WalletChallengeRecord') {
      return deserialize<_i1hfx2wv.WalletChallengeRecord>(data['data']);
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
    if (dataClassName == 'EscrowPreparation') {
      return deserialize<_ir9uo1i9.EscrowPreparation>(data['data']);
    }
    if (dataClassName == 'HireRecord') {
      return deserialize<_ikb6z54u.HireRecord>(data['data']);
    }
    if (dataClassName == 'HireConfigurationMissing') {
      return deserialize<_izyyjkbb.HireConfigurationMissing>(data['data']);
    }
    if (dataClassName == 'HireLedgerUnavailable') {
      return deserialize<_izuscvxu.HireLedgerUnavailable>(data['data']);
    }
    if (dataClassName == 'HirePaymentRecord') {
      return deserialize<_i7gyvijy.HirePaymentRecord>(data['data']);
    }
    if (dataClassName == 'HireReceiptLineRecord') {
      return deserialize<_iuo7hy2q.HireReceiptLineRecord>(data['data']);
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
    if (dataClassName == 'TerminalJobFact') {
      return deserialize<_itxj7opn.TerminalJobFact>(data['data']);
    }
    if (dataClassName == 'Payment') {
      return deserialize<_ikmm2vup.Payment>(data['data']);
    }
    if (dataClassName == 'ToolSpendRecord') {
      return deserialize<_icpipsz4.ToolSpendRecord>(data['data']);
    }
    if (dataClassName == 'PreparedTransaction') {
      return deserialize<_i83uy5s0.PreparedTransaction>(data['data']);
    }
    if (dataClassName == 'Puls3ApiException') {
      return deserialize<_i5rj3edu.Puls3ApiException>(data['data']);
    }
    if (dataClassName == 'HireRunRecord') {
      return deserialize<_iw9spjs5.HireRunRecord>(data['data']);
    }
    if (dataClassName == 'AgentHireStarted') {
      return deserialize<_i3ggywhi.AgentHireStarted>(data['data']);
    }
    if (dataClassName == 'AgentManifestDraft') {
      return deserialize<_i1fcn02s.AgentManifestDraft>(data['data']);
    }
    if (dataClassName == 'BuilderCredentialRecord') {
      return deserialize<_i4wr3q5v.BuilderCredentialRecord>(data['data']);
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
    if (dataClassName == 'StudioAgentVersionRecord') {
      return deserialize<_irxkujl5.StudioAgentVersionRecord>(data['data']);
    }
    if (dataClassName == 'StudioDeployRecord') {
      return deserialize<_ie0z856o.StudioDeployRecord>(data['data']);
    }
    if (dataClassName == 'StudioDraft') {
      return deserialize<_iakoztug.StudioDraft>(data['data']);
    }
    if (dataClassName == 'StudioDraftRecord') {
      return deserialize<_iofpgncb.StudioDraftRecord>(data['data']);
    }
    if (dataClassName == 'TestRunResult') {
      return deserialize<_if6sgnfl.TestRunResult>(data['data']);
    }
    if (dataClassName == 'TestRunUsageRecord') {
      return deserialize<_ilhuvyc7.TestRunUsageRecord>(data['data']);
    }
    if (dataClassName == 'ToolFloat') {
      return deserialize<_iqb5m14j.ToolFloat>(data['data']);
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      return _iais.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacs.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    if (dataClassName.startsWith('serverpod.')) {
      return _isp.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(10),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _iais.Protocol().registerHostProtocol('puls3', this);
    _iacs.Protocol().registerHostProtocol('puls3', this);
  }

  @override
  _is.Table? getTableForType(Type t) {
    {
      var table = _iais.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _iacs.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _isp.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    switch (t) {
      case _i1m0cc07.AgentPageRevisionRecord:
        return _i1m0cc07.AgentPageRevisionRecord.t;
      case _ia7sdlqn.AgentRecord:
        return _ia7sdlqn.AgentRecord.t;
      case _ickya0iq.AgentWallet:
        return _ickya0iq.AgentWallet.t;
      case _ixu8n9dt.CatalogIndexState:
        return _ixu8n9dt.CatalogIndexState.t;
      case _i00emql3.CliSessionLabel:
        return _i00emql3.CliSessionLabel.t;
      case _izqstcym.WalletAccount:
        return _izqstcym.WalletAccount.t;
      case _i1hfx2wv.WalletChallengeRecord:
        return _i1hfx2wv.WalletChallengeRecord.t;
      case _iz6hnyrm.ChainSubmission:
        return _iz6hnyrm.ChainSubmission.t;
      case _ir9uo1i9.EscrowPreparation:
        return _ir9uo1i9.EscrowPreparation.t;
      case _ikb6z54u.HireRecord:
        return _ikb6z54u.HireRecord.t;
      case _i7gyvijy.HirePaymentRecord:
        return _i7gyvijy.HirePaymentRecord.t;
      case _iuo7hy2q.HireReceiptLineRecord:
        return _iuo7hy2q.HireReceiptLineRecord.t;
      case _itxj7opn.TerminalJobFact:
        return _itxj7opn.TerminalJobFact.t;
      case _icpipsz4.ToolSpendRecord:
        return _icpipsz4.ToolSpendRecord.t;
      case _iw9spjs5.HireRunRecord:
        return _iw9spjs5.HireRunRecord.t;
      case _i4wr3q5v.BuilderCredentialRecord:
        return _i4wr3q5v.BuilderCredentialRecord.t;
      case _irxkujl5.StudioAgentVersionRecord:
        return _irxkujl5.StudioAgentVersionRecord.t;
      case _ie0z856o.StudioDeployRecord:
        return _ie0z856o.StudioDeployRecord.t;
      case _iofpgncb.StudioDraftRecord:
        return _iofpgncb.StudioDraftRecord.t;
      case _ilhuvyc7.TestRunUsageRecord:
        return _ilhuvyc7.TestRunUsageRecord.t;
    }
    return null;
  }

  @override
  List<_isp.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isp.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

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
      return _iais.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacs.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
