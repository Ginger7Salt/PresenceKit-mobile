import 'backend_transport.dart';

/// One MCP capability entry as reported by the user-side read-only
/// endpoint `GET /capabilities/mcp` (never the admin-only `/settings/mcp`).
class McpCapability {
  const McpCapability({
    required this.id,
    required this.name,
    required this.connected,
    this.description = '',
  });

  final String id;
  final String name;
  final bool connected;
  final String description;

  static McpCapability? fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? json['name'] ?? '').toString();
    if (id.isEmpty) return null;
    return McpCapability(
      id: id,
      name: (json['name'] ?? id).toString(),
      connected: json['connected'] == true || json['status'] == 'connected',
      description: (json['description'] ?? '').toString(),
    );
  }
}

/// User-side capability status endpoints (Phase 3.1).
mixin BackendCapabilityApi on BackendTransportCore {
  /// Returns null when the endpoint is unavailable (backend not deployed
  /// yet, 404, network error) so callers can degrade to an honest empty
  /// state instead of inventing connection states.
  Future<List<McpCapability>?> fetchMcpCapabilities({
    required String token,
  }) async {
    try {
      final result = await requestInternal('/capabilities/mcp', token: token);
      final raw = result['capabilities'] ?? result['items'] ?? result['mcp'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((item) => McpCapability.fromJson(Map<String, dynamic>.from(item)))
          .whereType<McpCapability>()
          .toList(growable: false);
    } catch (_) {
      return null;
    }
  }
}
