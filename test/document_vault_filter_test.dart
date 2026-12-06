import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gri_app/providers/gri_provider.dart';
import 'package:gri_app/screens/document_vault_screen.dart';
import 'package:gri_app/services/official_catalog_service.dart';
import 'package:gri_app/services/seed_data_service.dart';
import 'package:gri_app/utils/gri_colors.dart';

/// Regression tests for the Document Vault category chips.
///
/// The catalogue stores singular machine categories ("syllabus",
/// "examination", "regulation") while the UI chips are plural human labels
/// ("CBCS Syllabus", "Examinations", "Regulations"). The drawer deep-links into
/// the vault with those labels, so a mismatch made perfectly valid categories
/// show "No documents found". These tests lock in the normalisation behaviour.
Future<void> _pumpVault(WidgetTester tester, String? category) async {
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => GriProvider(),
      child: MaterialApp(
        theme: GriColors.lightTheme,
        home: DocumentVaultScreen(initialCategory: category),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await SeedDataService.instance.loadSeedData();
    await OfficialCatalogService.instance.ensureLoaded();
  });

  for (final category in <String>[
    'CBCS Syllabus',
    'Examinations',
    'Regulations',
    'Admissions',
    'Research',
    'Welfare',
  ]) {
    testWidgets('vault category "$category" returns documents', (tester) async {
      await _pumpVault(tester, category);

      expect(
        find.text('No documents found'),
        findsNothing,
        reason: 'Category chip "$category" matched zero documents.',
      );
      expect(find.byType(ListTile), findsWidgets);
    });
  }

  testWidgets('vault "All" shows the full catalogue', (tester) async {
    await _pumpVault(tester, 'All');
    expect(find.text('No documents found'), findsNothing);
    expect(find.byType(ListTile), findsWidgets);
  });

  testWidgets('vault unknown category shows the empty state honestly',
      (tester) async {
    await _pumpVault(tester, 'Nonexistent Department 2099');
    expect(find.text('No documents found'), findsOneWidget);
  });
}
