import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'providers/app_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final provider = AppProvider();
  await provider.init(); // loads settings + SQLite data before first frame
  runApp(
    ChangeNotifierProvider<AppProvider>.value(
      value: provider,
      child: const SpendWiseApp(),
    ),
  );
}
