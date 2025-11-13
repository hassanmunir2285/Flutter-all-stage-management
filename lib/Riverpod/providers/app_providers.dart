import 'package:riverpod/legacy.dart';
import 'package:riverpod/riverpod.dart';

final greetingProvider = Provider<String>((ref) => 'Welcome to Riverpod!');
final counterProvider = StateProvider<int>((ref) => 0);

final futureDataProvider = FutureProvider<String>((ref) async {
  await Future.delayed(const Duration(seconds: 2));
  return "Data fetched successfully ✅";
});
final streamDataProvider = StreamProvider<int>((ref) async* {
  for (var i = 1; i <= 5; i++) {
    await Future.delayed(const Duration(seconds: 1));
    yield i;
  }
});
