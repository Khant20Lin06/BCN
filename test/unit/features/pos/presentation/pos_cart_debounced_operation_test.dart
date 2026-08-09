import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:erpnext_mobile/features/pos/presentation/controllers/pos_cart_debounced_operation.dart';

void main() {
  group('PosCartDebouncedOperation', () {
    test('runs only the latest operation after the debounce delay', () async {
      final PosCartDebouncedOperation operation = PosCartDebouncedOperation(
        delay: const Duration(milliseconds: 20),
      );
      final List<int> invokedRevisions = <int>[];

      operation.schedule((int revision) async {
        invokedRevisions.add(revision);
      });
      operation.schedule((int revision) async {
        invokedRevisions.add(revision);
      });

      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(invokedRevisions, <int>[2]);
      operation.dispose();
    });

    test(
      'invalidates an in-flight response when a newer operation is queued',
      () async {
        final PosCartDebouncedOperation operation = PosCartDebouncedOperation(
          delay: Duration.zero,
        );
        final Completer<void> firstOperationStarted = Completer<void>();
        final Completer<void> allowFirstOperationToFinish = Completer<void>();
        var firstResponseWasCurrent = true;

        operation.schedule((int revision) async {
          firstOperationStarted.complete();
          await allowFirstOperationToFinish.future;
          firstResponseWasCurrent = operation.isCurrent(revision);
        });

        await firstOperationStarted.future;
        operation.schedule((int _) async {});
        allowFirstOperationToFinish.complete();

        await Future<void>.delayed(Duration.zero);

        expect(firstResponseWasCurrent, isFalse);
        operation.dispose();
      },
    );
  });
}
