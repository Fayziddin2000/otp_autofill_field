import 'package:material_ui/material_ui.dart';

/// The theme of the host app, whichever Material library it uses.
///
/// Apps that still import the deprecated `package:flutter/material.dart` have
/// a different `Theme` type that `material_ui` can't see, so [Theme.of] would
/// silently return the default light theme there. In that case the colors are
/// derived from what the host's `MaterialApp`/`Scaffold` publish through the
/// widgets library, which both Material libraries share.
ThemeData hostThemeOf(BuildContext context) {
  if (context.findAncestorWidgetOfExactType<Theme>() != null) {
    return Theme.of(context);
  }
  final onSurface = DefaultTextStyle.of(context).style.color;
  final primary = DefaultSelectionStyle.of(context).cursorColor;
  final brightness = onSurface == null
      ? MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light
      : onSurface.computeLuminance() > 0.5
      ? Brightness.dark
      : Brightness.light;
  final base = ThemeData(brightness: brightness);
  return base.copyWith(
    colorScheme: base.colorScheme.copyWith(
      primary: primary,
      onSurface: onSurface,
    ),
  );
}

/// Gives `material_ui` widgets the ancestors they assert on.
///
/// Those are always missing under a legacy `package:flutter/material.dart`
/// app, whose own `Material` and localizations are different types.
class MaterialHost extends StatelessWidget {
  const MaterialHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final material = Material(type: MaterialType.transparency, child: child);
    final localizations = Localizations.of<MaterialLocalizations>(
      context,
      MaterialLocalizations,
    );
    if (localizations != null) return material;
    return Localizations.override(
      context: context,
      delegates: const [_FallbackLocalizationsDelegate()],
      child: material,
    );
  }
}

/// [DefaultMaterialLocalizations] for every locale, not only English. None of
/// its strings are shown by this package.
class _FallbackLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _FallbackLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      DefaultMaterialLocalizations.load(locale);

  @override
  bool shouldReload(_FallbackLocalizationsDelegate old) => false;
}
