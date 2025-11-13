import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:statemanagement_project_02/Riverpod/providers/app_providers.dart';

class AsyncPage extends ConsumerWidget {
  const AsyncPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final futureData = ref.watch(futureDataProvider);
    final streamData = ref.watch(streamDataProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Async Providers')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'FutureProvider Result:',
              style: TextStyle(fontSize: 18),
            ),
            futureData.when(
              data: (data) => Text(data),
              loading: () => const CircularProgressIndicator(),
              error: (e, _) => Text('Error: $e'),
            ),
            const SizedBox(height: 20),
            const Text(
              'StreamProvider Values:',
              style: TextStyle(fontSize: 18),
            ),
            streamData.when(
              data: (value) => Text('Stream Value: $value'),
              loading: () => const CircularProgressIndicator(),
              error: (e, _) => Text('Error: $e'),
            ),
          ],
        ),
      ),
    );
  }
}
