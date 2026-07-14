import 'package:businessos_inventory/engine/product_catalog_engine.dart';
import 'package:businessos_inventory/models/catalog_product.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(ProductCatalogEngine.clearForTesting);

  CatalogProduct buildProduct({
    String id = 'catalog-product-1',
    String name = 'Thriller',
    CatalogMatchStatus matchStatus = CatalogMatchStatus.suggested,
    CatalogMatchConfidence matchConfidence = CatalogMatchConfidence.high,
    String? metadataProvider = 'MusicBrainz',
    String? metadataProviderRecordId = 'release-123',
  }) {
    final now = DateTime(2026, 7, 13, 2);

    return CatalogProduct(
      id: id,
      name: name,
      category: 'Music',
      artist: 'Michael Jackson',
      format: 'CD',
      releaseYear: 2001,
      country: 'United States',
      catalogNumber: 'EK 66073',
      metadataProvider: metadataProvider,
      metadataProviderRecordId: metadataProviderRecordId,
      catalogImageUrl: 'https://example.com/thriller.jpg',
      matchStatus: matchStatus,
      matchConfidence: matchConfidence,
      createdAt: now,
      updatedAt: now,
    );
  }

  test('commits a valid catalog product', () {
    final product = buildProduct();

    final committed = ProductCatalogEngine.commit(product);

    expect(committed.id, product.id);
    expect(ProductCatalogEngine.products, hasLength(1));
  });

  test('identical retry does not create duplicate product', () {
    final product = buildProduct();

    ProductCatalogEngine.commit(product);
    ProductCatalogEngine.commit(product);

    expect(ProductCatalogEngine.products, hasLength(1));
  });

  test('duplicate ID containing different data is rejected', () {
    ProductCatalogEngine.commit(buildProduct());

    expect(
      () => ProductCatalogEngine.commit(buildProduct(name: 'Bad')),
      throwsA(isA<ProductCatalogException>()),
    );
  });

  test('searches by artist, title, and catalog number', () {
    ProductCatalogEngine.commit(buildProduct());

    expect(ProductCatalogEngine.search('michael'), hasLength(1));
    expect(ProductCatalogEngine.search('thriller'), hasLength(1));
    expect(ProductCatalogEngine.search('EK 66073'), hasLength(1));
  });

  test('finds equivalent catalog number formatting', () {
    ProductCatalogEngine.commit(buildProduct());

    expect(ProductCatalogEngine.findByCatalogNumber('ek-66073'), hasLength(1));
  });

  test('confirms a suggested provider-backed match', () {
    ProductCatalogEngine.commit(buildProduct());

    final confirmed = ProductCatalogEngine.confirmMatch(
      productId: 'catalog-product-1',
      confirmedAt: DateTime(2026, 7, 13, 3),
    );

    expect(confirmed.matchStatus, CatalogMatchStatus.userConfirmed);
    expect(confirmed.isConfirmed, isTrue);
  });

  test('does not confirm external match without provider data', () {
    ProductCatalogEngine.commit(
      buildProduct(
        metadataProvider: null,
        metadataProviderRecordId: null,
        matchStatus: CatalogMatchStatus.unmatched,
        matchConfidence: CatalogMatchConfidence.unknown,
      ),
    );

    expect(
      () => ProductCatalogEngine.confirmMatch(
        productId: 'catalog-product-1',
        confirmedAt: DateTime(2026, 7, 13, 3),
      ),
      throwsA(isA<ProductCatalogException>()),
    );
  });

  test('confirmed match cannot be silently downgraded', () {
    final confirmed = buildProduct(
      matchStatus: CatalogMatchStatus.userConfirmed,
    );

    ProductCatalogEngine.commit(confirmed);

    final downgraded = confirmed.copyWith(
      matchStatus: CatalogMatchStatus.suggested,
      updatedAt: DateTime(2026, 7, 13, 4),
    );

    expect(
      () => ProductCatalogEngine.update(downgraded),
      throwsA(isA<ProductCatalogException>()),
    );
  });

  test('provider record cannot be linked to two products', () {
    ProductCatalogEngine.commit(buildProduct());

    expect(
      () => ProductCatalogEngine.commit(
        buildProduct(id: 'catalog-product-2', name: 'Thriller Duplicate'),
      ),
      throwsA(isA<ProductCatalogException>()),
    );
  });

  test('finds product by provider record', () {
    ProductCatalogEngine.commit(buildProduct());

    final product = ProductCatalogEngine.findByProviderRecord(
      provider: 'musicbrainz',
      providerRecordId: 'RELEASE-123',
    );

    expect(product?.id, 'catalog-product-1');
  });

  test('rejects manually created product without manual confidence', () {
    final product = buildProduct(
      matchStatus: CatalogMatchStatus.manuallyCreated,
      matchConfidence: CatalogMatchConfidence.high,
      metadataProvider: null,
      metadataProviderRecordId: null,
    );

    expect(
      () => ProductCatalogEngine.commit(product),
      throwsA(isA<ProductCatalogException>()),
    );
  });

  test('restores valid products safely', () {
    ProductCatalogEngine.restoreProducts([
      buildProduct(),
      buildProduct(
        id: 'catalog-product-2',
        name: 'Bad',
        metadataProviderRecordId: 'release-456',
      ),
    ]);

    expect(ProductCatalogEngine.products, hasLength(2));
  });
}
