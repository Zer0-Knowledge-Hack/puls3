import 'dart:async';

import 'package:http/http.dart' as http;

import '../chain/chain_log.dart';
import 'listed_integrations.dart';
import 'x402/terms.dart';

/// One finding of [checkListing]: an operation and what is wrong with it.
typedef ListingProblem = ({String operation, String problem});

/// Runs [checkListing] on each of [integrations] and logs one warning per
/// problem, so a provider that changed its terms is seen at startup rather
/// than when a hire fails. It never throws.
Future<void> warnListingProblems(
  Iterable<ListedIntegration> integrations, {
  required String usdcSac,
  required http.Client client,
  required ChainLog log,
}) async {
  for (final listed in integrations) {
    final id = listed.pinned.id;
    try {
      final problems = await checkListing(
        listed,
        usdcSac: usdcSac,
        client: client,
      );
      for (final (:operation, :problem) in problems) {
        log(
          ChainLogLevel.warning,
          'The listing of $id does not hold: $operation $problem',
        );
      }
    } on Object catch (e) {
      log(
        ChainLogLevel.warning,
        'The listing of $id could not be checked: ${e.runtimeType}',
      );
    }
  }
}

/// The curated check of ADR-0006 D8 for [listed]: each operation answers a
/// 402 whose terms the pinned manifest accepts (x402 v2, `exact`, the
/// listed network, [usdcSac], an allowed `payTo`, at most the listed price,
/// fees sponsored, a bounded signature lifetime), and the free mock, when
/// there is one, answers 200. Nothing is paid.
///
/// Returns every problem found; an empty list means the listing holds.
Future<List<ListingProblem>> checkListing(
  ListedIntegration listed, {
  required String usdcSac,
  required http.Client client,
  Duration timeout = const Duration(seconds: 30),
  int maxTimeoutSeconds = 600,
}) async {
  final problems = <ListingProblem>[];
  final pinned = listed.pinned;
  Future<http.Response> get(Uri url) async {
    final request = http.Request('GET', url)..followRedirects = false;
    return Future(() async {
      return http.Response.fromStream(await client.send(request));
    }).timeout(timeout);
  }

  for (final operation in pinned.operations.values) {
    final probe = listed.probes[operation.id] ?? const {};
    final url = operation.url.replace(
      queryParameters: {...operation.url.queryParameters, ...probe},
    );
    void problem(String text) =>
        problems.add((operation: operation.id, problem: text));

    final http.Response response;
    try {
      response = await get(url);
    } on Object catch (e) {
      problem('no answer: ${e.runtimeType}');
      continue;
    }
    if (response.statusCode != 402) {
      problem('answered ${response.statusCode}, not 402');
      continue;
    }
    final header = response.headers['payment-required'];
    if (header == null) {
      problem('402 without a PAYMENT-REQUIRED header');
      continue;
    }
    final PaymentRequired required;
    try {
      required = PaymentRequired.decodeHeader(header);
    } on FormatException catch (e) {
      problem('malformed PAYMENT-REQUIRED: ${e.message}');
      continue;
    }
    final policy = PaymentPolicy(
      network: pinned.network,
      assets: {usdcSac},
      payTo: pinned.allowedPayTo,
      maxAmount: BigInt.from(operation.maxPrice),
      maxTimeoutSeconds: maxTimeoutSeconds,
    );
    try {
      policy.choose(required);
    } on TermsRejected catch (e) {
      problem('no acceptable terms: ${e.reasons.join('; ')}');
    }
  }

  final mock = listed.mockUrl;
  if (mock != null) {
    try {
      final response = await get(mock);
      if (response.statusCode != 200) {
        problems.add((
          operation: 'mock',
          problem: 'answered ${response.statusCode}, not 200',
        ));
      }
    } on Object catch (e) {
      problems.add((operation: 'mock', problem: 'no answer: ${e.runtimeType}'));
    }
  }
  return problems;
}
