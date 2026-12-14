import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

/// Runtime configuration indicating whether fake repositories are active.
@immutable
class AppConfig {
  const AppConfig({required this.useFakeRepositories});

  final bool useFakeRepositories;
}

/// Dependencies using fake/local repositories for development and demos.
List<SingleChildWidget> get providersDevelopment => [
  Provider<AppConfig>.value(value: const AppConfig(useFakeRepositories: true)),
];

/// Dependencies using remote API repositories for production.
List<SingleChildWidget> get providersRemote => [
  Provider<AppConfig>.value(value: const AppConfig(useFakeRepositories: false)),
];
