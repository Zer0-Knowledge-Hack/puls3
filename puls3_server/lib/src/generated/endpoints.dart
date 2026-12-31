/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:puls3_server/src/generated/studio/agent_manifest_draft.dart'
    as _isgb9y1j;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
import '../agent/agent_endpoint.dart' as _i6aufbii;
import '../auth/cli_session_endpoint.dart' as _iyj5kp90;
import '../auth/jwt_refresh_endpoint.dart' as _inwq3ztq;
import '../auth/wallet_auth_endpoint.dart' as _i3i6b0lz;
import '../feedback/feedback_endpoint.dart' as _i3n4p88h;
import '../greetings/greeting_endpoint.dart' as _il624ik7;
import '../health/health_endpoint.dart' as _id9paj9q;
import '../hire/hire_endpoint.dart' as _icdhibuq;
import '../studio/studio_endpoint.dart' as _i442jbsr;

class Endpoints extends _is.EndpointDispatch {
  @override
  void initializeEndpoints(_is.Server server) {
    initializeOwnEndpoints(server);
    modules['serverpod_auth_idp'] = _iais.Endpoints()
      ..initializeOwnEndpoints(server);
    modules['serverpod_auth_core'] = _iacs.Endpoints()
      ..initializeOwnEndpoints(server);
  }

  @override
  void initializeOwnEndpoints(_is.Server server) {
    var endpoints = <String, _is.Endpoint>{
      'agent': _i6aufbii.AgentEndpoint()
        ..initialize(
          server,
          'agent',
          null,
        ),
      'cliSession': _iyj5kp90.CliSessionEndpoint()
        ..initialize(
          server,
          'cliSession',
          null,
        ),
      'jwtRefresh': _inwq3ztq.JwtRefreshEndpoint()
        ..initialize(
          server,
          'jwtRefresh',
          null,
        ),
      'walletAuth': _i3i6b0lz.WalletAuthEndpoint()
        ..initialize(
          server,
          'walletAuth',
          null,
        ),
      'feedback': _i3n4p88h.FeedbackEndpoint()
        ..initialize(
          server,
          'feedback',
          null,
        ),
      'greeting': _il624ik7.GreetingEndpoint()
        ..initialize(
          server,
          'greeting',
          null,
        ),
      'health': _id9paj9q.HealthEndpoint()
        ..initialize(
          server,
          'health',
          null,
        ),
      'hire': _icdhibuq.HireEndpoint()
        ..initialize(
          server,
          'hire',
          null,
        ),
      'studio': _i442jbsr.StudioEndpoint()
        ..initialize(
          server,
          'studio',
          null,
        ),
    };
    connectors['agent'] = _is.EndpointConnector(
      name: 'agent',
      endpoint: endpoints['agent']!,
      methodConnectors: {
        'list': _is.MethodConnector(
          name: 'list',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['agent'] as _i6aufbii.AgentEndpoint).list(session),
        ),
        'get': _is.MethodConnector(
          name: 'get',
          params: {
            'id': _is.ParameterDescription(
              name: 'id',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['agent'] as _i6aufbii.AgentEndpoint).get(
                session,
                params['id'],
              ),
        ),
      },
    );
    connectors['cliSession'] = _is.EndpointConnector(
      name: 'cliSession',
      endpoint: endpoints['cliSession']!,
      methodConnectors: {
        'create': _is.MethodConnector(
          name: 'create',
          params: {
            'label': _is.ParameterDescription(
              name: 'label',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['cliSession'] as _iyj5kp90.CliSessionEndpoint)
                      .create(
                        session,
                        label: params['label'],
                      ),
        ),
        'list': _is.MethodConnector(
          name: 'list',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['cliSession'] as _iyj5kp90.CliSessionEndpoint)
                      .list(session),
        ),
        'revoke': _is.MethodConnector(
          name: 'revoke',
          params: {
            'id': _is.ParameterDescription(
              name: 'id',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['cliSession'] as _iyj5kp90.CliSessionEndpoint)
                      .revoke(
                        session,
                        params['id'],
                      ),
        ),
        'revokeAll': _is.MethodConnector(
          name: 'revokeAll',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['cliSession'] as _iyj5kp90.CliSessionEndpoint)
                      .revokeAll(session),
        ),
      },
    );
    connectors['jwtRefresh'] = _is.EndpointConnector(
      name: 'jwtRefresh',
      endpoint: endpoints['jwtRefresh']!,
      methodConnectors: {
        'refreshAccessToken': _is.MethodConnector(
          name: 'refreshAccessToken',
          params: {
            'refreshToken': _is.ParameterDescription(
              name: 'refreshToken',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['jwtRefresh'] as _inwq3ztq.JwtRefreshEndpoint)
                      .refreshAccessToken(
                        session,
                        refreshToken: params['refreshToken'],
                      ),
        ),
      },
    );
    connectors['walletAuth'] = _is.EndpointConnector(
      name: 'walletAuth',
      endpoint: endpoints['walletAuth']!,
      methodConnectors: {
        'createChallenge': _is.MethodConnector(
          name: 'createChallenge',
          params: {
            'wallet': _is.ParameterDescription(
              name: 'wallet',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['walletAuth'] as _i3i6b0lz.WalletAuthEndpoint)
                      .createChallenge(
                        session,
                        params['wallet'],
                      ),
        ),
        'verifyChallenge': _is.MethodConnector(
          name: 'verifyChallenge',
          params: {
            'challengeId': _is.ParameterDescription(
              name: 'challengeId',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'wallet': _is.ParameterDescription(
              name: 'wallet',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'signedChallengeXdr': _is.ParameterDescription(
              name: 'signedChallengeXdr',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['walletAuth'] as _i3i6b0lz.WalletAuthEndpoint)
                      .verifyChallenge(
                        session,
                        params['challengeId'],
                        params['wallet'],
                        params['signedChallengeXdr'],
                      ),
        ),
      },
    );
    connectors['feedback'] = _is.EndpointConnector(
      name: 'feedback',
      endpoint: endpoints['feedback']!,
      methodConnectors: {
        'getFeedbackEligibility': _is.MethodConnector(
          name: 'getFeedbackEligibility',
          params: {
            'hireId': _is.ParameterDescription(
              name: 'hireId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'client': _is.ParameterDescription(
              name: 'client',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['feedback'] as _i3n4p88h.FeedbackEndpoint)
                  .getFeedbackEligibility(
                    session,
                    params['hireId'],
                    params['client'],
                  ),
        ),
        'prepareFeedback': _is.MethodConnector(
          name: 'prepareFeedback',
          params: {
            'hireId': _is.ParameterDescription(
              name: 'hireId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'score': _is.ParameterDescription(
              name: 'score',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'comment': _is.ParameterDescription(
              name: 'comment',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['feedback'] as _i3n4p88h.FeedbackEndpoint)
                  .prepareFeedback(
                    session,
                    params['hireId'],
                    params['score'],
                    params['comment'],
                  ),
        ),
        'submitFeedback': _is.MethodConnector(
          name: 'submitFeedback',
          params: {
            'hireId': _is.ParameterDescription(
              name: 'hireId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'preparationId': _is.ParameterDescription(
              name: 'preparationId',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'signedTransactionXdr': _is.ParameterDescription(
              name: 'signedTransactionXdr',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['feedback'] as _i3n4p88h.FeedbackEndpoint)
                  .submitFeedback(
                    session,
                    params['hireId'],
                    params['preparationId'],
                    params['signedTransactionXdr'],
                  ),
        ),
      },
    );
    connectors['greeting'] = _is.EndpointConnector(
      name: 'greeting',
      endpoint: endpoints['greeting']!,
      methodConnectors: {
        'hello': _is.MethodConnector(
          name: 'hello',
          params: {
            'name': _is.ParameterDescription(
              name: 'name',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['greeting'] as _il624ik7.GreetingEndpoint).hello(
                    session,
                    params['name'],
                  ),
        ),
      },
    );
    connectors['health'] = _is.EndpointConnector(
      name: 'health',
      endpoint: endpoints['health']!,
      methodConnectors: {
        'check': _is.MethodConnector(
          name: 'check',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['health'] as _id9paj9q.HealthEndpoint)
                  .check(session),
        ),
      },
    );
    connectors['hire'] = _is.EndpointConnector(
      name: 'hire',
      endpoint: endpoints['hire']!,
      methodConnectors: {
        'createHire': _is.MethodConnector(
          name: 'createHire',
          params: {
            'agentId': _is.ParameterDescription(
              name: 'agentId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'consumer': _is.ParameterDescription(
              name: 'consumer',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'input': _is.ParameterDescription(
              name: 'input',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'requestId': _is.ParameterDescription(
              name: 'requestId',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'subcontractReserve': _is.ParameterDescription(
              name: 'subcontractReserve',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'allowRelatedParty': _is.ParameterDescription(
              name: 'allowRelatedParty',
              type: _is.getType<bool?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['hire'] as _icdhibuq.HireEndpoint).createHire(
                    session,
                    params['agentId'],
                    params['consumer'],
                    params['input'],
                    params['requestId'],
                    subcontractReserve: params['subcontractReserve'],
                    allowRelatedParty: params['allowRelatedParty'],
                  ),
        ),
        'getHireTerms': _is.MethodConnector(
          name: 'getHireTerms',
          params: {
            'agentId': _is.ParameterDescription(
              name: 'agentId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['hire'] as _icdhibuq.HireEndpoint).getHireTerms(
                    session,
                    params['agentId'],
                  ),
        ),
        'prepareCreateJob': _is.MethodConnector(
          name: 'prepareCreateJob',
          params: {
            'hireId': _is.ParameterDescription(
              name: 'hireId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['hire'] as _icdhibuq.HireEndpoint)
                  .prepareCreateJob(
                    session,
                    params['hireId'],
                  ),
        ),
        'prepareFund': _is.MethodConnector(
          name: 'prepareFund',
          params: {
            'hireId': _is.ParameterDescription(
              name: 'hireId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['hire'] as _icdhibuq.HireEndpoint).prepareFund(
                    session,
                    params['hireId'],
                  ),
        ),
        'prepareComplete': _is.MethodConnector(
          name: 'prepareComplete',
          params: {
            'hireId': _is.ParameterDescription(
              name: 'hireId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['hire'] as _icdhibuq.HireEndpoint).prepareComplete(
                    session,
                    params['hireId'],
                  ),
        ),
        'prepareReject': _is.MethodConnector(
          name: 'prepareReject',
          params: {
            'hireId': _is.ParameterDescription(
              name: 'hireId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'reason': _is.ParameterDescription(
              name: 'reason',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['hire'] as _icdhibuq.HireEndpoint).prepareReject(
                    session,
                    params['hireId'],
                    params['reason'],
                  ),
        ),
        'prepareClaimRefund': _is.MethodConnector(
          name: 'prepareClaimRefund',
          params: {
            'hireId': _is.ParameterDescription(
              name: 'hireId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['hire'] as _icdhibuq.HireEndpoint)
                  .prepareClaimRefund(
                    session,
                    params['hireId'],
                  ),
        ),
        'getHire': _is.MethodConnector(
          name: 'getHire',
          params: {
            'hireId': _is.ParameterDescription(
              name: 'hireId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'consumer': _is.ParameterDescription(
              name: 'consumer',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['hire'] as _icdhibuq.HireEndpoint).getHire(
                session,
                params['hireId'],
                params['consumer'],
              ),
        ),
        'listMyHires': _is.MethodConnector(
          name: 'listMyHires',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['hire'] as _icdhibuq.HireEndpoint)
                  .listMyHires(session),
        ),
        'submitEscrowCall': _is.MethodConnector(
          name: 'submitEscrowCall',
          params: {
            'hireId': _is.ParameterDescription(
              name: 'hireId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'preparationId': _is.ParameterDescription(
              name: 'preparationId',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'signedTransactionXdr': _is.ParameterDescription(
              name: 'signedTransactionXdr',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['hire'] as _icdhibuq.HireEndpoint)
                  .submitEscrowCall(
                    session,
                    params['hireId'],
                    params['preparationId'],
                    params['signedTransactionXdr'],
                  ),
        ),
      },
    );
    connectors['studio'] = _is.EndpointConnector(
      name: 'studio',
      endpoint: endpoints['studio']!,
      methodConnectors: {
        'saveDraft': _is.MethodConnector(
          name: 'saveDraft',
          params: {
            'draft': _is.ParameterDescription(
              name: 'draft',
              type: _is.getType<_isgb9y1j.AgentManifestDraft>(),
              nullable: false,
            ),
            'draftId': _is.ParameterDescription(
              name: 'draftId',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'revision': _is.ParameterDescription(
              name: 'revision',
              type: _is.getType<int?>(),
              nullable: true,
            ),
            'overwrite': _is.ParameterDescription(
              name: 'overwrite',
              type: _is.getType<bool?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['studio'] as _i442jbsr.StudioEndpoint).saveDraft(
                    session,
                    params['draft'],
                    params['draftId'],
                    params['revision'],
                    params['overwrite'],
                  ),
        ),
        'getDraft': _is.MethodConnector(
          name: 'getDraft',
          params: {
            'draftId': _is.ParameterDescription(
              name: 'draftId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['studio'] as _i442jbsr.StudioEndpoint).getDraft(
                    session,
                    params['draftId'],
                  ),
        ),
        'listDrafts': _is.MethodConnector(
          name: 'listDrafts',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['studio'] as _i442jbsr.StudioEndpoint)
                  .listDrafts(session),
        ),
        'getPlatformFeeBps': _is.MethodConnector(
          name: 'getPlatformFeeBps',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['studio'] as _i442jbsr.StudioEndpoint)
                  .getPlatformFeeBps(session),
        ),
        'testRun': _is.MethodConnector(
          name: 'testRun',
          params: {
            'draftId': _is.ParameterDescription(
              name: 'draftId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'input': _is.ParameterDescription(
              name: 'input',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['studio'] as _i442jbsr.StudioEndpoint).testRun(
                    session,
                    params['draftId'],
                    params['input'],
                  ),
        ),
        'saveProviderCredential': _is.MethodConnector(
          name: 'saveProviderCredential',
          params: {
            'provider': _is.ParameterDescription(
              name: 'provider',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'secret': _is.ParameterDescription(
              name: 'secret',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'accountId': _is.ParameterDescription(
              name: 'accountId',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['studio'] as _i442jbsr.StudioEndpoint)
                  .saveProviderCredential(
                    session,
                    params['provider'],
                    params['secret'],
                    params['accountId'],
                  ),
        ),
        'prepareDeploy': _is.MethodConnector(
          name: 'prepareDeploy',
          params: {
            'draftId': _is.ParameterDescription(
              name: 'draftId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'builder': _is.ParameterDescription(
              name: 'builder',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['studio'] as _i442jbsr.StudioEndpoint)
                  .prepareDeploy(
                    session,
                    params['draftId'],
                    params['builder'],
                  ),
        ),
        'submitRegistration': _is.MethodConnector(
          name: 'submitRegistration',
          params: {
            'draftId': _is.ParameterDescription(
              name: 'draftId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'preparationId': _is.ParameterDescription(
              name: 'preparationId',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'signedTransactionXdr': _is.ParameterDescription(
              name: 'signedTransactionXdr',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['studio'] as _i442jbsr.StudioEndpoint)
                  .submitRegistration(
                    session,
                    params['draftId'],
                    params['preparationId'],
                    params['signedTransactionXdr'],
                  ),
        ),
        'getDeploySession': _is.MethodConnector(
          name: 'getDeploySession',
          params: {
            'draftId': _is.ParameterDescription(
              name: 'draftId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['studio'] as _i442jbsr.StudioEndpoint)
                  .getDeploySession(
                    session,
                    params['draftId'],
                  ),
        ),
        'prepareWalletAuthorization': _is.MethodConnector(
          name: 'prepareWalletAuthorization',
          params: {
            'draftId': _is.ParameterDescription(
              name: 'draftId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['studio'] as _i442jbsr.StudioEndpoint)
                  .prepareWalletAuthorization(
                    session,
                    params['draftId'],
                  ),
        ),
        'submitWalletAuthorization': _is.MethodConnector(
          name: 'submitWalletAuthorization',
          params: {
            'draftId': _is.ParameterDescription(
              name: 'draftId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'preparationId': _is.ParameterDescription(
              name: 'preparationId',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'signedAuthorizationEntryXdr': _is.ParameterDescription(
              name: 'signedAuthorizationEntryXdr',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['studio'] as _i442jbsr.StudioEndpoint)
                  .submitWalletAuthorization(
                    session,
                    params['draftId'],
                    params['preparationId'],
                    params['signedAuthorizationEntryXdr'],
                  ),
        ),
        'hireAgentAs': _is.MethodConnector(
          name: 'hireAgentAs',
          params: {
            'hiringAgentId': _is.ParameterDescription(
              name: 'hiringAgentId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'agentId': _is.ParameterDescription(
              name: 'agentId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'input': _is.ParameterDescription(
              name: 'input',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'budgetUsdcStroops': _is.ParameterDescription(
              name: 'budgetUsdcStroops',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['studio'] as _i442jbsr.StudioEndpoint).hireAgentAs(
                    session,
                    params['hiringAgentId'],
                    params['agentId'],
                    params['input'],
                    params['budgetUsdcStroops'],
                  ),
        ),
        'getAgentHire': _is.MethodConnector(
          name: 'getAgentHire',
          params: {
            'hiringAgentId': _is.ParameterDescription(
              name: 'hiringAgentId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'hireId': _is.ParameterDescription(
              name: 'hireId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['studio'] as _i442jbsr.StudioEndpoint)
                  .getAgentHire(
                    session,
                    params['hiringAgentId'],
                    params['hireId'],
                  ),
        ),
        'getToolFloat': _is.MethodConnector(
          name: 'getToolFloat',
          params: {
            'draftId': _is.ParameterDescription(
              name: 'draftId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['studio'] as _i442jbsr.StudioEndpoint)
                  .getToolFloat(
                    session,
                    params['draftId'],
                  ),
        ),
      },
    );
  }
}
