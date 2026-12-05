import 'package:flutter_test/flutter_test.dart';
import 'package:presencekit_mobile/pages/shell/route_view.dart';
import 'package:presencekit_mobile/pages/shell/shell_host.dart';
import 'package:presencekit_mobile/services/backend_client.dart';

/// Minimal RouteHost fake: ShellRouteView's controller lifecycle only
/// touches `backend` (lazily, never invoked here) and `requireAdminToken`.
/// Everything else falls through to noSuchMethod and would throw if the
/// view unexpectedly depended on it.
class _FakeRouteHost implements RouteHost {
  @override
  BackendClient get backend =>
      throw UnimplementedError('backend is not used by lifecycle tests');

  @override
  String Function() get requireAdminToken => () => 'test-token';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('ShellRouteView controller ownership (fe-hygiene-r2 S4)', () {
    test('controllers are created lazily and reused across accesses', () {
      final view = ShellRouteView(_FakeRouteHost());
      final studio = view.studioController;
      expect(identical(studio, view.studioController), isTrue);
      final capability = view.capabilityStatusController;
      expect(identical(capability, view.capabilityStatusController), isTrue);
      view.dispose();
    });

    test('dispose releases created controllers and is idempotent', () {
      final view = ShellRouteView(_FakeRouteHost());
      final studio = view.studioController;
      view.dispose();
      // A disposed ChangeNotifier rejects notifyListeners in debug builds;
      // setQuery notifies unconditionally.
      expect(() => studio.setQuery('x'), throwsAssertionError);
      // Second dispose must not throw or resurrect anything.
      view.dispose();
    });

    test('dispose before first use creates nothing and does not throw', () {
      final view = ShellRouteView(_FakeRouteHost());
      view.dispose();
      view.dispose();
    });

    test('access after dispose yields a fresh controller instance', () {
      final view = ShellRouteView(_FakeRouteHost());
      final first = view.studioController;
      view.dispose();
      final second = view.studioController;
      expect(identical(first, second), isFalse);
      view.dispose();
    });
  });
}
