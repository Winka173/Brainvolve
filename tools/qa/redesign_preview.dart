import 'package:cognivia/features/redesign/redesign_screens.dart';
import 'package:cognivia/features/redesign/redesign_theme.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Owner review build of the proposed redesign; not the shipped app.
void main() => runApp(const _RedesignPreview());

class _RedesignPreview extends StatefulWidget {
  const _RedesignPreview();

  @override
  State<_RedesignPreview> createState() => _RedesignPreviewState();
}

class _RedesignPreviewState extends State<_RedesignPreview> {
  var _dark = false;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Cognivia redesign preview',
    locale: const Locale('vi'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: redesignTheme(Brightness.light),
    darkTheme: redesignTheme(Brightness.dark),
    themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
    home: RedesignShell(onToggleTheme: () => setState(() => _dark = !_dark)),
  );
}
