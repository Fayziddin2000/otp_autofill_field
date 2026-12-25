// Apps that haven't moved to `material_ui` yet must keep working.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:otp_autofill_field/otp_autofill_field.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('legacy material host dark=$dark', (t) async {
      final done = <String>[];
      late ResolvedAutoOtpTheme seen;
      final theme = ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00AA00),
          brightness: dark ? Brightness.dark : Brightness.light,
        ),
      );
      await t.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Column(
              children: [
                Builder(
                  builder: (context) => Localizations.override(
                    context: context,
                    locale: const Locale('uz'),
                    child: AutoOtpField(
                      length: 4,
                      autoStart: false,
                      onCompleted: done.add,
                      cellBuilder: (c, s) {
                        seen = s.theme;
                        return const SizedBox(width: 20, height: 20);
                      },
                    ),
                  ),
                ),
                OtpResendTimer(
                  onResend: () {},
                  duration: const Duration(seconds: 1),
                ),
              ],
            ),
          ),
        ),
      );
      expect(t.takeException(), isNull);
      await t.enterText(find.byType(EditableText), '1234');
      await t.pump(const Duration(seconds: 2));
      expect(t.takeException(), isNull);
      expect(done, ['1234']);
      expect(find.text('Resend code'), findsOneWidget);
      expect(seen.textStyle.color, theme.colorScheme.onSurface);
      await t.tap(find.text('Resend code'));
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.text('Resend code in 0:01'), findsOneWidget);
      expect(
        seen.focusedBorder,
        theme.colorScheme.primary,
        reason: 'theme inherited',
      );
    });
  }
}
