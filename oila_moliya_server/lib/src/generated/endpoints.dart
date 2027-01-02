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
import 'package:oila_moliya_server/src/generated/family/family_member.dart'
    as _if6pvika;
import 'package:oila_moliya_server/src/generated/sync/sync_change.dart'
    as _ivc8oj7k;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
import '../auth/google_idp_endpoint.dart' as _i71axiz0;
import '../auth/jwt_refresh_endpoint.dart' as _inwq3ztq;
import '../budget/budget_endpoint.dart' as _iorb9x3p;
import '../cheque/cheque_endpoint.dart' as _ifaeviob;
import '../family/family_endpoint.dart' as _ik8jc919;
import '../report/report_endpoint.dart' as _i935t4yz;
import '../status/status_endpoint.dart' as _idnqauy1;
import '../sync/sync_endpoint.dart' as _imb49tzk;
import '../telegram/mini_app_endpoint.dart' as _i4l84bxd;
import '../telegram/telegram_endpoint.dart' as _i30qw2ko;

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
      'googleIdp': _i71axiz0.GoogleIdpEndpoint()
        ..initialize(
          server,
          'googleIdp',
          null,
        ),
      'jwtRefresh': _inwq3ztq.JwtRefreshEndpoint()
        ..initialize(
          server,
          'jwtRefresh',
          null,
        ),
      'budget': _iorb9x3p.BudgetEndpoint()
        ..initialize(
          server,
          'budget',
          null,
        ),
      'cheque': _ifaeviob.ChequeEndpoint()
        ..initialize(
          server,
          'cheque',
          null,
        ),
      'family': _ik8jc919.FamilyEndpoint()
        ..initialize(
          server,
          'family',
          null,
        ),
      'report': _i935t4yz.ReportEndpoint()
        ..initialize(
          server,
          'report',
          null,
        ),
      'status': _idnqauy1.StatusEndpoint()
        ..initialize(
          server,
          'status',
          null,
        ),
      'sync': _imb49tzk.SyncEndpoint()
        ..initialize(
          server,
          'sync',
          null,
        ),
      'miniApp': _i4l84bxd.MiniAppEndpoint()
        ..initialize(
          server,
          'miniApp',
          null,
        ),
      'telegram': _i30qw2ko.TelegramEndpoint()
        ..initialize(
          server,
          'telegram',
          null,
        ),
    };
    connectors['googleIdp'] = _is.EndpointConnector(
      name: 'googleIdp',
      endpoint: endpoints['googleIdp']!,
      methodConnectors: {
        'login': _is.MethodConnector(
          name: 'login',
          params: {
            'idToken': _is.ParameterDescription(
              name: 'idToken',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'accessToken': _is.ParameterDescription(
              name: 'accessToken',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['googleIdp'] as _i71axiz0.GoogleIdpEndpoint).login(
                    session,
                    idToken: params['idToken'],
                    accessToken: params['accessToken'],
                  ),
        ),
        'loginWithCode': _is.MethodConnector(
          name: 'loginWithCode',
          params: {
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'codeVerifier': _is.ParameterDescription(
              name: 'codeVerifier',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'redirectUri': _is.ParameterDescription(
              name: 'redirectUri',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['googleIdp'] as _i71axiz0.GoogleIdpEndpoint)
                  .loginWithCode(
                    session,
                    code: params['code'],
                    codeVerifier: params['codeVerifier'],
                    redirectUri: params['redirectUri'],
                  ),
        ),
        'hasAccount': _is.MethodConnector(
          name: 'hasAccount',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['googleIdp'] as _i71axiz0.GoogleIdpEndpoint)
                  .hasAccount(session),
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
    connectors['budget'] = _is.EndpointConnector(
      name: 'budget',
      endpoint: endpoints['budget']!,
      methodConnectors: {
        'spent': _is.MethodConnector(
          name: 'spent',
          params: {
            'fromMs': _is.ParameterDescription(
              name: 'fromMs',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'toMs': _is.ParameterDescription(
              name: 'toMs',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['budget'] as _iorb9x3p.BudgetEndpoint).spent(
                    session,
                    params['fromMs'],
                    params['toMs'],
                  ),
        ),
      },
    );
    connectors['cheque'] = _is.EndpointConnector(
      name: 'cheque',
      endpoint: endpoints['cheque']!,
      methodConnectors: {
        'seen': _is.MethodConnector(
          name: 'seen',
          params: {
            'key': _is.ParameterDescription(
              name: 'key',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['cheque'] as _ifaeviob.ChequeEndpoint).seen(
                session,
                params['key'],
              ),
        ),
        'mark': _is.MethodConnector(
          name: 'mark',
          params: {
            'key': _is.ParameterDescription(
              name: 'key',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['cheque'] as _ifaeviob.ChequeEndpoint).mark(
                session,
                params['key'],
              ),
        ),
        'pageText': _is.MethodConnector(
          name: 'pageText',
          params: {
            'qrText': _is.ParameterDescription(
              name: 'qrText',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['cheque'] as _ifaeviob.ChequeEndpoint).pageText(
                    session,
                    params['qrText'],
                  ),
        ),
      },
    );
    connectors['family'] = _is.EndpointConnector(
      name: 'family',
      endpoint: endpoints['family']!,
      methodConnectors: {
        'mine': _is.MethodConnector(
          name: 'mine',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['family'] as _ik8jc919.FamilyEndpoint).mine(
                session,
              ),
        ),
        'create': _is.MethodConnector(
          name: 'create',
          params: {
            'familyName': _is.ParameterDescription(
              name: 'familyName',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'displayName': _is.ParameterDescription(
              name: 'displayName',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'mainCurrencyId': _is.ParameterDescription(
              name: 'mainCurrencyId',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['family'] as _ik8jc919.FamilyEndpoint).create(
                    session,
                    params['familyName'],
                    params['displayName'],
                    params['mainCurrencyId'],
                  ),
        ),
        'join': _is.MethodConnector(
          name: 'join',
          params: {
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'displayName': _is.ParameterDescription(
              name: 'displayName',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['family'] as _ik8jc919.FamilyEndpoint).join(
                session,
                params['code'],
                params['displayName'],
              ),
        ),
        'renewInviteCode': _is.MethodConnector(
          name: 'renewInviteCode',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['family'] as _ik8jc919.FamilyEndpoint)
                  .renewInviteCode(session),
        ),
        'updateFamily': _is.MethodConnector(
          name: 'updateFamily',
          params: {
            'name': _is.ParameterDescription(
              name: 'name',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'mainCurrencyId': _is.ParameterDescription(
              name: 'mainCurrencyId',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['family'] as _ik8jc919.FamilyEndpoint)
                  .updateFamily(
                    session,
                    params['name'],
                    params['mainCurrencyId'],
                  ),
        ),
        'updateMember': _is.MethodConnector(
          name: 'updateMember',
          params: {
            'changes': _is.ParameterDescription(
              name: 'changes',
              type: _is.getType<_if6pvika.FamilyMember>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['family'] as _ik8jc919.FamilyEndpoint)
                  .updateMember(
                    session,
                    params['changes'],
                  ),
        ),
        'setAccountAccess': _is.MethodConnector(
          name: 'setAccountAccess',
          params: {
            'memberId': _is.ParameterDescription(
              name: 'memberId',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'accountId': _is.ParameterDescription(
              name: 'accountId',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'level': _is.ParameterDescription(
              name: 'level',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['family'] as _ik8jc919.FamilyEndpoint)
                  .setAccountAccess(
                    session,
                    params['memberId'],
                    params['accountId'],
                    params['level'],
                  ),
        ),
        'removeMember': _is.MethodConnector(
          name: 'removeMember',
          params: {
            'memberId': _is.ParameterDescription(
              name: 'memberId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['family'] as _ik8jc919.FamilyEndpoint)
                  .removeMember(
                    session,
                    params['memberId'],
                  ),
        ),
        'leave': _is.MethodConnector(
          name: 'leave',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['family'] as _ik8jc919.FamilyEndpoint)
                  .leave(session),
        ),
      },
    );
    connectors['report'] = _is.EndpointConnector(
      name: 'report',
      endpoint: endpoints['report']!,
      methodConnectors: {
        'totals': _is.MethodConnector(
          name: 'totals',
          params: {
            'bounds': _is.ParameterDescription(
              name: 'bounds',
              type: _is.getType<List<int>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['report'] as _i935t4yz.ReportEndpoint).totals(
                    session,
                    params['bounds'],
                  ),
        ),
      },
    );
    connectors['status'] = _is.EndpointConnector(
      name: 'status',
      endpoint: endpoints['status']!,
      methodConnectors: {
        'check': _is.MethodConnector(
          name: 'check',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['status'] as _idnqauy1.StatusEndpoint)
                  .check(session),
        ),
      },
    );
    connectors['sync'] = _is.EndpointConnector(
      name: 'sync',
      endpoint: endpoints['sync']!,
      methodConnectors: {
        'push': _is.MethodConnector(
          name: 'push',
          params: {
            'changes': _is.ParameterDescription(
              name: 'changes',
              type: _is.getType<List<_ivc8oj7k.SyncChange>>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['sync'] as _imb49tzk.SyncEndpoint).push(
                session,
                params['changes'],
              ),
        ),
        'pull': _is.MethodConnector(
          name: 'pull',
          params: {
            'since': _is.ParameterDescription(
              name: 'since',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'knownPermissionsVersion': _is.ParameterDescription(
              name: 'knownPermissionsVersion',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['sync'] as _imb49tzk.SyncEndpoint).pull(
                session,
                params['since'],
                params['knownPermissionsVersion'],
              ),
        ),
        'pullWithDebts': _is.MethodConnector(
          name: 'pullWithDebts',
          params: {
            'since': _is.ParameterDescription(
              name: 'since',
              type: _is.getType<int>(),
              nullable: false,
            ),
            'knownPermissionsVersion': _is.ParameterDescription(
              name: 'knownPermissionsVersion',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['sync'] as _imb49tzk.SyncEndpoint).pullWithDebts(
                    session,
                    params['since'],
                    params['knownPermissionsVersion'],
                  ),
        ),
      },
    );
    connectors['miniApp'] = _is.EndpointConnector(
      name: 'miniApp',
      endpoint: endpoints['miniApp']!,
      methodConnectors: {
        'signIn': _is.MethodConnector(
          name: 'signIn',
          params: {
            'initData': _is.ParameterDescription(
              name: 'initData',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['miniApp'] as _i4l84bxd.MiniAppEndpoint).signIn(
                    session,
                    params['initData'],
                  ),
        ),
        'sameUser': _is.MethodConnector(
          name: 'sameUser',
          params: {
            'initData': _is.ParameterDescription(
              name: 'initData',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['miniApp'] as _i4l84bxd.MiniAppEndpoint).sameUser(
                    session,
                    params['initData'],
                  ),
        ),
      },
    );
    connectors['telegram'] = _is.EndpointConnector(
      name: 'telegram',
      endpoint: endpoints['telegram']!,
      methodConnectors: {
        'status': _is.MethodConnector(
          name: 'status',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['telegram'] as _i30qw2ko.TelegramEndpoint)
                  .status(session),
        ),
        'newLinkCode': _is.MethodConnector(
          name: 'newLinkCode',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['telegram'] as _i30qw2ko.TelegramEndpoint)
                  .newLinkCode(session),
        ),
        'unlink': _is.MethodConnector(
          name: 'unlink',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['telegram'] as _i30qw2ko.TelegramEndpoint)
                  .unlink(session),
        ),
        'addTelegramMember': _is.MethodConnector(
          name: 'addTelegramMember',
          params: {
            'displayName': _is.ParameterDescription(
              name: 'displayName',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['telegram'] as _i30qw2ko.TelegramEndpoint)
                  .addTelegramMember(
                    session,
                    params['displayName'],
                  ),
        ),
        'memberLinkCode': _is.MethodConnector(
          name: 'memberLinkCode',
          params: {
            'memberId': _is.ParameterDescription(
              name: 'memberId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['telegram'] as _i30qw2ko.TelegramEndpoint)
                  .memberLinkCode(
                    session,
                    params['memberId'],
                  ),
        ),
      },
    );
  }
}
