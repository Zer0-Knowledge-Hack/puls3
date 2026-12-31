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
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// The USDC in a Studio agent's custodied wallet that pays its tools, and the
/// caps its deployed version spends under (ADR-0006 D6, #275). The builder
/// funds it; the same wallet also receives the agent's earnings, and tool
/// payments can spend them: this is the whole wallet balance, not money set
/// aside for tools.
abstract class ToolFloat
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ToolFloat._({
    this.agentWallet,
    required this.trustline,
    required this.balanceUsdcStroops,
    this.maxSpendPerHireUsdcStroops,
    this.maxSpendPerDayUsdcStroops,
  });

  factory ToolFloat({
    String? agentWallet,
    required bool trustline,
    required int balanceUsdcStroops,
    int? maxSpendPerHireUsdcStroops,
    int? maxSpendPerDayUsdcStroops,
  }) = _ToolFloatImpl;

  factory ToolFloat.fromJson(Map<String, dynamic> jsonSerialization) {
    return ToolFloat(
      agentWallet: jsonSerialization['agentWallet'] as String?,
      trustline: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['trustline'],
      ),
      balanceUsdcStroops: jsonSerialization['balanceUsdcStroops'] as int,
      maxSpendPerHireUsdcStroops:
          jsonSerialization['maxSpendPerHireUsdcStroops'] as int?,
      maxSpendPerDayUsdcStroops:
          jsonSerialization['maxSpendPerDayUsdcStroops'] as int?,
    );
  }

  /// The agent's custodied wallet, or null before a deploy creates it.
  String? agentWallet;

  /// Whether the wallet has a USDC trustline. Without one it holds nothing.
  bool trustline;

  /// USDC a tool payment can take now, in stroops: the trustline balance
  /// less what open offers hold back, and 0 when the trustline is missing
  /// or not authorized.
  int balanceUsdcStroops;

  /// `max_spend_per_hire` of the deployed version, or null when it has no
  /// tools or its budget no longer fits the server's ceilings.
  int? maxSpendPerHireUsdcStroops;

  /// `max_spend_per_day` of the deployed version, under the same rule.
  int? maxSpendPerDayUsdcStroops;

  /// Returns a shallow copy of this [ToolFloat]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ToolFloat copyWith({
    String? agentWallet,
    bool? trustline,
    int? balanceUsdcStroops,
    int? maxSpendPerHireUsdcStroops,
    int? maxSpendPerDayUsdcStroops,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ToolFloat',
      if (agentWallet != null) 'agentWallet': agentWallet,
      'trustline': trustline,
      'balanceUsdcStroops': balanceUsdcStroops,
      if (maxSpendPerHireUsdcStroops != null)
        'maxSpendPerHireUsdcStroops': maxSpendPerHireUsdcStroops,
      if (maxSpendPerDayUsdcStroops != null)
        'maxSpendPerDayUsdcStroops': maxSpendPerDayUsdcStroops,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ToolFloat',
      if (agentWallet != null) 'agentWallet': agentWallet,
      'trustline': trustline,
      'balanceUsdcStroops': balanceUsdcStroops,
      if (maxSpendPerHireUsdcStroops != null)
        'maxSpendPerHireUsdcStroops': maxSpendPerHireUsdcStroops,
      if (maxSpendPerDayUsdcStroops != null)
        'maxSpendPerDayUsdcStroops': maxSpendPerDayUsdcStroops,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ToolFloatImpl extends ToolFloat {
  _ToolFloatImpl({
    String? agentWallet,
    required bool trustline,
    required int balanceUsdcStroops,
    int? maxSpendPerHireUsdcStroops,
    int? maxSpendPerDayUsdcStroops,
  }) : super._(
         agentWallet: agentWallet,
         trustline: trustline,
         balanceUsdcStroops: balanceUsdcStroops,
         maxSpendPerHireUsdcStroops: maxSpendPerHireUsdcStroops,
         maxSpendPerDayUsdcStroops: maxSpendPerDayUsdcStroops,
       );

  /// Returns a shallow copy of this [ToolFloat]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ToolFloat copyWith({
    Object? agentWallet = _Undefined,
    bool? trustline,
    int? balanceUsdcStroops,
    Object? maxSpendPerHireUsdcStroops = _Undefined,
    Object? maxSpendPerDayUsdcStroops = _Undefined,
  }) {
    return ToolFloat(
      agentWallet: agentWallet is String? ? agentWallet : this.agentWallet,
      trustline: trustline ?? this.trustline,
      balanceUsdcStroops: balanceUsdcStroops ?? this.balanceUsdcStroops,
      maxSpendPerHireUsdcStroops: maxSpendPerHireUsdcStroops is int?
          ? maxSpendPerHireUsdcStroops
          : this.maxSpendPerHireUsdcStroops,
      maxSpendPerDayUsdcStroops: maxSpendPerDayUsdcStroops is int?
          ? maxSpendPerDayUsdcStroops
          : this.maxSpendPerDayUsdcStroops,
    );
  }
}
