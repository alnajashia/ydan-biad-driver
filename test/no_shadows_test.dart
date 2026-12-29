import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ydan_biad_driver/core/theme/app_theme.dart';

/// Standing rule (2026-12-28): no box shadow anywhere in the app.
/// Separation comes from borders; every Material elevation is 0.
void main() {
  group('no shadows', () {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      test('theme elevations are all zero (${theme.brightness})', () {
        expect(theme.colorScheme.shadow, Colors.transparent);
        expect(theme.appBarTheme.elevation, 0);
        expect(theme.appBarTheme.scrolledUnderElevation, 0);
        expect(theme.cardTheme.elevation, 0);
        expect(theme.cardTheme.shadowColor, Colors.transparent);
        expect(theme.dialogTheme.elevation, 0);
        expect(theme.bottomSheetTheme.elevation, 0);
        expect(theme.snackBarTheme.elevation, 0);
        expect(theme.navigationBarTheme.elevation, 0);
        expect(theme.popupMenuTheme.elevation, 0);
        expect(theme.drawerTheme.elevation, 0);
        expect(theme.bottomAppBarTheme.elevation, 0);
        expect(theme.searchViewTheme.elevation, 0);
        expect(theme.datePickerTheme.elevation, 0);

        final fab = theme.floatingActionButtonTheme;
        expect(fab.elevation, 0);
        expect(fab.focusElevation, 0);
        expect(fab.hoverElevation, 0);
        expect(fab.highlightElevation, 0);
        expect(fab.disabledElevation, 0);

        final menuStyle = theme.menuTheme.style!;
        expect(menuStyle.elevation!.resolve({}), 0);
        expect(menuStyle.shadowColor!.resolve({}), Colors.transparent);

        final dropdownStyle = theme.dropdownMenuTheme.menuStyle!;
        expect(dropdownStyle.elevation!.resolve({}), 0);
        expect(dropdownStyle.shadowColor!.resolve({}), Colors.transparent);

        final searchBar = theme.searchBarTheme;
        expect(searchBar.elevation!.resolve({}), 0);
        expect(searchBar.shadowColor!.resolve({}), Colors.transparent);
      });
    }

    test('lib source contains no BoxShadow and no nonzero elevation', () {
      final nonzeroElevation = RegExp(
        r'[Ee]levation:\s*(?:const WidgetStatePropertyAll\()?\s*(?!0[\s,)])[0-9]',
      );
      final offenders = <String>[];
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final source = entity.readAsStringSync();
        if (source.contains('BoxShadow') || source.contains('boxShadow')) {
          offenders.add('${entity.path}: BoxShadow');
        }
        if (nonzeroElevation.hasMatch(source)) {
          offenders.add('${entity.path}: nonzero elevation');
        }
      }
      expect(offenders, isEmpty);
    });
  });
}
