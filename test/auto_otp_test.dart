import 'package:otp_autofill_field/otp_autofill_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AutoOtpController', () {
    test('setCode clamps to maxLength', () {
      final c = AutoOtpController();
      c.setCode('1234567890', maxLength: 6);
      expect(c.code, '123456');
      c.dispose();
    });

    test('setCode is a no-op when unchanged', () {
      final c = AutoOtpController(code: '111');
      var notified = 0;
      c.addListener(() => notified++);
      c.setCode('111');
      expect(notified, 0);
      c.dispose();
    });

    test('triggerError sets error + bumps shake; typing clears error', () {
      final c = AutoOtpController(code: '12');
      expect(c.hasError, isFalse);
      final tick0 = c.shakeTick;
      c.triggerError();
      expect(c.hasError, isTrue);
      expect(c.shakeTick, tick0 + 1);
      c.setCode('123'); // user types
      expect(c.hasError, isFalse);
      c.dispose();
    });

    test('clearCode empties and clears error', () {
      final c = AutoOtpController(code: '999')..triggerError();
      c.clearCode();
      expect(c.code, isEmpty);
      expect(c.hasError, isFalse);
      c.dispose();
    });
  });

  testWidgets('renders and reports completion once, de-duped',
      (tester) async {
    final controller = AutoOtpController();
    final completed = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AutoOtpField(
            length: 4,
            autoStart: false,
            autoFocus: false,
            controller: controller,
            onCompleted: completed.add,
          ),
        ),
      ),
    );
    expect(find.byType(AutoOtpField), findsOneWidget);

    controller.setCode('1234', maxLength: 4);
    await tester.pump();
    controller.setCode('1234', maxLength: 4); // same again
    await tester.pump();
    expect(completed, ['1234']);

    controller.setCode('12', maxLength: 4);
    await tester.pump();
    controller.setCode('1234', maxLength: 4); // refill → refires
    await tester.pump();
    expect(completed, ['1234', '1234']);

    controller.dispose();
  });

  testWidgets('OS keyboard autofill (direct textController write) completes',
      (tester) async {
    final controller = AutoOtpController();
    String? completed;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AutoOtpField(
            length: 4,
            autoStart: false,
            autoFocus: false,
            controller: controller,
            onCompleted: (v) => completed = v,
          ),
        ),
      ),
    );

    // Simulate the OS autofilling the hidden field in one shot — this writes
    // straight to the TextEditingController, the path that previously slipped
    // past the child widget's private listener.
    controller.textController.text = '9876';
    await tester.pump();
    expect(completed, '9876');

    controller.dispose();
  });

  testWidgets('external controller is not disposed by the field',
      (tester) async {
    final controller = AutoOtpController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AutoOtpField(
            autoStart: false,
            autoFocus: false,
            controller: controller,
          ),
        ),
      ),
    );
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    expect(() => controller.code, returnsNormally);
    controller.dispose();
  });
}
