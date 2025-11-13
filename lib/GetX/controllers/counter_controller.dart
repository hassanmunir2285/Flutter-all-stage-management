import 'package:get/get.dart';

class CounterController extends GetxController {
  // RxInt makes this observable (reactive variable)
  var count = 0.obs;

  void increment() {
    count++;
  }

  void reset() {
    count.value = 0;
  }
}
