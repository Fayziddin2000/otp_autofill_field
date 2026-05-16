import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart';
import 'package:otp_autofill_field/otp_autofill_field.dart';

/// Renders the README screenshots. These are *rendered* (golden), not device
/// captures — reproducible and CI-skippable.
/// Regenerate: `flutter test --update-goldens test/golden_test.dart`
void main() {
  Future<void> shot(
    WidgetTester tester,
    String path, {
    required bool ios,
    required String code,
    required String caption,
    AutoOtpTheme theme = const AutoOtpTheme(),
    bool error = false,
    OtpCellBuilder? cellBuilder,
    OtpSeparatorBuilder? separatorBuilder,
  }) async {
    await loadAppFonts();
    await tester.binding.setSurfaceSize(const Size(390, 360));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final controller = AutoOtpController(code: code);
    if (error) controller.triggerError();

    final seed = ios ? const Color(0xFF0A84FF) : Colors.indigo;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: seed),
          // Keep Android (Roboto) typography: the only font the test
          // harness has. The field renders identically on both platforms
          // (it is custom-drawn); the iOS difference is OS keyboard
          // autofill behavior, conveyed here via accent + caption.
          platform: TargetPlatform.android,
          useMaterial3: true,
        ),
        home: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Container(
                  height: 48,
                  alignment: ios ? Alignment.center : Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(ios ? 'Verify' : 'otp_autofill_field',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w600)),
                ),
                const Divider(height: 1),
                const Spacer(),
                Text(caption, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 20),
                AutoOtpField(
                  length: 6,
                  controller: controller,
                  autoStart: false,
                  autoFocus: false,
                  theme: theme,
                  cellBuilder: cellBuilder,
                  separatorBuilder: separatorBuilder,
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
    // Settle the shake (400ms) + digit entry animation (150ms) and let the
    // loaded fonts take effect, so nothing is captured mid-animation or as
    // placeholder glyphs.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../$path'));
    controller.dispose();
  }

  group('screenshots', () {
    // Hero (kept for the top of the README).
    testWidgets('hero', tags: 'golden', (t) async {
      await shot(t, 'screenshots/otp_field.png',
          ios: false, code: '1276', caption: 'Enter the 6-digit code');
    });

    // ---- Android (Material) ----
    testWidgets('android/default', tags: 'golden', (t) async {
      await shot(t, 'screenshots/android/01_default.png',
          ios: false, code: '', caption: 'Enter the 6-digit code');
    });
    testWidgets('android/filled', tags: 'golden', (t) async {
      await shot(t, 'screenshots/android/02_autofilled.png',
          ios: false, code: '482913', caption: 'Auto-filled from SMS');
    });
    testWidgets('android/custom', tags: 'golden', (t) async {
      await shot(
        t,
        'screenshots/android/03_custom.png',
        ios: false,
        code: '5063',
        caption: 'Custom cellBuilder + separator',
        separatorBuilder: (_, i) => const SizedBox(width: 6),
        cellBuilder: (context, s) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 46,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: s.isFilled
                ? const LinearGradient(
                    colors: [Color(0xFF5B6CFF), Color(0xFF9B5BFF)])
                : null,
            border: Border.all(
              color: s.isActive ? const Color(0xFF5B6CFF) : Colors.black26,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(s.character,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: s.isFilled ? Colors.white : Colors.black54)),
        ),
      );
    });

    // ---- iOS (Cupertino-styled) ----
    testWidgets('ios/default', tags: 'golden', (t) async {
      await shot(t, 'screenshots/ios/01_default.png',
          ios: true,
          code: '',
          caption: 'Enter the code from Messages',
          theme: const AutoOtpTheme(
            shape: AutoOtpShape.box,
            borderRadius: 12,
          ));
    });
    testWidgets('ios/filled', tags: 'golden', (t) async {
      await shot(t, 'screenshots/ios/02_filled.png',
          ios: true,
          code: '739204',
          caption: 'Filled via keyboard one-time-code',
          theme: const AutoOtpTheme(borderRadius: 12));
    });
    testWidgets('ios/error', tags: 'golden', (t) async {
      await shot(t, 'screenshots/ios/03_error.png',
          ios: true,
          code: '739204',
          error: true,
          caption: 'Wrong code — error state',
          theme: const AutoOtpTheme(borderRadius: 12));
    });
  });
}
