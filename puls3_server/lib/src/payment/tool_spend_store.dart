/// One reservation against an agent's tool spend caps.
///
/// It is made before a provider payment is signed, for the most the call may
/// pay, and then either released (nothing was signed) or settled to what was
/// paid. A signed payment counts toward the caps whether or not the provider
/// confirmed it (ADR-0006 open decision 6).
final class ToolSpend {
  const ToolSpend({
    required this.id,
    required this.agentWallet,
    required this.hireId,
    required this.integrationId,
    required this.operationId,
    required this.amount,
    required this.status,
    required this.createdAt,
    this.payTo,
    this.transaction,
    this.ledgerAtSigning,
    this.expirationLedger,
    this.requestHash,
    this.answered = false,
    this.authNonce,
    DateTime? checkedAt,
  }) : checkedAt = checkedAt ?? createdAt;

  final int id;

  /// The paying agent wallet (`G…`).
  final String agentWallet;
  final int hireId;
  final String integrationId;
  final String operationId;

  /// Stroops: the reserved maximum while [status] is
  /// [ToolSpendStatus.reserved], then what was paid.
  final int amount;
  final ToolSpendStatus status;
  final DateTime createdAt;
  final String? payTo;

  /// The settlement transaction hash, when known.
  final String? transaction;

  /// The latest ledger when the payment was signed.
  final int? ledgerAtSigning;

  /// The last ledger the signed payment can settle in.
  final int? expirationLedger;

  /// A digest of the request paid for, to recover the same answer.
  final String? requestHash;

  /// Whether the answer paid for reached the runtime.
  final bool answered;

  /// The nonce of the signed authorization entry, which ties an on-chain
  /// transfer to this payment.
  final String? authNonce;

  /// When the reconciler last looked at it; [createdAt] before the first time.
  final DateTime checkedAt;

  ToolSpend copyWith({
    int? amount,
    ToolSpendStatus? status,
    String? payTo,
    String? transaction,
    int? ledgerAtSigning,
    int? expirationLedger,
    bool? answered,
    String? authNonce,
    DateTime? checkedAt,
  }) => ToolSpend(
    id: id,
    agentWallet: agentWallet,
    hireId: hireId,
    integrationId: integrationId,
    operationId: operationId,
    amount: amount ?? this.amount,
    status: status ?? this.status,
    createdAt: createdAt,
    payTo: payTo ?? this.payTo,
    transaction: transaction ?? this.transaction,
    ledgerAtSigning: ledgerAtSigning ?? this.ledgerAtSigning,
    expirationLedger: expirationLedger ?? this.expirationLedger,
    requestHash: requestHash,
    answered: answered ?? this.answered,
    authNonce: authNonce ?? this.authNonce,
    checkedAt: checkedAt ?? this.checkedAt,
  );
}

enum ToolSpendStatus {
  /// Held against the caps; the payment is not signed yet.
  reserved,

  /// Signed, and the provider's receipt says it settled.
  settled,

  /// Signed, and nothing confirms it settled yet. It still counts.
  unconfirmed,

  /// Signed, and the signature expired without settling: nothing was paid.
  /// It still counts toward the caps (ADR-0006 open decision 6).
  lapsed,
}

/// Which cap a reservation would break.
enum ToolSpendCap { perHire, perDay }

/// The reservation would put the agent over a cap. Nothing was reserved.
final class ToolSpendCapReached implements Exception {
  const ToolSpendCapReached(
    this.which, {
    required this.spent,
    required this.limit,
  });

  final ToolSpendCap which;

  /// What is already counted against the cap, in stroops.
  final int spent;

  /// The cap, in stroops.
  final int limit;

  @override
  String toString() => 'ToolSpendCapReached: ${which.name} $spent of $limit';
}

/// The tool spend counters, per agent and per hire (ADR-0006 D7). The
/// backend keeps them in a table, so a restart does not reset a cap.
abstract interface class ToolSpendStore {
  /// Reserves [amount] for one call, atomically against both caps: the
  /// hire's counted spend plus [amount] must stay within [perHireCap], and
  /// the agent's spend since `now - 24h` plus [amount] within [perDayCap].
  ///
  /// Throws [ToolSpendCapReached] and reserves nothing otherwise.
  Future<ToolSpend> reserve({
    required String agentWallet,
    required int hireId,
    required String integrationId,
    required String operationId,
    required int amount,
    required int perHireCap,
    required int perDayCap,
    required DateTime now,
    String? requestHash,
  });

  /// Drops a reservation whose payment was never signed.
  Future<void> release(int id);

  /// Settles a reservation to the signed payment. [amount] is at most the
  /// reserved amount.
  Future<ToolSpend> settle(
    int id, {
    required int amount,
    required ToolSpendStatus status,
    required String payTo,
    String? transaction,
    required int ledgerAtSigning,
    required int expirationLedger,
    required String authNonce,
    bool answered = false,
  });

  /// Records what reconciliation found for an unconfirmed payment:
  /// [ToolSpendStatus.settled] with its [transaction], or
  /// [ToolSpendStatus.lapsed]. Any other row is left as it is.
  ///
  /// Returns whether the row was changed: it is not when [transaction] is
  /// already recorded on another row.
  Future<bool> resolve(
    int id, {
    required ToolSpendStatus status,
    String? transaction,
  });

  /// Records that the answer of the call reached the runtime.
  Future<void> markAnswered(int id);

  /// The calls of [hireId] to one operation that may have paid and whose
  /// answer never arrived, oldest first: not answered and not lapsed.
  Future<List<ToolSpend>> unanswered({
    required int hireId,
    required String integrationId,
    required String operationId,
  });

  /// Records that the reconciler looked at the payment at [at].
  Future<void> markChecked(int id, DateTime at);

  /// Unconfirmed payments for the reconciliation sweep, least recently
  /// checked first, so one that cannot be checked does not starve the rest.
  Future<List<ToolSpend>> unconfirmed({int limit = 50});

  /// The settlement transactions already attributed to [agentWallet].
  Future<Set<String>> transactionsOf(String agentWallet);
}

/// [ToolSpendStore] in memory, for tests and wiring without a database.
final class MemoryToolSpendStore implements ToolSpendStore {
  final rows = <ToolSpend>[];
  var _next = 1;

  @override
  Future<ToolSpend> reserve({
    required String agentWallet,
    required int hireId,
    required String integrationId,
    required String operationId,
    required int amount,
    required int perHireCap,
    required int perDayCap,
    required DateTime now,
    String? requestHash,
  }) async {
    final since = now.subtract(const Duration(hours: 24));
    final hire = _sum((r) => r.hireId == hireId);
    if (hire + amount > perHireCap) {
      throw ToolSpendCapReached(
        ToolSpendCap.perHire,
        spent: hire,
        limit: perHireCap,
      );
    }
    final day = _sum(
      (r) => r.agentWallet == agentWallet && r.createdAt.isAfter(since),
    );
    if (day + amount > perDayCap) {
      throw ToolSpendCapReached(
        ToolSpendCap.perDay,
        spent: day,
        limit: perDayCap,
      );
    }
    final row = ToolSpend(
      id: _next++,
      agentWallet: agentWallet,
      hireId: hireId,
      integrationId: integrationId,
      operationId: operationId,
      amount: amount,
      status: ToolSpendStatus.reserved,
      createdAt: now,
      requestHash: requestHash,
    );
    rows.add(row);
    return row;
  }

  @override
  Future<void> release(int id) async {
    rows.removeWhere(
      (r) => r.id == id && r.status == ToolSpendStatus.reserved,
    );
  }

  @override
  Future<ToolSpend> settle(
    int id, {
    required int amount,
    required ToolSpendStatus status,
    required String payTo,
    String? transaction,
    required int ledgerAtSigning,
    required int expirationLedger,
    required String authNonce,
    bool answered = false,
  }) async {
    final index = rows.indexWhere((r) => r.id == id);
    if (index < 0) throw StateError('no tool spend $id');
    final row = rows[index];
    if (amount > row.amount) {
      throw ArgumentError.value(amount, 'amount', 'above the reservation');
    }
    return rows[index] = row.copyWith(
      amount: amount,
      status: status,
      payTo: payTo,
      transaction: transaction,
      ledgerAtSigning: ledgerAtSigning,
      expirationLedger: expirationLedger,
      authNonce: authNonce,
      answered: answered,
    );
  }

  @override
  Future<bool> resolve(
    int id, {
    required ToolSpendStatus status,
    String? transaction,
  }) async {
    final index = rows.indexWhere(
      (r) => r.id == id && r.status == ToolSpendStatus.unconfirmed,
    );
    if (index < 0 ||
        (transaction != null &&
            rows.any((r) => r.transaction == transaction))) {
      return false;
    }
    rows[index] = rows[index].copyWith(
      status: status,
      transaction: transaction,
    );
    return true;
  }

  @override
  Future<void> markAnswered(int id) async {
    final index = rows.indexWhere((r) => r.id == id);
    if (index < 0) return;
    rows[index] = rows[index].copyWith(answered: true);
  }

  @override
  Future<List<ToolSpend>> unanswered({
    required int hireId,
    required String integrationId,
    required String operationId,
  }) async => rows
      .where(
        (r) =>
            r.hireId == hireId &&
            r.integrationId == integrationId &&
            r.operationId == operationId &&
            !r.answered &&
            r.status != ToolSpendStatus.lapsed,
      )
      .toList();

  @override
  Future<void> markChecked(int id, DateTime at) async {
    final index = rows.indexWhere((r) => r.id == id);
    if (index < 0) return;
    rows[index] = rows[index].copyWith(checkedAt: at);
  }

  @override
  Future<List<ToolSpend>> unconfirmed({int limit = 50}) async {
    final pending =
        rows.where((r) => r.status == ToolSpendStatus.unconfirmed).toList()
          ..sort((a, b) {
            final byTime = a.checkedAt.compareTo(b.checkedAt);
            return byTime != 0 ? byTime : a.id.compareTo(b.id);
          });
    return pending.take(limit).toList();
  }

  @override
  Future<Set<String>> transactionsOf(String agentWallet) async => {
    for (final r in rows)
      if (r.agentWallet == agentWallet && r.transaction != null) r.transaction!,
  };

  int _sum(bool Function(ToolSpend) where) =>
      rows.where(where).fold(0, (sum, r) => sum + r.amount);
}
