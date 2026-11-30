import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/src/imports/data/column_mapping.dart';
import 'package:lead_tracker/src/imports/data/import_preview.dart';
import 'package:lead_tracker/src/imports/data/spreadsheet.dart';
import 'package:lead_tracker/src/imports/providers/import_flow_provider.dart';
import 'package:lead_tracker/src/imports/ui/sections/import_done_section.dart';
import 'package:lead_tracker/src/imports/ui/sections/import_review_section.dart';
import 'package:lead_tracker/src/theme/app_theme.dart';

import 'fixtures.dart';

void main() {
  testWidgets('review shows counts, choices, and the import button', (
    tester,
  ) async {
    // Tall screen: the row list sits under the summary cards.
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final workbook = parseSpreadsheet(
      csvBytes(
        'Name,Phone\nAsha,9876543210\nUnknown,12345\nSaved,9000000001\n,1\n',
      ),
      SpreadsheetFormat.csv,
    );
    final sheet = workbook.sheets.single;
    final mapping = ColumnMapping.guess(sheet.headers);
    final step = ImportReview(
      mappingStep: ImportMapping(
        fileName: 'x.csv',
        workbook: workbook,
        sheetIndex: 0,
        mapping: mapping,
      ),
      preview: analyzeImport(
        ImportRequest(
          sheet: sheet,
          mapping: mapping,
          countryCode: '+91',
          existingNamesByPhone: const {
            '+919000000001': ['Dev'],
          },
          fileName: 'x.csv',
        ),
      ),
      options: const ImportOptions(),
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: Scaffold(body: ImportReviewSection(step: step)),
        ),
      ),
    );

    expect(find.text('Ready to import'), findsOneWidget);
    expect(find.text("Number can't be recognised"), findsOneWidget);
    expect(find.text('Number already saved'), findsOneWidget);
    expect(find.text('Missing name or phone (skipped)'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsNWidgets(2));
    expect(find.text('Import 1 lead'), findsOneWidget);
    expect(find.textContaining('Already saved as Dev'), findsOneWidget);
    expect(find.text('Step 3 of 3'), findsOneWidget);

    // Row filters: 4 rows; 1 valid, 2 need a look, 1 skipped.
    expect(find.text('All 4'), findsOneWidget);
    await tester.ensureVisible(find.text('Skipped 1'));
    await tester.tap(find.text('Skipped 1'));
    await tester.pump();
    expect(find.text('Asha'), findsNothing);
    expect(find.text('(no name)'), findsOneWidget);
    expect(find.text('Skipped'), findsOneWidget);

    await tester.ensureVisible(find.text('Needs a look 2'));
    await tester.tap(find.text('Needs a look 2'));
    await tester.pump();
    expect(find.textContaining('Already saved as Dev'), findsOneWidget);
    expect(find.text('(no name)'), findsNothing);
  });

  test('done screen explains skipped rows', () {
    expect(
      ImportDoneSection.describeSkipped(const {
        RowOutcome.fileDuplicate: 1,
        RowOutcome.invalid: 2,
        RowOutcome.existingDuplicate: 3,
      }),
      '1 repeated in the file · 2 missing name or phone · 3 already saved',
    );
  });

  test('preview counts what the options leave out', () {
    final workbook = parseSpreadsheet(
      csvBytes('Name,Phone\nAsha,9876543210\nUnknown,12345\n,1\n'),
      SpreadsheetFormat.csv,
    );
    final sheet = workbook.sheets.single;
    final preview = analyzeImport(
      ImportRequest(
        sheet: sheet,
        mapping: ColumnMapping.guess(sheet.headers),
        countryCode: '+91',
        existingNamesByPhone: const {},
        fileName: 'x.csv',
      ),
    );
    expect(preview.skippedByOutcome(const ImportOptions()), {
      RowOutcome.unrecognisedPhone: 1,
      RowOutcome.invalid: 1,
    });
    expect(
      preview.skippedByOutcome(
        const ImportOptions(includeUnrecognisedPhones: true),
      ),
      {RowOutcome.invalid: 1},
    );
  });
}
