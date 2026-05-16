import 'package:otp_autofill_field/otp_autofill_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart';

/// Renders the widget to `screenshots/otp_field.png` for the README.
/// Regenerate with: `flutter test --update-goldens test/golden_test.dart`
void main() {
  testWidgets('README screenshot', tags: 'golden', (tester) async {
    await loadAppFonts(); // real fonts so text isn't placeholder boxes
    await tester.binding.setSurfaceSize(const Size(420, 540));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final controller = AutoOtpController(code: '1276');

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          useMaterial3: true,
        ),
        home: Scaffold(
          appBar: AppBar(title: const Text('otp_autofill_field')),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Enter the 6-digit code',
                      style: TextStyle(fontSize: 18)),
                  const SizedBox(height: 24),
                  AutoOtpField(
                    length: 6,
                    controller: controller,
                    autoStart: false,
                    autoFocus: false,
                  ),
                  const SizedBox(height: 24),
                  const Text('Auto-filled from SMS on Android',
                      style: TextStyle(color: Colors.black54)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/otp_field.png'),
    );

    controller.dispose();
  });
}
