import 'package:otp_autofill_field/otp_autofill_field.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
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

  testWidgets('renders and reports completion once, de-duped', (tester) async {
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

  testWidgets('OS keyboard autofill (direct textController write) completes', (
    tester,
  ) async {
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

  group('OtpResendTimer', () {
    test('controller initial state and stop()', () {
      final c = OtpResendController(duration: const Duration(seconds: 2));
      expect(c.remaining, const Duration(seconds: 2));
      expect(c.isRunning, isFalse);
      expect(c.canResend, isFalse); // not started yet
      c.start();
      expect(c.isRunning, isTrue);
      c.stop();
      expect(c.isRunning, isFalse);
      expect(c.canResend, isTrue);
      c.dispose();
    });

    testWidgets('shows countdown then a working resend action', (tester) async {
      var resends = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OtpResendTimer(
              duration: const Duration(seconds: 3),
              onResend: () => resends++,
            ),
          ),
        ),
      );

      expect(find.textContaining('Resend code in'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Resend code'), findsNothing);

      await tester.pump(const Duration(seconds: 3));
      await tester.pump();

      final button = find.widgetWithText(TextButton, 'Resend code');
      expect(button, findsOneWidget);

      await tester.tap(button);
      await tester.pump();
      expect(resends, 1);
      // Cooldown restarted after resend.
      expect(find.textContaining('Resend code in'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('custom builders are used', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OtpResendTimer(
              duration: const Duration(seconds: 2),
              onResend: () {},
              builder: (_, r) => Text('wait ${r.inSeconds}'),
              resendBuilder: (_, resend) =>
                  ElevatedButton(onPressed: resend, child: const Text('AGAIN')),
            ),
          ),
        ),
      );
      expect(find.textContaining('wait '), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('AGAIN'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });
  });

  testWidgets('cellBuilder + separatorBuilder are honoured', (tester) async {
    final controller = AutoOtpController(code: '12');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AutoOtpField(
            length: 4,
            autoStart: false,
            autoFocus: false,
            controller: controller,
            separatorBuilder: (_, i) => const Text('-'),
            cellBuilder: (_, s) => SizedBox(
              width: 30,
              child: Text(
                s.character.isEmpty ? '_' : s.character,
                key: ValueKey('cell${s.index}'),
              ),
            ),
          ),
        ),
      ),
    );

    // 4 custom cells: "1", "2", "_", "_"
    expect(find.byKey(const ValueKey('cell0')), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('_'), findsNWidgets(2));
    // 3 separators between 4 cells.
    expect(find.text('-'), findsNWidgets(3));

    controller.dispose();
  });

  testWidgets('still works when the SMS Retriever native side fails', (
    tester,
  ) async {
    // Make every native call blow up the way a missing plugin / absent
    // Google Play Services would.
    const methods = MethodChannel('otp_autofill_field/methods');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      methods,
      (_) async => throw PlatformException(code: 'unavailable'),
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        methods,
        null,
      ),
    );

    final controller = AutoOtpController();
    String? completed;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AutoOtpField(
            length: 4,
            autoStart: true, // tries (and fails) to arm the retriever
            autoFocus: false,
            controller: controller,
            onCompleted: (v) => completed = v,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Native failed, but the field is still a fully working OTP input.
    expect(tester.takeException(), isNull);
    controller.setCode('4321', maxLength: 4);
    await tester.pump();
    expect(completed, '4321');

    controller.dispose();
  });

  testWidgets('does not overflow in a very narrow box', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 120, // far too narrow for 6 default cells
              child: AutoOtpField(
                length: 6,
                autoStart: false,
                autoFocus: false,
              ),
            ),
          ),
        ),
      ),
    );
    // Would be a RenderFlex overflow without the FittedBox.
    expect(tester.takeException(), isNull);
  });

  testWidgets('external controller is not disposed by the field', (
    tester,
  ) async {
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
