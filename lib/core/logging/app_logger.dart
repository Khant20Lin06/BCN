import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talker_flutter/talker_flutter.dart';

final appLoggerProvider = Provider<Talker>((ref) {
  return TalkerFlutter.init(
    settings: TalkerSettings(
      // Limit in-memory log history to reduce data exposure from heap dumps.
      // Release builds keep a minimal tail for crash-reporting context only.
      maxHistoryItems: kDebugMode ? 500 : 50,
      // Disable console output in release to prevent leaking data into
      // device logs accessible via logcat / Console.
      useConsoleLogs: kDebugMode,
      enabled: true,
    ),
  );
});
