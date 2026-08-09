import 'dart:async';

/// Schedules a cart-side asynchronous operation after a quiet period.
///
/// Each scheduled operation receives a monotonically increasing revision.
/// Call [isCurrent] after awaiting network work before applying its result so
/// a response produced for an older cart state cannot overwrite a newer one.
class PosCartDebouncedOperation {
  PosCartDebouncedOperation({required this.delay});

  final Duration delay;

  Timer? _timer;
  int _revision = 0;
  bool _isDisposed = false;

  int get revision => _revision;

  bool isCurrent(int revision) => !_isDisposed && revision == _revision;

  void schedule(Future<void> Function(int revision) operation) {
    if (_isDisposed) {
      return;
    }

    final int nextRevision = ++_revision;
    _timer?.cancel();
    _timer = Timer(delay, () {
      _timer = null;
      unawaited(operation(nextRevision));
    });
  }

  /// Invalidates any pending timer and every in-flight operation result.
  void invalidate() {
    _revision++;
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    _isDisposed = true;
    invalidate();
  }
}
