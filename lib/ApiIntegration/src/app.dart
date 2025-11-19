import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:statemanagement_project_02/ApiIntegration/src/ui/upload_screen.dart';

class ApiApp extends ConsumerWidget {
  const ApiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Flutter File Upload - Dio + Riverpod',
      theme: ThemeData(
        useMaterial3: true,
        primarySwatch: Colors.indigo,
        appBarTheme: const AppBarTheme(elevation: 2, centerTitle: true),
      ),
      home: const UploadScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
