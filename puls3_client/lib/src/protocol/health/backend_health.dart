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

/// Basic backend health information exposed to generated clients.
abstract class BackendHealth
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  BackendHealth._({
    required this.version,
    this.networkPassphrase,
  });

  factory BackendHealth({
    required String version,
    String? networkPassphrase,
  }) = _BackendHealthImpl;

  factory BackendHealth.fromJson(Map<String, dynamic> jsonSerialization) {
    return BackendHealth(
      version: jsonSerialization['version'] as String,
      networkPassphrase: jsonSerialization['networkPassphrase'] as String?,
    );
  }

  /// The running puls3 application version.
  String version;

  /// The passphrase of the Stellar network this server works on, so a client
  /// can stop before it sends anything to a server of another network (#620).
  /// Null only from a server older than this field.
  String? networkPassphrase;

  /// Returns a shallow copy of this [BackendHealth]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  BackendHealth copyWith({
    String? version,
    String? networkPassphrase,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'BackendHealth',
      'version': version,
      if (networkPassphrase != null) 'networkPassphrase': networkPassphrase,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'BackendHealth',
      'version': version,
      if (networkPassphrase != null) 'networkPassphrase': networkPassphrase,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _BackendHealthImpl extends BackendHealth {
  _BackendHealthImpl({
    required String version,
    String? networkPassphrase,
  }) : super._(
         version: version,
         networkPassphrase: networkPassphrase,
       );

  /// Returns a shallow copy of this [BackendHealth]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  BackendHealth copyWith({
    String? version,
    Object? networkPassphrase = _Undefined,
  }) {
    return BackendHealth(
      version: version ?? this.version,
      networkPassphrase: networkPassphrase is String?
          ? networkPassphrase
          : this.networkPassphrase,
    );
  }
}
