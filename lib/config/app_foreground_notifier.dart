import 'package:flutter/foundation.dart';

/// Tracks whether the app currently has foreground focus, updated by the single
/// app-level [AppLifecycleListener].
class AppForegroundNotifier extends ValueNotifier<bool> {
  AppForegroundNotifier({bool initialValue = true}) : super(initialValue);
}
