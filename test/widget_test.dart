import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invoice_store/main.dart';
import 'package:invoice_store/models/invoice_model.dart';
import 'package:invoice_store/models/product_model.dart';
import 'package:invoice_store/models/testimonial_model.dart';
import 'package:invoice_store/frontend/screens/catalog_screen.dart';
import 'package:invoice_store/frontend/screens/create_invoice_screen.dart';
import 'package:invoice_store/backend/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const LiasStoreFrontApp());
  });

  test('A new catalog starts with no categories', () async {
    SharedPreferences.setMockInitialValues({'lias_categories': '[]'});

    expect(await StorageService.getCategories([]), isEmpty);
  });

  test(
    'Invoice contact type is stored and old invoices default to WhatsApp',
    () {
      final invoice = InvoiceModel(
        orderCode: 'ORD-001',
        invoiceNo: 'INV-001',
        customerName: 'Customer',
        whatsapp: '@customer',
        contactType: 'USN',
        date: '2026-12-01',
        paymentMethod: 'QRIS',
        items: const [],
        subtotal: 0,
        discount: 0,
        adminFee: 0,
        total: 0,
        status: 'Lunas',
        note: '',
      );
      final json = invoice.toJson();
      expect(InvoiceModel.fromJson(json).contactType, 'USN');

      json.remove('contactType');
      expect(InvoiceModel.fromJson(json).contactType, 'WhatsApp');
    },
  );

  test('Product images are stored and old products remain compatible', () {
    final product = ProductModel(
      id: '1',
      name: 'Netflix',
      category: 'Streaming',
      prices: const {'1 bulan': 39000},
      imageUrl: 'https://example.com/netflix.jpg',
    );

    expect(
      ProductModel.fromJson(product.toJson()).imageUrl,
      'https://example.com/netflix.jpg',
    );
    expect(
      ProductModel.fromJson({
        'id': '2',
        'name': 'Spotify',
        'category': 'Musik',
        'prices': {'1 bulan': 25000},
      }).imageUrl,
      isEmpty,
    );
  });

  test('Testimonial image URLs round-trip without sending an ID on create', () {
    const testimonial = TestimonialModel(
      id: '',
      imagePath: '123.jpg',
      imageUrl: 'https://example.com/storage/123.jpg',
    );

    expect(testimonial.toJson(), {'image_path': '123.jpg'});
    expect(
      TestimonialModel.fromJson({
        'id': '123',
        'image_path': '123.jpg',
        'image_url': 'https://example.com/storage/123.jpg',
      }),
      isA<TestimonialModel>()
          .having((item) => item.id, 'id', '123')
          .having((item) => item.imagePath, 'imagePath', '123.jpg')
          .having(
            (item) => item.imageUrl,
            'imageUrl',
            'https://example.com/storage/123.jpg',
          ),
    );
  });

  testWidgets('Custom package durations can be added to a product', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final savedProducts = <ProductModel>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CatalogScreen(
            categories: const ['Video'],
            products: const [],
            onUpdateCategories: (_) {},
            onSaveProduct: (product, {required isNew}) async {
              savedProducts.add(product);
            },
            onDeleteProduct: (_) async {},
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Tambah aplikasi'));
    await tester.pumpAndSettle();
    await tester.enterText(_textFieldWithHint('Contoh: Netflix'), 'Stream');
    await tester.enterText(
      _textFieldWithHint('mis. 2 bulan').first,
      '2 minggu',
    );
    await tester.enterText(_textFieldWithHint('0').first, '20000');
    await tester.ensureVisible(find.text('Tambah durasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah durasi'));
    await tester.pumpAndSettle();
    await tester.enterText(_textFieldWithHint('mis. 2 bulan').at(1), '1 tahun');
    await tester.enterText(_textFieldWithHint('0').at(1), '90000');
    await tester.ensureVisible(find.text('Simpan aplikasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan aplikasi'));
    await tester.pumpAndSettle();

    expect(savedProducts, hasLength(1));
    expect(savedProducts.single.prices, {'2 minggu': 20000, '1 tahun': 90000});
    expect(tester.takeException(), isNull);
  });

  testWidgets('Deleting a category also deletes its products', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final deletedProductIds = <String>[];
    List<String>? updatedCategories;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CatalogScreen(
            categories: const ['Video'],
            products: [
              ProductModel(
                id: 'product-1',
                name: 'Streaming',
                category: 'Video',
                prices: {'2 minggu': 20000},
              ),
            ],
            onUpdateCategories: (categories) {
              updatedCategories = categories;
            },
            onSaveProduct: (product, {required isNew}) async {},
            onDeleteProduct: (id) async {
              deletedProductIds.add(id);
            },
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Aksi kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus kategori'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus').last);
    await tester.pumpAndSettle();

    expect(deletedProductIds, ['product-1']);
    expect(updatedCategories, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Invoice form fits a mobile-width screen', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CreateInvoiceScreen(
            products: [
              ProductModel(
                id: 'product-1',
                name: 'Streaming',
                category: 'Video',
                prices: {'2 minggu': 20000},
              ),
            ],
            invoices: const [],
            drafts: const [],
            onSaveInvoice: (invoice, {fromDraftId}) async => invoice,
            onSaveDraft: (_) {},
            onDeleteDraft: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Streaming'), findsNothing);
    expect(find.text('2 minggu'), findsNothing);
    expect(find.text('+ Tambah aplikasi'), findsOneWidget);
    expect(find.byKey(const ValueKey('contact_0')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('contact_0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('USN').last);
    await tester.pumpAndSettle();

    expect(_textFieldWithHint('Contoh: @username'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Finder _textFieldWithHint(String hint) {
  return find.byWidgetPredicate(
    (widget) => widget is TextField && widget.decoration?.hintText == hint,
  );
}
