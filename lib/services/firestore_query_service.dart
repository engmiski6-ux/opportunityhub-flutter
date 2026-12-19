import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

Stream<QuerySnapshot<Map<String, dynamic>>> watchWithIndexFallback({
  required Query<Map<String, dynamic>> primary,
  required Query<Map<String, dynamic>> fallback,
}) {
  return Stream.multi((controller) {
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? subscription;
    var usedFallback = false;

    void listen(Query<Map<String, dynamic>> query,
        {required bool fallbackMode}) {
      subscription = query.snapshots().listen(
        controller.add,
        onError: (Object error, StackTrace stackTrace) {
          if (!fallbackMode &&
              !usedFallback &&
              error is FirebaseException &&
              error.code == 'failed-precondition') {
            usedFallback = true;
            subscription?.cancel();
            listen(fallback, fallbackMode: true);
            return;
          }
          controller.addError(
            StateError('Firestore data could not be loaded.'),
            stackTrace,
          );
        },
        onDone: controller.close,
      );
    }

    listen(primary, fallbackMode: false);
    controller.onCancel = () => subscription?.cancel();
  });
}
