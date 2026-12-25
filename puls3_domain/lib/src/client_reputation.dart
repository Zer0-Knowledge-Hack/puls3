import 'entities.dart';
import 'hire_status.dart';

/// What a client's past hires say about how it treats delivered work
/// (ADR-0005 D8).
///
/// Only a `reject` from `submitted` counts against the client: the work was
/// delivered. A reject from `open` (a cancel before paying) or from `funded`
/// (for example after a runtime failure) does not.
final class ClientReputation {
  const ClientReputation._({
    required this.completed,
    required this.rejectedAfterSubmit,
  });

  /// The reputation that [hires], all of one client, give it.
  factory ClientReputation.from(Iterable<Hire> hires) {
    var completed = 0;
    var rejectedAfterSubmit = 0;
    for (final hire in hires) {
      if (hire.status == HireStatus.completed) {
        completed++;
      } else if (hire.status == HireStatus.rejected &&
          hire.rejectedFrom == HireStatus.submitted) {
        rejectedAfterSubmit++;
      }
    }
    return ClientReputation._(
      completed: completed,
      rejectedAfterSubmit: rejectedAfterSubmit,
    );
  }

  /// Delivered jobs the client accepted.
  final int completed;

  /// Delivered jobs the client rejected.
  final int rejectedAfterSubmit;

  /// The share of settled deliveries the client rejected, from 0 to 1, or
  /// `null` when it has none.
  double? get rejectRate {
    final settled = completed + rejectedAfterSubmit;
    return settled == 0 ? null : rejectedAfterSubmit / settled;
  }
}
