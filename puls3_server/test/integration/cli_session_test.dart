@Tags(['integration'])
library;

import 'dart:io';

import 'package:puls3_server/src/auth/cli_session_endpoint.dart';
import 'package:puls3_server/src/auth/cli_session_policy.dart';
import 'package:puls3_server/src/auth/jwt_refresh_endpoint.dart';
import 'package:puls3_server/src/auth/wallet_idp.dart';
import 'package:puls3_server/src/generated/protocol.dart'
    show CliSessionLabel, Puls3ApiException;
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given CLI sessions (#259)', (sessionBuilder, endpoints) {
    late Jwt jwt;

    setUp(() {
      AuthServices.set(tokenManagerBuilders: [JwtConfigFromPasswords()]);
      jwt = AuthServices.getTokenManager<JwtTokenManager>().jwt;
      JwtRefreshEndpoint.debugNow = null;
      JwtRefreshEndpoint.debugCookie = null;
      CliSessionEndpoint.debugNow = null;
    });

    tearDown(() async {
      JwtRefreshEndpoint.debugNow = null;
      JwtRefreshEndpoint.debugCookie = null;
      CliSessionEndpoint.debugNow = null;
      final session = sessionBuilder.build();
      for (final user in await AuthUser.db.find(session)) {
        await AuthUser.db.deleteWhere(
          session,
          where: (t) => t.id.equals(user.id!),
        );
      }
    });

    /// A session builder that calls as the holder of [accessToken], with
    /// the real auth id (the id of the session's refresh token).
    Future<TestSessionBuilder> actingAs(String accessToken) async {
      final info = await AuthServices.getTokenManager<JwtTokenManager>()
          .validateToken(sessionBuilder.build(), accessToken);
      return sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          info!.userIdentifier,
          info.scopes,
          authId: info.authId,
        ),
      );
    }

    /// A wallet user signed in on the app: its id and a session builder
    /// calling with the app's wallet session.
    Future<(UuidValue, TestSessionBuilder)> signedIn() async {
      final user = await const AuthUsers().create(sessionBuilder.build());
      final app = await jwt.createTokens(
        sessionBuilder.build(),
        authUserId: user.id,
        method: WalletIdp.methodName,
      );
      return (user.id, await actingAs(app.token));
    }

    Matcher notAllowed() => throwsA(
      isA<Puls3ApiException>().having(
        (e) => e.code,
        'code',
        'CliSessionNotAllowed',
      ),
    );

    /// The app's own session for [user], as wallet sign-in issues it.
    Future<String> appSession(UuidValue user) async => (await jwt.createTokens(
      sessionBuilder.build(),
      authUserId: user,
      method: WalletIdp.methodName,
    )).refreshToken!;

    Future<AuthSuccess> refresh(String token) => endpoints.jwtRefresh
        .refreshAccessToken(sessionBuilder, refreshToken: token);

    group('own wallet only', () {
      test('every call needs a login', () async {
        Matcher unauthorized() =>
            throwsA(isA<ServerpodUnauthenticatedException>());
        await expectLater(
          endpoints.cliSession.create(sessionBuilder),
          unauthorized(),
        );
        await expectLater(
          endpoints.cliSession.list(sessionBuilder),
          unauthorized(),
        );
        await expectLater(
          endpoints.cliSession.revoke(sessionBuilder, 'x'),
          unauthorized(),
        );
        await expectLater(
          endpoints.cliSession.revokeAll(sessionBuilder),
          unauthorized(),
        );
      });

      test('no call takes an argument naming a wallet or a user', () {
        // The generated client is what a program can send.
        final client = File(
          '../puls3_client/lib/src/protocol/client.dart',
        ).readAsStringSync().replaceAll('\r\n', '\n');
        final start = client.indexOf('class EndpointCliSession');
        if (start == -1) {
          fail('class EndpointCliSession not found in the generated client');
        }
        final end = client.indexOf('\n}\n', start);
        if (end == -1) {
          fail('end of class EndpointCliSession not found in the client');
        }
        final cliSession = client.substring(start, end);

        // What each call sends: the argument map of callServerEndpoint.
        final sent = {
          for (final m in RegExp(
            r"'cliSession',\s*'(\w+)',\s*\{([^}]*)\}",
          ).allMatches(cliSession))
            m.group(1)!: m.group(2)!.trim(),
        };

        expect(sent, {
          'create': "'label': label",
          'list': '',
          'revoke': "'id': id",
          'revokeAll': '',
        });
        expect(cliSession, contains('revoke(String id)'));
      });

      test('the session is for the caller', () async {
        final (user, caller) = await signedIn();

        final grant = await endpoints.cliSession.create(caller);
        final row = await RefreshToken.db.findById(
          sessionBuilder.build(),
          refreshTokenIdOf(grant.refreshToken)!,
        );

        expect(row!.authUserId, user);
        expect(row.method, cliSessionMethod);
        expect((await refresh(grant.refreshToken)).authUserId, user);
      });

      test('a CLI session cannot create another CLI session', () async {
        // Otherwise it renews itself every 71 hours and never ends.
        final (_, app) = await signedIn();
        final grant = await endpoints.cliSession.create(app);
        final cli = await actingAs((await refresh(grant.refreshToken)).token);

        await expectLater(endpoints.cliSession.create(cli), notAllowed());
        expect(await endpoints.cliSession.list(app), hasLength(1));
      });

      test(
        'an access token of a revoked app session cannot create one',
        () async {
          final (_, app) = await signedIn();
          final appSessionId = UuidValue.withValidation(
            app.build().authenticated!.authId,
          );
          await jwt.revokeRefreshToken(
            sessionBuilder.build(),
            refreshTokenId: appSessionId,
          );

          await expectLater(endpoints.cliSession.create(app), notAllowed());
        },
      );

      test('a login with no session row cannot create one', () async {
        final user = await const AuthUsers().create(sessionBuilder.build());
        final noSession = sessionBuilder.copyWith(
          authentication: AuthenticationOverride.authenticationInfo(
            user.id.toString(),
            {},
          ),
        );

        await expectLater(endpoints.cliSession.create(noSession), notAllowed());
      });

      test('another wallet cannot list or revoke it', () async {
        final (_, alice) = await signedIn();
        final (_, bob) = await signedIn();
        final grant = await endpoints.cliSession.create(alice);

        expect(await endpoints.cliSession.list(bob), isEmpty);
        expect(await endpoints.cliSession.revoke(bob, grant.id), isFalse);
        expect(await endpoints.cliSession.list(alice), hasLength(1));
      });

      test('revoke cannot touch the app session', () async {
        final (user, caller) = await signedIn();
        final app = await appSession(user);

        final appId = refreshTokenIdOf(app)!.uuid;
        expect(await endpoints.cliSession.revoke(caller, appId), isFalse);
        expect(await refresh(app), isA<AuthSuccess>());
      });
    });

    group('revocable on its own', () {
      test('revoking the CLI session leaves the app working', () async {
        final (user, caller) = await signedIn();
        final app = await appSession(user);
        final grant = await endpoints.cliSession.create(caller);

        expect(await endpoints.cliSession.revoke(caller, grant.id), isTrue);

        await expectLater(
          refresh(grant.refreshToken),
          throwsA(isA<RefreshTokenNotFoundException>()),
        );
        expect(await refresh(app), isA<AuthSuccess>());
      });

      test('ending the app session leaves the CLI working', () async {
        final (user, caller) = await signedIn();
        final app = await appSession(user);
        final grant = await endpoints.cliSession.create(caller);

        await jwt.revokeRefreshToken(
          sessionBuilder.build(),
          refreshTokenId: refreshTokenIdOf(app)!,
        );

        await expectLater(
          refresh(app),
          throwsA(isA<RefreshTokenNotFoundException>()),
        );
        expect(await refresh(grant.refreshToken), isA<AuthSuccess>());
      });
    });

    group('revoke all (#469)', () {
      test('ends every CLI session of the caller and nothing else', () async {
        final (user, alice) = await signedIn();
        final (_, bob) = await signedIn();
        final app = await appSession(user);
        final mine = [
          for (var i = 0; i < 3; i++)
            await endpoints.cliSession.create(alice, label: 'laptop $i'),
        ];
        final theirs = await endpoints.cliSession.create(bob, label: 'bob');

        expect(await endpoints.cliSession.revokeAll(alice), 3);

        for (final grant in mine) {
          await expectLater(
            refresh(grant.refreshToken),
            throwsA(isA<RefreshTokenNotFoundException>()),
          );
        }
        expect(await endpoints.cliSession.list(alice), isEmpty);
        expect(await refresh(app), isA<AuthSuccess>());
        // The app session that made the call can still create another one.
        expect(await endpoints.cliSession.create(alice), isNotNull);
        expect((await endpoints.cliSession.list(bob)).single.id, theirs.id);
        expect(await refresh(theirs.refreshToken), isA<AuthSuccess>());
      });

      test('counts neither a revoked nor an expired session', () async {
        final (_, caller) = await signedIn();
        final revoked = await endpoints.cliSession.create(caller);
        await endpoints.cliSession.revoke(caller, revoked.id);
        final expired = await endpoints.cliSession.create(caller);

        CliSessionEndpoint.debugNow = () => expired.expiresAt;
        expect(await endpoints.cliSession.revokeAll(caller), 0);
        CliSessionEndpoint.debugNow = null;
        expect(await endpoints.cliSession.list(caller), isEmpty);
      });

      test('with none it ends none', () async {
        final (_, caller) = await signedIn();

        expect(await endpoints.cliSession.revokeAll(caller), 0);
      });
    });

    group('names (#469)', () {
      test('list returns the trimmed name, or none', () async {
        final (_, caller) = await signedIn();
        await endpoints.cliSession.create(caller, label: '  laptop ');
        await endpoints.cliSession.create(caller);
        await endpoints.cliSession.create(caller, label: '   ');

        expect(
          [for (final s in await endpoints.cliSession.list(caller)) s.label],
          ['laptop', null, null],
        );
      });

      test('a refused name creates no session and revokes none', () async {
        final (_, caller) = await signedIn();
        final live = [
          for (var i = 0; i < maxCliSessions; i++)
            await endpoints.cliSession.create(caller),
        ];

        await expectLater(
          endpoints.cliSession.create(caller, label: 'x' * 33),
          throwsA(
            isA<Puls3ApiException>().having(
              (e) => e.code,
              'code',
              'InvalidCliSessionLabel',
            ),
          ),
        );

        expect(
          [for (final s in await endpoints.cliSession.list(caller)) s.id],
          [for (final g in live) g.id],
        );
      });

      test('ending a session deletes its name', () async {
        final (_, caller) = await signedIn();
        final grant = await endpoints.cliSession.create(caller, label: 'a');
        final where = CliSessionLabel.t.refreshTokenId.equals(
          UuidValue.withValidation(grant.id),
        );
        Future<int> stored() => CliSessionLabel.db.count(
          sessionBuilder.build(),
          where: (_) => where,
        );
        expect(await stored(), 1);

        await endpoints.cliSession.revoke(caller, grant.id);

        expect(await stored(), 0);
      });
    });

    group('shorter, absolute lifetime', () {
      test('a CLI session refreshes until 72 hours after creation', () async {
        final (_, caller) = await signedIn();
        final grant = await endpoints.cliSession.create(caller);
        final created = grant.expiresAt.subtract(cliSessionLifetime);

        JwtRefreshEndpoint.debugNow = () =>
            created.add(const Duration(hours: 71, minutes: 59));
        final refreshed = await refresh(grant.refreshToken);

        expect(refreshed.refreshToken, isNotNull);
      });

      test('past 72 hours it is refused and deleted, even if refreshed '
          'recently', () async {
        final (_, caller) = await signedIn();
        final grant = await endpoints.cliSession.create(caller);
        final created = grant.expiresAt.subtract(cliSessionLifetime);

        // Refreshed one minute before the limit: that does not extend it.
        JwtRefreshEndpoint.debugNow = () =>
            created.add(const Duration(hours: 71, minutes: 59));
        final rotated = (await refresh(grant.refreshToken)).refreshToken!;

        JwtRefreshEndpoint.debugNow = () => grant.expiresAt;
        await expectLater(
          refresh(rotated),
          throwsA(isA<RefreshTokenExpiredException>()),
        );
        expect(
          await RefreshToken.db.findById(
            sessionBuilder.build(),
            UuidValue.withValidation(grant.id),
          ),
          isNull,
        );
      });

      test(
        'a CLI token sent as the refresh cookie gets the same limit',
        () async {
          final (_, caller) = await signedIn();
          final grant = await endpoints.cliSession.create(caller);

          JwtRefreshEndpoint.debugCookie = (_) => grant.refreshToken;
          JwtRefreshEndpoint.debugNow = () => grant.expiresAt;
          await expectLater(
            endpoints.jwtRefresh.refreshAccessToken(sessionBuilder),
            throwsA(isA<RefreshTokenExpiredException>()),
          );
          expect(
            await RefreshToken.db.findById(
              sessionBuilder.build(),
              UuidValue.withValidation(grant.id),
            ),
            isNull,
          );
        },
      );

      test('an app session of the same age still refreshes', () async {
        final (user, caller) = await signedIn();
        final app = await appSession(user);
        final grant = await endpoints.cliSession.create(caller);

        JwtRefreshEndpoint.debugNow = () =>
            grant.expiresAt.add(const Duration(hours: 1));

        expect(await refresh(app), isA<AuthSuccess>());
      });
    });

    group('listing', () {
      test('lists the caller\'s CLI sessions with no secret', () async {
        final (_, caller) = await signedIn();
        final grant = await endpoints.cliSession.create(caller);

        final sessions = await endpoints.cliSession.list(caller);

        expect(sessions.single.id, grant.id);
        expect(sessions.single.expiresAt, grant.expiresAt);
        expect(
          sessions.single.toJson().keys.where((k) => !k.startsWith('__')),
          unorderedEquals(['id', 'createdAt', 'lastUsedAt', 'expiresAt']),
        );
      });

      test('an ended session is neither listed nor counted', () async {
        final (_, caller) = await signedIn();
        final ended = await endpoints.cliSession.create(caller);

        // 72 hours later it can no longer refresh.
        CliSessionEndpoint.debugNow = () => ended.expiresAt;
        expect(await endpoints.cliSession.list(caller), isEmpty);
        expect(
          await RefreshToken.db.findById(
            sessionBuilder.build(),
            UuidValue.withValidation(ended.id),
          ),
          isNull,
        );

        // A full set of live ones fits without revoking a live one.
        CliSessionEndpoint.debugNow = null;
        final live = [
          for (var i = 0; i < maxCliSessions; i++)
            await endpoints.cliSession.create(caller),
        ];
        expect(
          [for (final s in await endpoints.cliSession.list(caller)) s.id],
          [for (final g in live) g.id],
        );
      });

      test('a wallet keeps at most $maxCliSessions; the oldest goes', () async {
        final (_, caller) = await signedIn();
        final grants = [
          for (var i = 0; i <= maxCliSessions; i++)
            await endpoints.cliSession.create(caller),
        ];

        final ids = [
          for (final s in await endpoints.cliSession.list(caller)) s.id,
        ];

        expect(ids, hasLength(maxCliSessions));
        expect(ids, isNot(contains(grants.first.id)));
        expect(ids, contains(grants.last.id));
      });
    });
  });

  // On its own: calls at the same time need a database without rollbacks.
  withServerpod(
    'Given CLI sessions revoked at the same time (#469)',
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, endpoints) {
      test('two "Revoke all" calls end each session once', () async {
        AuthServices.set(tokenManagerBuilders: [JwtConfigFromPasswords()]);
        final jwt = AuthServices.getTokenManager<JwtTokenManager>().jwt;
        final db = sessionBuilder.build();
        final user = await const AuthUsers().create(db);
        // Deleting the user deletes its sessions and their names.
        addTearDown(
          () => AuthUser.db.deleteWhere(db, where: (t) => t.id.equals(user.id)),
        );
        final app = await jwt.createTokens(
          db,
          authUserId: user.id,
          method: WalletIdp.methodName,
        );
        final caller = sessionBuilder.copyWith(
          authentication: AuthenticationOverride.authenticationInfo(
            user.id.toString(),
            {},
            authId: refreshTokenIdOf(app.refreshToken!)!.uuid,
          ),
        );
        for (var i = 0; i < maxCliSessions; i++) {
          await endpoints.cliSession.create(caller, label: 'laptop $i');
        }

        final ended = await Future.wait([
          endpoints.cliSession.revokeAll(caller),
          endpoints.cliSession.revokeAll(caller),
        ]);

        expect(ended[0] + ended[1], maxCliSessions);
        expect(await endpoints.cliSession.list(caller), isEmpty);
        // The app session is still live: it can create another one.
        expect(await endpoints.cliSession.create(caller), isNotNull);
      });
    },
  );
}
