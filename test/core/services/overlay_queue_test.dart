import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_game/core/services/overlay_queue.dart';

void main() {
  group('OverlayQueue', () {
    test(
      'runs normal overlays FIFO and exposes visibility while active',
      () async {
        final queue = OverlayQueue();
        final firstGate = Completer<void>();
        final order = <String>[];

        final first = queue.enqueue<Object?>(() async {
          order.add('first:start');
          await firstGate.future;
          order.add('first:end');
          return null;
        });
        final second = queue.enqueue<Object?>(() async {
          order.add('second');
          return null;
        });

        expect(queue.isVisible, isTrue);
        expect(order, ['first:start']);

        firstGate.complete();
        await Future.wait([first, second]);

        expect(order, ['first:start', 'first:end', 'second']);
        expect(queue.isVisible, isFalse);
        queue.dispose();
      },
    );

    test('priority overlays run before queued normal overlays', () async {
      final queue = OverlayQueue();
      final firstGate = Completer<void>();
      final resumeGate = Completer<void>();
      final order = <String>[];

      var interruptRequests = 0;
      var activePresentations = 0;
      final active = queue.enqueue<Object?>(
        () async {
          activePresentations++;
          order.add('active$activePresentations:start');
          if (activePresentations == 1) {
            await firstGate.future;
          } else {
            await resumeGate.future;
          }
          order.add('active$activePresentations:end');
          return null;
        },
        onPriorityRequest: () {
          interruptRequests++;
          if (!firstGate.isCompleted) {
            firstGate.complete();
            return true;
          }
          return false;
        },
      );
      final normal = queue.enqueue<Object?>(() async {
        order.add('normal');
        return null;
      });
      final priority = queue.enqueue<Object?>(() async {
        order.add('priority');
        return null;
      }, priority: true);

      expect(order, ['active1:start']);
      expect(interruptRequests, 1);

      await priority;
      await Future<void>.delayed(Duration.zero);
      expect(order, [
        'active1:start',
        'active1:end',
        'priority',
        'active2:start',
      ]);
      expect(queue.isVisible, isTrue);

      resumeGate.complete();
      await Future.wait([active, normal]);

      expect(order, [
        'active1:start',
        'active1:end',
        'priority',
        'active2:start',
        'active2:end',
        'normal',
      ]);
      expect(activePresentations, 2);
      expect(queue.isVisible, isFalse);
      queue.dispose();
    });

    test(
      'does not replay an overlay when its priority handler declines',
      () async {
        final queue = OverlayQueue();
        final activeGate = Completer<void>();
        final order = <String>[];
        var interruptRequests = 0;

        final normal = queue.enqueue<Object?>(
          () async {
            order.add('normal:start');
            await activeGate.future;
            order.add('normal:end');
            return null;
          },
          onPriorityRequest: () {
            interruptRequests++;
            return false;
          },
        );
        final priority = queue.enqueue<Object?>(() async {
          order.add('priority');
          return null;
        }, priority: true);

        activeGate.complete();
        await Future.wait([normal, priority]);

        expect(interruptRequests, 1);
        expect(order, ['normal:start', 'normal:end', 'priority']);
        queue.dispose();
      },
    );

    test('does not pre-empt an active priority overlay', () async {
      final queue = OverlayQueue();
      final activeGate = Completer<void>();
      final order = <String>[];
      var priorityInterruptRequests = 0;

      final activePriority = queue.enqueue<Object?>(
        () async {
          order.add('active-priority:start');
          await activeGate.future;
          order.add('active-priority:end');
          return null;
        },
        priority: true,
        onPriorityRequest: () {
          priorityInterruptRequests++;
          return true;
        },
      );
      final secondPriority = queue.enqueue<Object?>(() async {
        order.add('second-priority');
        return null;
      }, priority: true);

      expect(priorityInterruptRequests, 0);
      expect(order, ['active-priority:start']);
      activeGate.complete();
      await Future.wait([activePriority, secondPriority]);

      expect(order, [
        'active-priority:start',
        'active-priority:end',
        'second-priority',
      ]);
      queue.dispose();
    });

    test(
      'fails active and queued presenters when the queue is disposed',
      () async {
        final queue = OverlayQueue();
        final activeGate = Completer<void>();
        final active = queue.enqueue<Object?>(() async {
          await activeGate.future;
          return null;
        });
        final queued = queue.enqueue<Object?>(() async => null);
        final activeExpectation = expectLater(
          active,
          throwsA(isA<StateError>()),
        );
        final queuedExpectation = expectLater(
          queued,
          throwsA(isA<StateError>()),
        );

        queue.dispose();
        await Future.wait([activeExpectation, queuedExpectation]);
        activeGate.complete();
        await Future<void>.delayed(Duration.zero);
      },
    );

    test('rejects enqueue after disposal', () async {
      final queue = OverlayQueue()..dispose();
      await expectLater(
        queue.enqueue<Object?>(() async => null),
        throwsA(isA<StateError>()),
      );
    });

    test('continues draining after a presenter fails', () async {
      final queue = OverlayQueue();
      final order = <String>[];

      final failed = queue.enqueue<Object?>(() async {
        order.add('failed');
        throw StateError('overlay failed');
      });
      final next = queue.enqueue<Object?>(() async {
        order.add('next');
        return null;
      });

      await expectLater(failed, throwsA(isA<StateError>()));
      await next;
      expect(order, ['failed', 'next']);
      expect(queue.isVisible, isFalse);
      queue.dispose();
    });
  });
}
