// Regression coverage for the migration from the deprecated
// `package:flutter/material.dart` to `package:material_ui` / `package:cupertino_ui`
// (ORD-04). Each test exercises the real app configuration or real screens.
import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:ordino/src/app.dart';
import 'package:ordino/src/core/theme/app_theme.dart';
import 'package:ordino/src/data/http/api_client.dart';
import 'package:ordino/src/data/mailbox/mailbox_repository.dart';
import 'package:ordino/src/data/purchase_orders/purchase_order_repository.dart';
import 'package:ordino/src/domain/mail_message_detail.dart';
import 'package:ordino/src/domain/user_session.dart';
import 'package:ordino/src/presentation/screens/mailbox_detail_screen.dart';
import 'package:ordino/src/presentation/screens/purchase_order_form_screen.dart';
import 'package:ordino/src/presentation/unsaved_changes_guard.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _ivory = Color(0xFFF6F0E8);
const _brand = Color(0xFFB45F3B);
const _accent = Color(0xFF2F6B5F);
const _ink = Color(0xFF2B2118);

const _session = UserSession(
  token: 'token',
  username: 'root',
  fullName: 'Root User',
  email: 'root@mozart.local',
);

void main() {
  group('application startup', () {
    const secureStorageChannel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );

    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureStorageChannel, (call) async => null);
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(secureStorageChannel, null);
    });

    testWidgets(
      'boots with the Mozart theme and Croatian Material, Cupertino and '
      'widgets localizations',
      (tester) async {
        await tester.pumpWidget(const MozartMobileApp());
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final context = tester.element(find.byType(Scaffold).first);

        expect(Localizations.localeOf(context), const Locale('hr', 'HR'));

        final material = MaterialLocalizations.of(context);
        expect(material.okButtonLabel, 'U REDU');
        expect(material.cancelButtonLabel, 'Odustani');
        expect(material.backButtonTooltip, 'Natrag');

        final cupertino = CupertinoLocalizations.of(context);
        expect(cupertino.todayLabel, 'Danas');
        expect(cupertino.alertDialogLabel, 'Upozorenje');

        expect(Directionality.of(context), TextDirection.ltr);

        final theme = Theme.of(context);
        expect(theme.colorScheme.primary, _brand);
        expect(theme.scaffoldBackgroundColor, _ivory);
      },
    );
  });

  group('material theme', () {
    testWidgets('applies Mozart colors, typography and component themes', (
      tester,
    ) async {
      late ThemeData theme;
      await tester.pumpWidget(
        _app(
          home: Builder(
            builder: (context) {
              theme = Theme.of(context);
              return const Scaffold(body: Text('Ordino'));
            },
          ),
        ),
      );

      expect(theme.useMaterial3, isTrue);
      expect(theme.platform, TargetPlatform.android);
      expect(theme.colorScheme.primary, _brand);
      expect(theme.colorScheme.secondary, _accent);
      expect(theme.colorScheme.surface, _ivory);
      expect(theme.colorScheme.onSurface, _ink);
      expect(theme.colorScheme.onPrimary, Colors.white);
      expect(theme.scaffoldBackgroundColor, _ivory);
      expect(theme.textTheme.titleLarge?.fontSize, 20);
      expect(theme.textTheme.titleLarge?.fontWeight, FontWeight.w700);
      expect(theme.textTheme.bodyLarge?.color, _ink);

      final cardShape = theme.cardTheme.shape as RoundedRectangleBorder?;
      expect(cardShape?.borderRadius, BorderRadius.circular(24));

      final scaffoldMaterial = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(Scaffold),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(scaffoldMaterial.color, _ivory);
    });
  });

  group('navigation and dialogs', () {
    testWidgets('pushes a route with a Croatian back button and pops it', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('Detalj')),
                      ),
                    ),
                  ),
                  child: const Text('Otvori'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Otvori'));
      await tester.pumpAndSettle();
      expect(find.text('Detalj'), findsOneWidget);
      expect(find.byTooltip('Natrag'), findsOneWidget);

      await tester.tap(find.byTooltip('Natrag'));
      await tester.pumpAndSettle();
      expect(find.text('Detalj'), findsNothing);
      expect(find.text('Otvori'), findsOneWidget);
    });

    testWidgets('discard-changes dialog returns the selected choice', (
      tester,
    ) async {
      final results = <bool>[];
      await tester.pumpWidget(
        _app(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () async =>
                      results.add(await showDiscardChangesDialog(context)),
                  child: const Text('Izlaz'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Izlaz'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Odbaciti promjene?'), findsOneWidget);

      await tester.tap(find.text('Nastavi uredjivati'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);

      await tester.tap(find.text('Izlaz'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Odbaci promjene'));
      await tester.pumpAndSettle();

      expect(results, <bool>[false, true]);
    });
  });

  group('mailbox html preprocessing', () {
    MailMessageDetail message(String bodyHtml) => MailMessageDetail(
      id: 1,
      subject: 'Predmet',
      fromEmail: 'nabava@mozart.hr',
      toEmails: '',
      ccEmails: '',
      sentAt: null,
      bodyText: '',
      bodyHtml: bodyHtml,
      attachments: const [],
    );

    test('keeps a standalone <details> with only a summary and plain text', () {
      const html =
          '<details><summary>Napomena</summary>Plain tekst napomene</details>';

      final detail = message(html);

      expect(detail.hasRenderableHtml, isTrue);
      expect(detail.renderableHtmlContent, html);
    });

    test('keeps a <details open> element and its attribute', () {
      const html = '<details open>Samo tekst</details>';

      expect(message(html).renderableHtmlContent, html);
    });

    test('still wraps markup without recognised elements as plain text', () {
      expect(
        message('<font>Samo &amp; tekst</font>').renderableHtmlContent,
        '<p>Samo &amp; tekst</p>',
      );
    });
  });

  group('mailbox html rendering', () {
    // flutter_html 3.0.0 core has no <table> renderer (that needs the separate
    // flutter_html_table package), so tables are intentionally not asserted.
    testWidgets('renders emphasis with the right text styles', (tester) async {
      await _pumpMail(
        tester,
        '<p>Postovani, saljemo <strong>ponudu</strong> i '
        '<em>napomenu</em>.</p>'
        '<ul><li>Mlijeko 24 kom</li></ul>',
      );

      expect(tester.takeException(), isNull);
      expect(find.text('HTML regresija'), findsWidgets);
      expect(find.textContaining('Mlijeko', findRichText: true), findsOneWidget);

      final strong = _singleSpan(tester, 'ponudu');
      expect(strong.style?.fontWeight, FontWeight.bold);
      expect(strong.style?.fontStyle, isNot(FontStyle.italic));

      final emphasis = _singleSpan(tester, 'napomenu');
      expect(emphasis.style?.fontStyle, FontStyle.italic);
      expect(emphasis.style?.fontWeight, isNot(FontWeight.bold));

      final plain = _singleSpan(tester, 'Postovani, saljemo ');
      expect(plain.style?.fontWeight, isNot(FontWeight.bold));
      expect(plain.style?.fontStyle, isNot(FontStyle.italic));
    });

    testWidgets('launches the tapped link with its exact destination', (
      tester,
    ) async {
      final launches = _mockUrlLauncher(tester);
      await _pumpMail(
        tester,
        '<p>Uvod.</p>'
        '<p><a href="https://example.test/ponuda?id=42">Pogledaj ponudu</a></p>',
      );

      expect(launches, isEmpty);

      await tester.tap(find.textContaining('Pogledaj', findRichText: true));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(launches, hasLength(1));
      expect(launches.single.method, 'launch');
      final arguments = launches.single.arguments as Map<Object?, Object?>;
      expect(arguments['url'], 'https://example.test/ponuda?id=42');
    });

    testWidgets('expands and collapses a <details> section', (tester) async {
      await _pumpMail(
        tester,
        '<p>Uvod poruke.</p>'
        '<details><summary>Uvjeti isporuke</summary>'
        '<p>Isporuka u roku od 3 dana.</p></details>',
      );

      expect(tester.takeException(), isNull);
      expect(_text('Uvjeti isporuke'), findsOneWidget);
      expect(_text('Isporuka u roku'), findsNothing);

      await tester.tap(_text('Uvjeti isporuke'));
      await tester.pumpAndSettle();
      expect(_text('Isporuka u roku'), findsOneWidget);

      await tester.tap(_text('Uvjeti isporuke'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_text('Isporuka u roku'), findsNothing);
    });

    testWidgets('keeps plain-text content of a standalone <details> hidden '
        'until expanded', (tester) async {
      await _pumpMail(
        tester,
        '<details><summary>Napomena</summary>Plain tekst napomene</details>',
      );

      expect(tester.takeException(), isNull);
      expect(_text('Napomena'), findsOneWidget);
      expect(_text('Plain tekst napomene'), findsNothing);

      await tester.tap(_text('Napomena'));
      await tester.pumpAndSettle();
      expect(_text('Plain tekst napomene'), findsOneWidget);
    });

    testWidgets('honours the open attribute', (tester) async {
      await _pumpMail(
        tester,
        '<details open><summary>Otvoreno</summary>'
        '<p>Vidljiv sadrzaj</p></details>',
      );

      expect(tester.takeException(), isNull);
      expect(_text('Vidljiv sadrzaj'), findsOneWidget);

      await tester.tap(_text('Otvoreno'));
      await tester.pumpAndSettle();
      expect(_text('Vidljiv sadrzaj'), findsNothing);
    });

    testWidgets('uses a Croatian title when <summary> is missing', (
      tester,
    ) async {
      await _pumpMail(tester, '<details><p>Skriveni tekst</p></details>');

      expect(tester.takeException(), isNull);
      expect(find.text('Detalji'), findsOneWidget);
      expect(find.text('Details'), findsNothing);
      expect(_text('Skriveni tekst'), findsNothing);

      await tester.tap(find.text('Detalji'));
      await tester.pumpAndSettle();
      expect(_text('Skriveni tekst'), findsOneWidget);
    });

    testWidgets('finds the summary in whitespace-formatted markup', (
      tester,
    ) async {
      await _pumpMail(
        tester,
        '<p>Uvod.</p>\n'
        '<details>\n  <summary>Naslov</summary>\n  <p>Tijelo</p>\n</details>',
      );

      expect(tester.takeException(), isNull);
      expect(_text('Naslov'), findsOneWidget);
      expect(find.text('Detalji'), findsNothing);
      expect(_text('Tijelo'), findsNothing);
    });

    testWidgets('uses the first <summary> child even when it is not first', (
      tester,
    ) async {
      await _pumpMail(
        tester,
        '<details><p>Tijelo prije naslova</p>'
        '<summary>Kasni naslov</summary></details>',
      );

      expect(tester.takeException(), isNull);
      expect(_exact('Kasni naslov'), findsOneWidget);
      expect(find.text('Detalji'), findsNothing);
      expect(_text('Tijelo prije naslova'), findsNothing);

      await tester.tap(_exact('Kasni naslov'));
      await tester.pumpAndSettle();
      expect(_text('Tijelo prije naslova'), findsOneWidget);
      expect(_exact('Kasni naslov'), findsOneWidget);
    });

    testWidgets('renders an empty <details> without errors', (tester) async {
      await _pumpMail(
        tester,
        '<p>Prije.</p><details></details><p>Poslije.</p>',
      );

      expect(tester.takeException(), isNull);
      expect(_text('Prije.'), findsOneWidget);
      expect(_text('Poslije.'), findsOneWidget);
      expect(find.text('Detalji'), findsOneWidget);

      await tester.tap(find.text('Detalji'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('expands nested <details> independently', (tester) async {
      await _pumpMail(
        tester,
        '<details><summary>Vanjski</summary><p>Vanjski sadrzaj</p>'
        '<details><summary>Unutarnji</summary><p>Unutarnji sadrzaj</p>'
        '</details></details>',
      );

      expect(_exact('Vanjski'), findsOneWidget);
      expect(_text('Vanjski sadrzaj'), findsNothing);
      expect(_exact('Unutarnji'), findsNothing);

      await tester.tap(_exact('Vanjski'));
      await tester.pumpAndSettle();
      expect(_text('Vanjski sadrzaj'), findsOneWidget);
      expect(_exact('Unutarnji'), findsOneWidget);
      expect(_text('Unutarnji sadrzaj'), findsNothing);

      await tester.tap(_exact('Unutarnji'));
      await tester.pumpAndSettle();
      expect(_text('Unutarnji sadrzaj'), findsOneWidget);

      await tester.tap(_exact('Vanjski'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_text('Vanjski sadrzaj'), findsNothing);
      expect(_text('Unutarnji sadrzaj'), findsNothing);
    });

    testWidgets('keeps sibling <details> sections independent', (
      tester,
    ) async {
      await _pumpMail(
        tester,
        '<details><summary>Prvi</summary><p>Prvi sadrzaj</p></details>'
        '<details><summary>Drugi</summary><p>Drugi sadrzaj</p></details>',
      );

      await tester.tap(_exact('Prvi'));
      await tester.pumpAndSettle();
      expect(_text('Prvi sadrzaj'), findsOneWidget);
      expect(_text('Drugi sadrzaj'), findsNothing);

      await tester.tap(_exact('Drugi'));
      await tester.pumpAndSettle();
      await tester.tap(_exact('Prvi'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_text('Prvi sadrzaj'), findsNothing);
      expect(_text('Drugi sadrzaj'), findsOneWidget);
    });
  });

  group('purchase order form', () {
    Future<void> pumpForm(WidgetTester tester) async {
      _setLogicalSize(tester, const Size(800, 1600));

      final repository = PurchaseOrderRepository(
        apiClient: ApiClient(
          baseUrl: 'https://example.test',
          transport: _FakeTransport(<String, Object>{
            'GET /api/suppliers/': <Object>[
              <String, Object>{'id': 1, 'name': 'Fructus d.o.o.'},
            ],
            'GET /api/payment-types/': <Object>[
              <String, Object>{'id': 5, 'name': 'Virman'},
            ],
          }),
        ),
      );

      await tester.pumpWidget(
        _app(
          home: PurchaseOrderFormScreen(
            session: _session,
            repository: repository,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('validates required fields in Croatian', (tester) async {
      await pumpForm(tester);

      final submit = find.text('Spremi narudžbu');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Odaberite dobavljača.'), findsOneWidget);
      expect(find.text('Odaberite tip plaćanja.'), findsOneWidget);
    });

    testWidgets('applies a newly picked date and keeps it on cancel', (
      tester,
    ) async {
      await pumpForm(tester);

      final dateFormat = DateFormat('yyyy-MM-dd');
      final field = find.byKey(const Key('po-form-ordered-at'));
      String fieldText() => tester.widget<TextFormField>(field).controller!.text;
      Finder pickerDay(int day) => find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.text('$day'),
      );

      final original = dateFormat.parseStrict(fieldText());
      final pickedDay = original.day == 15 ? 16 : 15;
      final expected = dateFormat.format(
        DateTime(original.year, original.month, pickedDay),
      );
      expect(expected, isNot(fieldText()));

      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(find.text('Odustani'), findsOneWidget);
      expect(find.text('U REDU'), findsOneWidget);

      await tester.tap(pickerDay(pickedDay));
      await tester.pumpAndSettle();
      await tester.tap(find.text('U REDU'));
      await tester.pumpAndSettle();

      expect(find.byType(DatePickerDialog), findsNothing);
      expect(fieldText(), expected);

      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.tap(pickerDay(pickedDay == 15 ? 20 : 15));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Odustani'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(DatePickerDialog), findsNothing);
      expect(fieldText(), expected);
    });
  });

  group('narrow phone viewport (320x568)', () {
    const narrow = Size(320, 568);

    testWidgets('mail detail lays out long content without overflow', (
      tester,
    ) async {
      await _pumpMail(
        tester,
        '<p>Postovani, <strong>ponuda</strong> za razdoblje '
        'sijecanj-ozujak u privitku.</p>'
        '<p>https://example.test/vrlo/dugacka/putanja/bez/razmaka/'
        'koja/se/mora/prelomiti/na/uskom/zaslonu</p>'
        '<ul><li>Mlijeko trajno 2,8% m.m. 24 kom</li></ul>'
        '<details><summary>Uvjeti isporuke i placanja za narudzbu</summary>'
        '<p>Isporuka u roku od 3 radna dana od potvrde narudzbe.</p>'
        '</details>',
        logicalSize: narrow,
        subject:
            'Vrlo dugacak predmet poruke koji se mora prelomiti u vise redaka',
      );
      expect(tester.takeException(), isNull);

      final scrollable = find.byType(Scrollable).first;
      final summary = _text('Uvjeti isporuke');
      await tester.scrollUntilVisible(summary, 200, scrollable: scrollable);
      await tester.ensureVisible(summary);
      await tester.pumpAndSettle();
      await tester.tap(summary);
      await tester.pumpAndSettle();

      final body = _text('Isporuka u roku');
      await tester.scrollUntilVisible(body, 200, scrollable: scrollable);
      expect(tester.takeException(), isNull);
      expect(body, findsOneWidget);
    });

    testWidgets('purchase order form lays out and validates without overflow', (
      tester,
    ) async {
      _setLogicalSize(tester, narrow);
      await tester.pumpWidget(
        _app(
          home: PurchaseOrderFormScreen(
            session: _session,
            repository: PurchaseOrderRepository(
              apiClient: ApiClient(
                baseUrl: 'https://example.test',
                transport: _FakeTransport(<String, Object>{
                  'GET /api/suppliers/': <Object>[
                    <String, Object>{'id': 1, 'name': 'Fructus d.o.o.'},
                  ],
                  'GET /api/payment-types/': <Object>[
                    <String, Object>{'id': 5, 'name': 'Virman'},
                  ],
                }),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final submit = find.text('Spremi narudžbu');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Odaberite dobavljača.'), findsOneWidget);
    });
  });
}

void _setLogicalSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pumpMail(
  WidgetTester tester,
  String bodyHtml, {
  Size logicalSize = const Size(800, 1600),
  String subject = 'HTML regresija',
}) async {
  _setLogicalSize(tester, logicalSize);

  final repository = MailboxRepository(
    apiClient: ApiClient(
      baseUrl: 'https://example.test',
      transport: _FakeTransport(<String, Object>{
        'GET /api/mailbox/messages/900/': <String, Object>{
          'id': 900,
          'subject': subject,
          'from_email': 'nabava@mozart.hr',
          'to_emails': 'root@mozart.local',
          'sent_at': '2026-04-01T08:45:00Z',
          'body_text': '',
          'body_html': bodyHtml,
          'attachments': <Object>[],
        },
      }),
    ),
  );

  await tester.pumpWidget(
    _app(
      home: MailboxDetailScreen(
        messageId: 900,
        session: _session,
        repository: repository,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _text(String text) => find.textContaining(text, findRichText: true);

Finder _exact(String text) => find.text(text, findRichText: true);

/// Returns the only rendered [TextSpan] whose own text is exactly [text].
TextSpan _singleSpan(WidgetTester tester, String text) {
  final matches = <TextSpan>[];
  for (final richText in tester.widgetList<RichText>(find.byType(RichText))) {
    richText.text.visitChildren((span) {
      if (span is TextSpan && span.text == text) {
        matches.add(span);
      }
      return true;
    });
  }
  expect(matches, hasLength(1), reason: 'expected one "$text" span');
  return matches.single;
}

/// Replaces the default url_launcher method channel used under `flutter test`
/// and records every call made to it.
List<MethodCall> _mockUrlLauncher(WidgetTester tester) {
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  final calls = <MethodCall>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (call) async {
    calls.add(call);
    return true;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  return calls;
}

MaterialApp _app({required Widget home}) {
  return MaterialApp(
    theme: buildMozartTheme(),
    locale: const Locale('hr', 'HR'),
    supportedLocales: const [Locale('hr', 'HR'), Locale('en', 'US')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: home,
  );
}

class _FakeTransport implements ApiTransport {
  const _FakeTransport(this.responses);

  final Map<String, Object> responses;

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    final key = '${request.method} ${request.uri.path}';
    final body = responses[key];
    if (body == null) {
      throw StateError('Missing fake response for $key');
    }
    return ApiResponse(
      request: request,
      statusCode: 200,
      body: jsonEncode(body),
    );
  }
}
