import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_widget.dart';
import 'bootstrap.dart';

Future<void> main() async {
  final container = await bootstrapContainer();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const InventoryApp(),
    ),
  );
}
