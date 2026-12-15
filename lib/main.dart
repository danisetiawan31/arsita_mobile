import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'config/dependencies.dart';

/// Production/remote entry point using remote API providers.
void main() {
  runApp(MultiProvider(providers: providersRemote, child: const ArsitaApp()));
}
