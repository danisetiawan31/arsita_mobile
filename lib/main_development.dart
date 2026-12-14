import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'config/dependencies.dart';

/// Development entry point using fake repositories.
void main() {
  runApp(
    MultiProvider(providers: providersDevelopment, child: const ArsitaApp()),
  );
}
