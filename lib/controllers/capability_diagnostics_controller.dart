import 'package:flutter/foundation.dart';
import '../models/app_models.dart';
import '../models/backend_exception.dart';
import '../models/screen_context.dart';

class CapabilityDiagnosticsController extends ChangeNotifier {
  CapabilityDiagnosticsController({
    required this.loadBehaviorStatus,
    required this.fetchDiagnostics,
    required this.capture,
    required this.push,
    required this.run,
  });
  final Future<BehaviorDecisionStatus> Function() loadBehaviorStatus;
  final Future<BackendDiagnostics> Function() fetchDiagnostics;
  final Future<ScreenContextSnapshot?> Function() capture;
  final Future<void> Function(ScreenContextSnapshot) push;
  final Future<void> Function(Future<void> Function()) run;
  bool disposed = false;
  ScreenContextSnapshot? screenSnapshot;
  BehaviorDecisionStatus? behaviorStatus;
  String? behaviorStatusError;
  bool loadingBehaviorStatus = false;
  BackendDiagnostics? diagnostics;
  String? diagnosticsError;
  bool loadingDiagnostics = false;
  void update(VoidCallback change) {
    if (disposed) return;
    change();
    notifyListeners();
  }

  Future<void> captureScreen() => run(() async {
    final snapshot = await capture();
    if (!disposed) update(() => screenSnapshot = snapshot);
  });
  Future<void> pushScreen() async {
    final snapshot = screenSnapshot;
    if (snapshot != null) await run(() => push(snapshot));
  }

  Future<void> refreshBehavior() async {
    if (loadingBehaviorStatus) return;
    update(() {
      loadingBehaviorStatus = true;
      behaviorStatusError = null;
    });
    try {
      final status = await loadBehaviorStatus();
      if (!disposed) update(() => behaviorStatus = status);
    } on BackendException catch (e) {
      if (!disposed) update(() => behaviorStatusError = e.message);
    } catch (e) {
      if (!disposed) update(() => behaviorStatusError = e.toString());
    } finally {
      if (!disposed) update(() => loadingBehaviorStatus = false);
    }
  }

  Future<void> refreshDiagnostics() async {
    if (loadingDiagnostics) return;
    update(() {
      loadingDiagnostics = true;
      diagnosticsError = null;
    });
    try {
      final d = await fetchDiagnostics();
      if (!disposed) update(() => diagnostics = d);
    } on BackendException catch (e) {
      if (!disposed) update(() => diagnosticsError = e.message);
    } catch (e) {
      if (!disposed) update(() => diagnosticsError = e.toString());
    } finally {
      if (!disposed) update(() => loadingDiagnostics = false);
    }
  }

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}
