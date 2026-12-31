import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puls3_flutter/src/data/agent_repository.dart';
import 'package:puls3_flutter/src/domain/agent.dart';
import 'package:puls3_flutter/src/ui/atoms/rating_badge.dart';
import 'package:puls3_flutter/src/ui/molecules/agent_card.dart';

import '../helpers.dart';

const unratedAgent = Agent(
  id: 'agt-900',
  name: 'Fresh Agent',
  description: 'Just registered on-chain.',
  skills: ['Monitoring'],
  priceUsdcStroops: 5000000,
  rating: 0.0,
  stellarAddress: 'GCDSVE4MGRNDOWEP7HX7HGMECBFAZPDI2J5PDGWDLOLLLIUIXFFSQFXZ',
  model: 'Unspecified',
);

const ratedAgent = Agent(
  id: 'agt-901',
  name: 'Veteran Agent',
  description: 'Well reviewed.',
  skills: ['Monitoring'],
  priceUsdcStroops: 5000000,
  rating: 5.0,
  stellarAddress: 'GCWJO7NSUK6NKZMVOAYSGFJCMKEG7OQPPAXW6UXZFZN43EMV3ZESMLX7',
  model: 'Claude Opus',
);

// What the server sends for an agent that nobody has rated: the starting value
// of the reputation formula, with no ratings behind it (#670).
const newAgent = Agent(
  id: 'agt-902',
  name: 'Writing Tutor',
  description: 'Corrects short texts.',
  skills: ['Monitoring'],
  priceUsdcStroops: 5000000,
  rating: 4.0,
  paidHireCount: 0,
  stellarAddress: 'GCWJO7NSUK6NKZMVOAYSGFJCMKEG7OQPPAXW6UXZFZN43EMV3ZESMLX7',
  model: 'Unspecified',
);

const onceRatedAgent = Agent(
  id: 'agt-903',
  name: 'Once Rated',
  description: 'One client rated it.',
  skills: ['Monitoring'],
  priceUsdcStroops: 5000000,
  rating: 4.17,
  paidHireCount: 1,
  stellarAddress: 'GCWJO7NSUK6NKZMVOAYSGFJCMKEG7OQPPAXW6UXZFZN43EMV3ZESMLX7',
  model: 'Unspecified',
);

// The server could not read the reputation: the defaults, marked (#711).
const unreadableAgent = Agent(
  id: 'agt-904',
  name: 'Unreadable',
  description: 'It may have ratings.',
  skills: ['Monitoring'],
  priceUsdcStroops: 5000000,
  rating: 4.0,
  paidHireCount: 0,
  ratingUnavailable: true,
  stellarAddress: 'GCWJO7NSUK6NKZMVOAYSGFJCMKEG7OQPPAXW6UXZFZN43EMV3ZESMLX7',
  model: 'Unspecified',
);

const sizes = {
  'phone': Size(390, 844),
  'desktop': Size(1440, 1000),
};

Future<void> pumpCard(WidgetTester tester, Size size, double rating) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    localizedTestApp(
      home: Scaffold(
        body: AgentCard(
          name: 'Card Agent',
          topSkill: 'Monitoring',
          priceUsdcStroops: 5000000,
          rating: rating,
          description: 'Does things.',
          model: 'Unspecified',
        ),
      ),
    ),
  );
}

void main() {
  for (final MapEntry(key: label, value: size) in sizes.entries) {
    group('on $label', () {
      testWidgets('card with rating 0.0 shows no rating', (tester) async {
        await pumpCard(tester, size, 0.0);

        expect(tester.takeException(), isNull);
        expect(find.text('Card Agent'), findsOneWidget);
        expect(find.byType(RatingBadge), findsOneWidget);
        expect(find.text('0.0'), findsNothing);
        expect(find.byIcon(Icons.star_rounded), findsNothing);
      });

      testWidgets('card with rating 5.0 is unchanged', (tester) async {
        await pumpCard(tester, size, 5.0);

        expect(tester.takeException(), isNull);
        expect(find.text('5.0'), findsOneWidget);
        expect(find.byIcon(Icons.star_rounded), findsOneWidget);
      });

      for (final (agent, rated) in const [
        (newAgent, false),
        (onceRatedAgent, true),
      ]) {
        final ratings = agent.paidHireCount;
        for (final (place, location) in [
          ('card', '/market'),
          ('detail', '/agent/${agent.id}'),
        ]) {
          testWidgets('$place with $ratings ratings', (tester) async {
            await pumpApp(
              tester,
              location: location,
              size: size,
              repository: InMemoryAgentRepository([agent]),
            );

            expect(tester.takeException(), isNull);
            expect(find.text(agent.name), findsOneWidget);
            final shown = rated ? findsOneWidget : findsNothing;
            expect(find.byIcon(Icons.star_rounded), shown);
            expect(find.text(agent.rating.toStringAsFixed(1)), shown);
            expect(
              find.text('No ratings yet'),
              rated ? findsNothing : findsOneWidget,
            );
          });
        }
      }

      for (final location in ['/market', '/agent/agt-904']) {
        testWidgets('$location says that a rating could not be read', (
          tester,
        ) async {
          await pumpApp(
            tester,
            location: location,
            size: size,
            repository: const InMemoryAgentRepository([unreadableAgent]),
          );

          expect(tester.takeException(), isNull);
          expect(find.text('Rating unavailable'), findsOneWidget);
          expect(find.text('No ratings yet'), findsNothing);
          expect(find.byIcon(Icons.star_rounded), findsNothing);
        });
      }

      testWidgets('detail with rating 0.0 shows no rating', (tester) async {
        await pumpApp(
          tester,
          location: '/agent/agt-900',
          size: size,
          repository: const InMemoryAgentRepository([unratedAgent]),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Fresh Agent'), findsOneWidget);
        expect(find.text('Unspecified'), findsOneWidget);
        expect(find.text('0.0'), findsNothing);
        expect(find.byIcon(Icons.star_rounded), findsNothing);
      });

      testWidgets('detail with rating 5.0 is unchanged', (tester) async {
        await pumpApp(
          tester,
          location: '/agent/agt-901',
          size: size,
          repository: const InMemoryAgentRepository([ratedAgent]),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Veteran Agent'), findsOneWidget);
        expect(find.text('5.0'), findsOneWidget);
        expect(find.byIcon(Icons.star_rounded), findsOneWidget);
      });
    });
  }
}
