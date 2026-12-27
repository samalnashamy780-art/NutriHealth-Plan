import 'dart:io';

import 'package:admin/config/theme/admin_theme.dart';
import 'package:admin/core/api/api_consumer.dart';
import 'package:admin/shared/widgets/admin/library_export_button.dart';
import 'package:admin/shared/widgets/admin/library_export_path_controller.dart';
import 'package:admin/shared/widgets/admin/library_file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubExportApi implements ApiConsumer {
  final List<ApiRequest> requests = [];

  @override
  void setAccessToken(String token) {}

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    requests.add(request);
    return const ApiResponse(
      statusCode: 200,
      body: {
        'data': {
          'exported_at': '2026-12-28T00:00:00Z',
          'sections': ['nutrients'],
          'library': {
            'nutrients': [
              {'nutrient_code': 'PROT'},
            ],
          },
        },
      },
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('formats export file names as {table_name}_{YYYY-MM-DD}.json', () {
    final date = DateTime(2026, 12, 28);
    expect(
      buildLibraryExportFileName(section: 'nutrients', now: date),
      'nutrients_2026-12-28.json',
    );
    expect(
      buildLibraryExportFileName(section: 'health_conditions', now: date),
      'health_conditions_2026-12-28.json',
    );
    expect(
      buildLibraryExportFileName(section: 'data_sources', now: date),
      'data_sources_2026-12-28.json',
    );
  });

  testWidgets('split button main json part opens export dialog in Arabic', (
    tester,
  ) async {
    final api = _StubExportApi();
    final pathController = LibraryExportPathController();
    addTearDown(pathController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AdminTheme.dark,
        home: LibraryExportScope(
          apiConsumer: api,
          pathController: pathController,
          child: Scaffold(
            appBar: AppBar(
              actions: const [LibraryExportButton(section: 'nutrients')],
            ),
          ),
        ),
      ),
    );

    expect(find.text('json'), findsOneWidget);
    expect(find.byIcon(Icons.download), findsOneWidget);

    await tester.tap(find.text('json'));
    await tester.pumpAndSettle();

    expect(
      api.requests.single.path,
      '/staff/administration/library-export?section=nutrients',
    );
    expect(find.textContaining('تصدير المكتبة (JSON)'), findsOneWidget);
    expect(find.textContaining('PROT'), findsOneWidget);
    expect(find.text('نسخ'), findsOneWidget);
    expect(find.text('تصفح'), findsOneWidget);
    expect(find.text('تنزيل / حفظ'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  test('saveLibraryJsonFile writes JSON to disk', () async {
    final tempDir = await Directory.systemTemp.createTemp('nutri_export_disk_');
    try {
      final fileName = buildLibraryExportFileName(section: 'nutrients');
      final path = '${tempDir.path}${Platform.pathSeparator}$fileName';
      final savedPath = await saveLibraryJsonFile(
        pathOrName: path,
        content: '{"ok": true}',
      );
      expect(savedPath, path);
      expect(File(savedPath).existsSync(), isTrue);
      expect(await File(savedPath).readAsString(), '{"ok": true}');
    } finally {
      if (tempDir.existsSync()) await tempDir.delete(recursive: true);
    }
  });

  testWidgets('quick download saves directly to saved directory without dialog', (
    tester,
  ) async {
    final api = _StubExportApi();
    final pathController = LibraryExportPathController(
      initialDirectory: r'D:\saved_exports',
    );
    addTearDown(pathController.dispose);
    String? savedPath;
    String? savedContent;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AdminTheme.dark,
        home: LibraryExportScope(
          apiConsumer: api,
          pathController: pathController,
          child: Scaffold(
            appBar: AppBar(
              actions: [
                LibraryExportButton(
                  section: 'data_sources',
                  onSaveFile: ({
                    required String pathOrName,
                    required String content,
                  }) async {
                    savedPath = pathOrName;
                    savedContent = content;
                    return pathOrName;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.download));
    await tester.pumpAndSettle();

    // Dialog was NOT opened.
    expect(find.byType(AlertDialog), findsNothing);
    final expectedName = buildLibraryExportFileName(section: 'data_sources');
    expect(savedPath, endsWith(expectedName));
    expect(savedContent, contains('PROT'));
  });

  testWidgets('LibraryExportButton hides gracefully without scope', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: LibraryExportButton())),
    );

    expect(find.text('json'), findsNothing);
    expect(find.byIcon(Icons.download), findsNothing);
  });

  test('isValidSavePath rejects invalid Windows characters', () {
    expect(isValidSavePath(r'D:\exports\nutrients_2026-12-28.json'), isTrue);
    expect(isValidSavePath(''), isFalse);
    if (Platform.isWindows) {
      expect(isValidSavePath(r'D:\bad|name.json'), isFalse);
    }
  });
}
