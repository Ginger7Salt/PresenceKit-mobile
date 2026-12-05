import 'package:flutter/foundation.dart';

import '../services/api/capability_api.dart';
import '../services/backend_client.dart';

/// Drives the read-only MCP status grid on the Together page (Phase 3.1).
/// Holds no fake data: before the first successful load, and whenever the
/// backend endpoint is unavailable, [capabilities] stays null and the UI
/// shows the honest unavailable state.
class CapabilityStatusController extends ChangeNotifier {
  CapabilityStatusController({required this.backend, required this.token});

  final BackendClient Function() backend;
  final String Function() token;

  List<McpCapability>? capabilities;
  bool loading = false;
  bool _loaded = false;

  Future<void> load() async {
    if (loading || _loaded) return;
    loading = true;
    notifyListeners();
    capabilities = await backend().fetchMcpCapabilities(token: token());
    _loaded = true;
    loading = false;
    notifyListeners();
  }
}
