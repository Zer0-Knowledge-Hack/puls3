import 'dart:async';

/// The model tokens of a run or a test run (#663). Holds counts only, never
/// text.
///
/// Both counts are null when at least one model call did not report them: a
/// partial sum would read as the whole cost.
final class RunUsage {
  const RunUsage({
    required int this.inputTokens,
    required int this.outputTokens,
  });

  const RunUsage.unreported() : inputTokens = null, outputTokens = null;

  /// No model call.
  static const none = RunUsage(inputTokens: 0, outputTokens: 0);

  final int? inputTokens;
  final int? outputTokens;

  RunUsage operator +(RunUsage other) {
    final input = inputTokens;
    final output = outputTokens;
    final otherInput = other.inputTokens;
    final otherOutput = other.outputTokens;
    if (input == null ||
        output == null ||
        otherInput == null ||
        otherOutput == null) {
      return const RunUsage.unreported();
    }
    return RunUsage(
      inputTokens: input + otherInput,
      outputTokens: output + otherOutput,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RunUsage &&
      other.inputTokens == inputTokens &&
      other.outputTokens == outputTokens;

  @override
  int get hashCode => Object.hash(inputTokens, outputTokens);

  @override
  String toString() => 'RunUsage($inputTokens, $outputTokens)';
}

/// Adds up the usage of every model call made inside [measure], so retries
/// and tool loops are counted without passing anything through the runner.
final class UsageMeter {
  static const _zoneKey = #puls3UsageMeter;

  /// The meter of the running [measure], if any. Adapters report here.
  static UsageMeter? get current => Zone.current[_zoneKey] as UsageMeter?;

  var _total = RunUsage.none;

  RunUsage get total => _total;

  void add(RunUsage usage) => _total += usage;

  Future<T> measure<T>(Future<T> Function() body) =>
      runZoned(body, zoneValues: {_zoneKey: this});
}
