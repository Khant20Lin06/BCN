import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:talker_flutter/talker_flutter.dart';

import '../../features/auth/domain/entities/session_entity.dart';
import '../logging/app_logger.dart';

final frappeRealtimeServiceProvider = Provider<FrappeRealtimeService>((Ref ref) {
  final FrappeRealtimeService service = FrappeRealtimeService(
    logger: ref.watch(appLoggerProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

class FrappeRealtimeEvent {
  const FrappeRealtimeEvent({
    required this.event,
    required this.doctype,
    required this.message,
    required this.raw,
  });

  final String event;
  final String doctype;
  final Map<String, dynamic> message;
  final dynamic raw;
}

class FrappeRealtimeService {
  FrappeRealtimeService({required Talker logger}) : _logger = logger;

  final Talker _logger;
  final StreamController<FrappeRealtimeEvent> _eventsController =
      StreamController<FrappeRealtimeEvent>.broadcast();
  final Map<String, int> _doctypeRefCounts = <String, int>{};

  io.Socket? _socket;
  SessionEntity? _session;
  bool _connected = false;
  bool _disposed = false;

  Stream<FrappeRealtimeEvent> eventsForDoctype(String doctype) {
    final String normalized = _normalizeDoctype(doctype);
    return _eventsController.stream.where(
      (FrappeRealtimeEvent event) => event.doctype == normalized,
    );
  }

  Future<void> syncSession(SessionEntity? session) async {
    if (_disposed) {
      return;
    }

    if (session == null) {
      _disconnect();
      _session = null;
      return;
    }

    final String baseUrl = session.baseUrl.trim();
    final String cookieHeader = session.cookieHeader.trim();
    if (_session != null &&
        _session!.baseUrl.trim() == baseUrl &&
        _session!.cookieHeader.trim() == cookieHeader &&
        _socket != null) {
      return;
    }

    _disconnect();
    _session = session;
    _connect();
  }

  Future<void> retainDoctype(String doctype) async {
    final String normalized = _normalizeDoctype(doctype);
    if (normalized.isEmpty) {
      return;
    }

    _doctypeRefCounts.update(
      normalized,
      (int count) => count + 1,
      ifAbsent: () => 1,
    );

    if (_connected) {
      _emitDoctypeSubscription(normalized, subscribe: true);
    }
  }

  Future<void> releaseDoctype(String doctype) async {
    final String normalized = _normalizeDoctype(doctype);
    if (normalized.isEmpty) {
      return;
    }

    final int? count = _doctypeRefCounts[normalized];
    if (count == null) {
      return;
    }

    if (count <= 1) {
      _doctypeRefCounts.remove(normalized);
      if (_connected) {
        _emitDoctypeSubscription(normalized, subscribe: false);
      }
      if (_doctypeRefCounts.isEmpty) {
        _disconnect();
      }
      return;
    }

    _doctypeRefCounts[normalized] = count - 1;
  }

  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _disconnect();
    unawaited(_eventsController.close());
  }

  void _connect() {
    final SessionEntity? session = _session;
    if (session == null || _disposed) {
      return;
    }

    final Uri baseUri = Uri.parse(session.baseUrl.trim());
    final String namespaceUrl = _buildNamespaceUrl(baseUri);
    final io.OptionBuilder optionBuilder = io.OptionBuilder()
        .setPath('/socket.io')
        .setTransports(<String>['websocket', 'polling'])
        .disableAutoConnect()
        .enableReconnection()
        .setExtraHeaders(<String, dynamic>{'Cookie': session.cookieHeader});

    final io.Socket socket = io.io(namespaceUrl, optionBuilder.build());
    _socket = socket;

    socket.onConnect((dynamic _) {
      _connected = true;
      _logger.debug('Realtime connected for ${session.username} -> $namespaceUrl');
      for (final MapEntry<String, int> entry in _doctypeRefCounts.entries) {
        if (entry.value > 0) {
          _emitDoctypeSubscription(entry.key, subscribe: true);
        }
      }
    });

    socket.onDisconnect((dynamic reason) {
      _connected = false;
      _logger.debug('Realtime disconnected: $reason');
    });

    socket.onConnectError((dynamic error) {
      _logger.error('Realtime connect error', error);
    });

    socket.onError((dynamic error) {
      _logger.error('Realtime socket error', error);
    });

    socket.on('list_update', (dynamic payload) {
      _handleEvent(eventName: 'list_update', payload: payload);
    });

    socket.connect();
  }

  void _disconnect() {
    final io.Socket? socket = _socket;
    _socket = null;
    _connected = false;
    if (socket == null) {
      return;
    }

    socket.off('list_update');
    socket.off('connect');
    socket.off('disconnect');
    socket.off('connect_error');
    socket.off('error');
    socket.disconnect();
    socket.dispose();
  }

  void _emitDoctypeSubscription(String doctype, {required bool subscribe}) {
    final io.Socket? socket = _socket;
    if (socket == null) {
      return;
    }

    final String eventName = subscribe
        ? 'doctype_subscribe'
        : 'doctype_unsubscribe';
    socket.emit(eventName, doctype);
  }

  void _handleEvent({
    required String eventName,
    required dynamic payload,
  }) {
    if (_disposed || _eventsController.isClosed) {
      return;
    }

    final Map<String, dynamic> message = _normalizeMessage(payload);
    final String? doctype = _resolveDoctype(message);
    if (doctype != null) {
      _eventsController.add(
        FrappeRealtimeEvent(
          event: eventName,
          doctype: doctype,
          message: message,
          raw: payload,
        ),
      );
      return;
    }

    final Iterable<String> activeDoctypes = _doctypeRefCounts.entries
        .where((MapEntry<String, int> entry) => entry.value > 0)
        .map((MapEntry<String, int> entry) => entry.key);

    for (final String activeDoctype in activeDoctypes) {
      _eventsController.add(
        FrappeRealtimeEvent(
          event: eventName,
          doctype: activeDoctype,
          message: message,
          raw: payload,
        ),
      );
    }
  }

  String _buildNamespaceUrl(Uri baseUri) {
    final String siteName = _resolveSiteName(baseUri);
    return Uri(
      scheme: baseUri.scheme,
      host: baseUri.host,
      port: baseUri.hasPort ? baseUri.port : null,
      pathSegments: <String>[siteName],
    ).toString();
  }

  String _resolveSiteName(Uri baseUri) {
    final List<String> segments = baseUri.pathSegments
        .where((String segment) => segment.trim().isNotEmpty)
        .toList(growable: false);
    if (segments.isNotEmpty) {
      return segments.first.trim();
    }
    return baseUri.host.trim();
  }

  String _normalizeDoctype(String doctype) => doctype.trim();

  Map<String, dynamic> _normalizeMessage(dynamic payload) {
    if (payload is Map<String, dynamic>) {
      return payload;
    }
    if (payload is Map) {
      return payload.map(
        (dynamic key, dynamic value) => MapEntry(key.toString(), value),
      );
    }
    if (payload is List && payload.isNotEmpty) {
      for (final dynamic candidate in payload) {
        if (candidate is Map<String, dynamic>) {
          return candidate;
        }
        if (candidate is Map) {
          return candidate.map(
            (dynamic key, dynamic value) => MapEntry(key.toString(), value),
          );
        }
      }
    }
    return const <String, dynamic>{};
  }

  String? _resolveDoctype(Map<String, dynamic> message) {
    final List<String?> candidates = <String?>[
      message['doctype'] as String?,
      message['dt'] as String?,
    ];

    for (final String? candidate in candidates) {
      final String normalized = (candidate ?? '').trim();
      if (normalized.isNotEmpty) {
        return normalized;
      }
    }

    return null;
  }
}

class DoctypeLiveRefreshBinding {
  DoctypeLiveRefreshBinding({
    required this.ref,
    required this.session,
    required this.doctype,
    required this.onRefresh,
    this.debounce = const Duration(milliseconds: 700),
  });

  final WidgetRef ref;
  final SessionEntity? session;
  final String doctype;
  final Future<void> Function() onRefresh;
  final Duration debounce;

  StreamSubscription<FrappeRealtimeEvent>? _subscription;
  Timer? _debounceTimer;
  FrappeRealtimeService? _service;
  bool _attached = false;
  bool _disposed = false;

  Future<void> attach() async {
    if (_disposed || _attached || session == null) {
      return;
    }

    _attached = true;
    final FrappeRealtimeService service = ref.read(frappeRealtimeServiceProvider);
    _service = service;

    await service.syncSession(session);
    await service.retainDoctype(doctype);
    _subscription = service.eventsForDoctype(doctype).listen((_) {
      _scheduleRefresh();
    });
  }

  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _debounceTimer?.cancel();
    unawaited(_subscription?.cancel());
    _subscription = null;
    final FrappeRealtimeService? service = _service;
    _service = null;
    if (service != null) {
      unawaited(service.releaseDoctype(doctype));
    }
  }

  void _scheduleRefresh() {
    if (_disposed) {
      return;
    }
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounce, () {
      if (_disposed) {
        return;
      }
      unawaited(onRefresh());
    });
  }
}
