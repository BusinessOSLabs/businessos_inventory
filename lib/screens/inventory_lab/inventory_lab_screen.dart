import 'package:flutter/material.dart';

import '../../engine/barcode_engine.dart';
import '../../engine/business_event_engine.dart';
import '../../engine/checkout_commit_coordinator.dart';
import '../../engine/checkout_engine.dart';
import '../../engine/inventory_engine.dart';
import '../../engine/product_catalog_engine.dart';
import '../../engine/purchase_order_engine.dart';
import '../../engine/receiving_commit_coordinator.dart';
import '../../engine/receiving_session_engine.dart';
import '../../engine/stock_item_engine.dart';
import '../../models/barcode_mapping.dart';
import '../../models/catalog_product.dart';
import '../../models/checkout_session.dart';
import '../../models/purchase_order.dart';
import '../../models/receiving_session.dart';
import '../../models/stock_item.dart';
import '../../services/businessos_services.dart';

class InventoryLabScreen extends StatefulWidget {
  const InventoryLabScreen({super.key});

  @override
  State<InventoryLabScreen> createState() => _InventoryLabScreenState();
}

class _InventoryLabScreenState extends State<InventoryLabScreen> {
  static const String _productId = 'lab-product-peak-milk';
  static const String _stockItemId = 'lab-stock-peak-milk';
  static const String _barcodeMappingId = 'lab-barcode-peak-milk';
  static const String _barcode = '6156000000012';

  static const String _purchaseOrderId = 'lab-po-001';
  static const String _purchaseOrderLineId = 'lab-po-line-001';

  static const String _receivingSessionId = 'lab-receiving-001';
  static const String _receivingLineId = 'lab-receiving-line-001';

  static const String _businessEventId = 'lab-event-receiving-001';
  static const String _inventoryTransactionId = 'lab-transaction-receiving-001';

  static const String _checkoutSessionId = 'lab-checkout-001';
  static const String _checkoutSaleId = 'lab-checkout-sale-001';
  static const String _checkoutBusinessEventId = 'lab-checkout-sale-event-001';
  static const String _checkoutTransactionId =
      'lab-checkout-sale-transaction-001';

  String? _lastMessage;
  bool _isError = false;
  bool _isWorking = false;

  CatalogProduct? get _product {
    return ProductCatalogEngine.findById(_productId);
  }

  StockItem? get _stockItem {
    return StockItemEngine.findById(_stockItemId);
  }

  BarcodeMapping? get _barcodeMapping {
    return BarcodeEngine.findById(_barcodeMappingId);
  }

  PurchaseOrder? get _purchaseOrder {
    return PurchaseOrderEngine.findById(_purchaseOrderId);
  }

  ReceivingSession? get _receivingSession {
    return ReceivingSessionEngine.findById(_receivingSessionId);
  }

  CheckoutSession? get _checkoutSession {
    return CheckoutEngine.findById(_checkoutSessionId);
  }

  int get _availableQuantity {
    return InventoryEngine.availableQuantityFor(_stockItemId);
  }

  Future<void> _runAction(Future<void> Function() action) async {
    if (_isWorking) return;

    setState(() {
      _isWorking = true;
      _lastMessage = null;
      _isError = false;
    });

    try {
      await action();

      if (!mounted) return;

      setState(() {
        _isWorking = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isWorking = false;
        _isError = true;
        _lastMessage = error.toString();
      });
    }
  }

  void _showSuccess(String message) {
    setState(() {
      _isError = false;
      _lastMessage = message;
    });
  }

  Future<void> _createTestProduct() async {
    final now = DateTime.now();

    if (_product == null) {
      ProductCatalogEngine.commit(
        CatalogProduct(
          id: _productId,
          name: 'Milk 170g',
          category: 'Groceries',
          brand: 'Peak',
          manufacturer: 'FrieslandCampina',
          size: '170g',
          country: 'Nigeria',
          matchStatus: CatalogMatchStatus.manuallyCreated,
          matchConfidence: CatalogMatchConfidence.manual,
          createdAt: now,
          updatedAt: now,
        ),
      );

      await BusinessOSServices.engineStorage.saveCatalogProducts();
    }

    if (_stockItem == null) {
      StockItemEngine.commit(
        StockItem(
          id: _stockItemId,
          catalogProductId: _productId,
          name: 'Peak Milk 170g',
          category: 'Groceries',
          internalSku: 'LAB-PEAK-170G',
          location: 'Inventory Lab',
          condition: StockItemCondition.newItem,
          status: StockItemStatus.active,
          tested: true,
          notes: 'Demo stock item created for Inventory Lab testing.',
          costBasis: 1.20,
          defaultSellingPrice: 1.80,
          baseUnit: 'unit',
          minimumStockLevel: 3,
          reorderLevel: 6,
          createdAt: now,
          updatedAt: now,
        ),
      );

      await BusinessOSServices.engineStorage.saveStockItems();
    }

    _showSuccess(
      'Test catalog product and stock item are ready and saved locally.',
    );
  }

  Future<void> _assignTestBarcode() async {
    if (_product == null || _stockItem == null) {
      throw StateError('Create the test product and stock item first.');
    }

    final existing = _barcodeMapping;

    if (existing != null) {
      _showSuccess('The test barcode is already assigned.');
      return;
    }

    final now = DateTime.now();

    BarcodeEngine.commit(
      BarcodeMapping(
        id: _barcodeMappingId,
        barcode: _barcode,
        format: BarcodeFormat.ean13,
        targetType: BarcodeTargetType.catalogProduct,
        catalogProductId: _productId,
        quantityMultiplier: 1,
        userConfirmed: true,
        source: 'Inventory Lab',
        notes: 'Demo barcode mapping for engine testing.',
        createdAt: now,
        updatedAt: now,
      ),
    );

    await BusinessOSServices.engineStorage.saveBarcodeMappings();

    _showSuccess('Barcode assigned and saved locally.');
  }

  Future<void> _createPurchaseOrder() async {
    if (_product == null || _stockItem == null) {
      throw StateError('Create the test product and stock item first.');
    }

    final existing = _purchaseOrder;

    if (existing != null) {
      _showSuccess('The test purchase order already exists.');
      return;
    }

    final now = DateTime.now();
    final currencyCode = BusinessOSServices.settings.currencyCode.trim().isEmpty
        ? 'USD'
        : BusinessOSServices.settings.currencyCode;

    PurchaseOrderEngine.commit(
      PurchaseOrder(
        id: _purchaseOrderId,
        orderNumber: 'LAB-PO-001',
        supplierName: 'Sample Wholesale Supplier',
        status: PurchaseOrderStatus.ordered,
        orderDate: now,
        expectedDeliveryDate: now.add(const Duration(days: 3)),
        currencyCode: currencyCode,
        lines: const [
          PurchaseOrderLine(
            id: _purchaseOrderLineId,
            stockItemId: _stockItemId,
            productName: 'Peak Milk 170g',
            orderedQuantity: 24,
            baseUnit: 'unit',
            unitCost: 1.20,
            notes: 'Inventory Lab test order.',
          ),
        ],
        notes: 'Temporary test purchase order.',
        createdAt: now,
        updatedAt: now,
      ),
    );

    _showSuccess('Purchase order created. It does not change inventory yet.');
  }

  Future<void> _startReceiving() async {
    final order = _purchaseOrder;

    if (order == null) {
      throw StateError('Create the purchase order first.');
    }

    final existing = _receivingSession;

    if (existing != null) {
      _showSuccess('A receiving session already exists.');
      return;
    }

    final orderLine = order.lines.single;
    final now = DateTime.now();

    ReceivingSessionEngine.commit(
      ReceivingSession(
        id: _receivingSessionId,
        purchaseOrderId: order.id,
        supplierName: order.supplierName,
        invoiceNumber: 'LAB-INVOICE-001',
        status: ReceivingSessionStatus.draft,
        lines: [
          ReceivingSessionLine(
            id: _receivingLineId,
            stockItemId: orderLine.stockItemId,
            productName: orderLine.productName,
            purchaseOrderLineId: orderLine.id,
            barcodeMappingId: _barcodeMapping?.id,
            baseUnit: orderLine.baseUnit,
            expectedQuantity: orderLine.orderedQuantity,
            previouslyReceivedQuantity: orderLine.receivedQuantity,
          ),
        ],
        startedAt: now,
        updatedAt: now,
        notes: 'Inventory Lab receiving preview.',
      ),
    );

    ReceivingSessionEngine.open(sessionId: _receivingSessionId, openedAt: now);

    _showSuccess('Receiving session opened. Inventory is still unchanged.');
  }

  Future<void> _scanDeliveryBarcode() async {
    final session = _receivingSession;

    if (session == null) {
      throw StateError('Start the receiving session first.');
    }

    if (!session.canScan) {
      throw StateError(
        'The receiving session is not currently open for scanning.',
      );
    }

    final resolution = BarcodeEngine.resolve(_barcode);

    if (!resolution.isMatched) {
      throw StateError(resolution.message);
    }

    ReceivingSessionEngine.addDetectedQuantity(
      sessionId: session.id,
      lineId: _receivingLineId,
      quantity: 24 * resolution.quantityMultiplier,
      detectedAt: DateTime.now(),
      barcodeMappingId: resolution.mapping?.id,
    );

    _showSuccess(
      'Barcode resolved and 24 units detected. Stock is still unchanged.',
    );
  }

  Future<void> _reviewDelivery() async {
    final session = _receivingSession;

    if (session == null) {
      throw StateError('Start the receiving session first.');
    }

    final line = session.lines.single;

    if (line.detectedQuantity <= 0) {
      throw StateError('Scan or detect the delivery first.');
    }

    ReceivingSessionEngine.classifyLine(
      sessionId: session.id,
      lineId: line.id,
      acceptedQuantity: line.detectedQuantity,
      damagedQuantity: 0,
      rejectedQuantity: 0,
      verificationStatus: ReceivingVerificationStatus.scannerCounted,
      classifications: const [ReceivingLineClassification.expected],
      reviewedAt: DateTime.now(),
      notes: 'All detected units accepted during Inventory Lab testing.',
    );

    ReceivingSessionEngine.requestConfirmation(
      sessionId: session.id,
      requestedAt: DateTime.now(),
    );

    _showSuccess('Delivery reviewed. It is ready for final acceptance.');
  }

  Future<void> _acceptDelivery() async {
    final session = _receivingSession;

    if (session == null) {
      throw StateError('Start the receiving session first.');
    }

    if (!session.canComplete) {
      throw StateError('Review the detected delivery before accepting it.');
    }

    ReceivingCommitCoordinator.commit(
      sessionId: session.id,
      businessEventId: _businessEventId,
      transactionIdByReceivingLineId: const {
        _receivingLineId: _inventoryTransactionId,
      },
      committedAt: DateTime.now(),
      notes: 'Accepted through the Inventory Lab.',
    );

    await BusinessOSServices.engineStorage.saveInventoryTransactions();

    _showSuccess(
      'Delivery accepted. Inventory increased to $_availableQuantity units.',
    );
  }

  Future<void> _startCheckout() async {
    if (_stockItem == null) {
      throw StateError('Create the test product and stock item first.');
    }

    if (_availableQuantity <= 0) {
      throw StateError('Receive stock before starting checkout.');
    }

    final existing = _checkoutSession;

    if (existing != null) {
      if (existing.isTerminal) {
        throw StateError(
          'The test checkout is already ${existing.status.name}. '
          'A reset action will be added after this workflow is verified.',
        );
      }

      _showSuccess('The test checkout is already active.');
      return;
    }

    final now = DateTime.now();
    final currencyCode = BusinessOSServices.settings.currencyCode.trim().isEmpty
        ? 'USD'
        : BusinessOSServices.settings.currencyCode;

    CheckoutEngine.start(
      CheckoutSession(
        id: _checkoutSessionId,
        source: CheckoutInputSource.selfCheckout,
        currencyCode: currencyCode,
        salesChannel: 'Self Checkout',
        startedAt: now,
        updatedAt: now,
        notes: 'Inventory Lab checkout preview.',
      ),
    );

    await BusinessOSServices.engineStorage.saveCheckoutSessions();

    _showSuccess(
      'Checkout started. Inventory remains at $_availableQuantity units.',
    );
  }

  Future<void> _scanCheckoutBarcode() async {
    final checkout = _checkoutSession;

    if (checkout == null) {
      throw StateError('Start checkout first.');
    }

    CheckoutEngine.addBarcode(
      sessionId: checkout.id,
      barcode: _barcode,
      scannedAt: DateTime.now(),
      scanCount: 2,
    );

    await BusinessOSServices.engineStorage.saveCheckoutSessions();

    _showSuccess(
      'Scanned 2 units into the cart. Inventory is still '
      '$_availableQuantity units.',
    );
  }

  Future<void> _requestCheckoutPayment() async {
    final checkout = _checkoutSession;

    if (checkout == null) {
      throw StateError('Start checkout first.');
    }

    CheckoutEngine.requestPayment(
      sessionId: checkout.id,
      requestedAt: DateTime.now(),
    );

    await BusinessOSServices.engineStorage.saveCheckoutSessions();

    _showSuccess(
      'Checkout is awaiting payment. Inventory is still '
      '$_availableQuantity units.',
    );
  }

  Future<void> _confirmCheckoutPayment() async {
    final checkout = _checkoutSession;

    if (checkout == null) {
      throw StateError('Start checkout first.');
    }

    CheckoutEngine.confirmPayment(
      sessionId: checkout.id,
      paymentReference: 'LAB-PAYMENT-001',
      confirmedAt: DateTime.now(),
    );

    await BusinessOSServices.engineStorage.saveCheckoutSessions();

    _showSuccess(
      'Payment confirmed. Inventory is still $_availableQuantity units '
      'until checkout is completed.',
    );
  }

  Future<void> _completeCheckout() async {
    final checkout = _checkoutSession;

    if (checkout == null) {
      throw StateError('Start checkout first.');
    }

    final committedAt = DateTime.now();

    final result = CheckoutCommitCoordinator.commit(
      sessionId: checkout.id,
      saleId: _checkoutSaleId,
      businessEventId: _checkoutBusinessEventId,
      transactionIdByCheckoutLineId: {
        for (final line in checkout.lines) line.id: _checkoutTransactionId,
      },
      committedAt: committedAt,
      notes: 'Completed through the Inventory Lab checkout preview.',
    );

    for (final sale in result.saleRecords) {
      await BusinessOSServices.sales.addSale(sale);
      await BusinessOSServices.activity.logSale(
        itemName: sale.itemName,
        quantity: sale.quantity,
        totalSale: sale.totalSale,
        profit: sale.profit,
        channel: sale.channel,
      );
    }

    await BusinessOSServices.engineStorage.saveBusinessEvents();
    await BusinessOSServices.engineStorage.saveInventoryTransactions();
    await BusinessOSServices.engineStorage.saveCheckoutSessions();

    _showSuccess(
      'Checkout completed automatically. '
      'Inventory is now $_availableQuantity units.',
    );
  }

  void _resolveBarcode() {
    final resolution = BarcodeEngine.resolve(_barcode);

    setState(() {
      _isError = !resolution.isMatched;
      _lastMessage = resolution.isMatched
          ? 'Barcode $_barcode matched successfully. '
                'Multiplier: ${resolution.quantityMultiplier}.'
          : resolution.message;
    });
  }

  Widget _metricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon),
            const Spacer(),
            Text(title, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _isWorking ? null : onPressed,
        icon: Icon(icon),
        label: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Text(label),
        ),
      ),
    );
  }

  Widget _statusRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    final stockItem = _stockItem;
    final order = _purchaseOrder;
    final session = _receivingSession;
    final checkout = _checkoutSession;
    final transaction = InventoryEngine.findTransaction(
      _inventoryTransactionId,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Inventory Lab')),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {});
        },
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Engine Preview',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            const Text(
              'This temporary workspace lets us see and test the product '
              'catalog, barcodes, purchase orders, receiving, and inventory '
              'ledger before designing the final user interface.',
            ),
            const SizedBox(height: 12),
            Card(
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Catalog products, stock items, barcode mappings, inventory '
                  'transactions, business events, and checkout sessions '
                  'are saved locally. Purchase orders and '
                  'receiving sessions are still preview-only and will reset '
                  'after the app restarts.',
                ),
              ),
            ),
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 900
                    ? 7
                    : constraints.maxWidth >= 600
                    ? 3
                    : 2;

                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.2,
                  children: [
                    _metricCard(
                      title: 'Products',
                      value: '${ProductCatalogEngine.products.length}',
                      subtitle: 'Catalog records',
                      icon: Icons.inventory_2_outlined,
                    ),
                    _metricCard(
                      title: 'Stock Items',
                      value: '${StockItemEngine.items.length}',
                      subtitle: 'Inventory identities',
                      icon: Icons.shelves,
                    ),
                    _metricCard(
                      title: 'Barcodes',
                      value: '${BarcodeEngine.mappings.length}',
                      subtitle: 'Known mappings',
                      icon: Icons.qr_code_scanner,
                    ),
                    _metricCard(
                      title: 'Purchase Orders',
                      value: '${PurchaseOrderEngine.orders.length}',
                      subtitle: 'Preview records',
                      icon: Icons.shopping_cart_outlined,
                    ),
                    _metricCard(
                      title: 'Receiving',
                      value: '${ReceivingSessionEngine.sessions.length}',
                      subtitle: 'Receiving sessions',
                      icon: Icons.local_shipping_outlined,
                    ),
                    _metricCard(
                      title: 'Transactions',
                      value: '${InventoryEngine.transactions.length}',
                      subtitle: 'Ledger entries',
                      icon: Icons.receipt_long_outlined,
                    ),
                    _metricCard(
                      title: 'Checkouts',
                      value: '${CheckoutEngine.sessions.length}',
                      subtitle: 'Saved sessions',
                      icon: Icons.point_of_sale_outlined,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            Text(
              'Test Workflow',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            _actionButton(
              label: '1. Create Test Product and Stock Item',
              icon: Icons.add_box_outlined,
              onPressed: () => _runAction(_createTestProduct),
            ),
            const SizedBox(height: 10),
            _actionButton(
              label: '2. Assign Test Barcode',
              icon: Icons.qr_code,
              onPressed: product == null || stockItem == null
                  ? null
                  : () => _runAction(_assignTestBarcode),
            ),
            const SizedBox(height: 10),
            _actionButton(
              label: '3. Create Purchase Order for 24 Units',
              icon: Icons.shopping_cart_checkout,
              onPressed: product == null || stockItem == null
                  ? null
                  : () => _runAction(_createPurchaseOrder),
            ),
            const SizedBox(height: 10),
            _actionButton(
              label: '4. Start Receiving Delivery',
              icon: Icons.local_shipping_outlined,
              onPressed: order == null
                  ? null
                  : () => _runAction(_startReceiving),
            ),
            const SizedBox(height: 10),
            _actionButton(
              label: '5. Scan Delivery Barcode',
              icon: Icons.document_scanner_outlined,
              onPressed: session?.canScan == true
                  ? () => _runAction(_scanDeliveryBarcode)
                  : null,
            ),
            const SizedBox(height: 10),
            _actionButton(
              label: '6. Review Detected Delivery',
              icon: Icons.fact_check_outlined,
              onPressed:
                  session != null &&
                      session.lines.isNotEmpty &&
                      session.lines.single.detectedQuantity > 0 &&
                      session.status !=
                          ReceivingSessionStatus.awaitingConfirmation &&
                      !session.isTerminal
                  ? () => _runAction(_reviewDelivery)
                  : null,
            ),
            const SizedBox(height: 10),
            _actionButton(
              label: '7. Accept Delivery and Update Stock',
              icon: Icons.check_circle_outline,
              onPressed: session?.canComplete == true
                  ? () => _runAction(_acceptDelivery)
                  : null,
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _resolveBarcode,
              icon: const Icon(Icons.search),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text('Test Barcode Resolution'),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Automatic Checkout Test',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text(
              'This simulates a connected register or self-checkout. '
              'Scanning adds items to the cart, but stock decreases only '
              'after payment is confirmed and checkout completes.',
            ),
            const SizedBox(height: 12),
            _actionButton(
              label: 'A. Start Checkout',
              icon: Icons.point_of_sale_outlined,
              onPressed: _availableQuantity > 0 && _checkoutSession == null
                  ? () => _runAction(_startCheckout)
                  : null,
            ),
            const SizedBox(height: 10),
            _actionButton(
              label: 'B. Scan Test Barcode Twice',
              icon: Icons.qr_code_scanner,
              onPressed: _checkoutSession?.isEditable == true
                  ? () => _runAction(_scanCheckoutBarcode)
                  : null,
            ),
            const SizedBox(height: 10),
            _actionButton(
              label: 'C. Request Payment',
              icon: Icons.payments_outlined,
              onPressed: _checkoutSession?.canAwaitPayment == true
                  ? () => _runAction(_requestCheckoutPayment)
                  : null,
            ),
            const SizedBox(height: 10),
            _actionButton(
              label: 'D. Confirm Payment',
              icon: Icons.verified_outlined,
              onPressed: _checkoutSession?.canConfirmPayment == true
                  ? () => _runAction(_confirmCheckoutPayment)
                  : null,
            ),
            const SizedBox(height: 10),
            _actionButton(
              label: 'E. Complete Checkout and Deduct Stock',
              icon: Icons.shopping_cart_checkout,
              onPressed: _checkoutSession?.canComplete == true
                  ? () => _runAction(_completeCheckout)
                  : null,
            ),
            if (_isWorking) ...[
              const SizedBox(height: 18),
              const Center(child: CircularProgressIndicator()),
            ],
            if (_lastMessage != null) ...[
              const SizedBox(height: 18),
              Card(
                color: _isError
                    ? Theme.of(context).colorScheme.errorContainer
                    : Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(_lastMessage!),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text(
              'Current Engine State',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    _statusRow(
                      'Product',
                      product?.displayName ?? 'Not created',
                    ),
                    _statusRow(
                      'Stock item',
                      stockItem == null
                          ? 'Not created'
                          : '${stockItem.name} • ${stockItem.internalSku ?? "No SKU"}',
                    ),
                    _statusRow(
                      'Catalog link',
                      stockItem?.catalogProductId ?? 'Not linked',
                    ),
                    _statusRow(
                      'Barcode',
                      _barcodeMapping?.normalizedBarcode ?? 'Not assigned',
                    ),
                    _statusRow(
                      'Purchase order',
                      order == null
                          ? 'Not created'
                          : '${order.orderNumber} • ${order.status.name}',
                    ),
                    _statusRow(
                      'Ordered quantity',
                      order == null ? '0' : '${order.totalOrderedQuantity}',
                    ),
                    _statusRow(
                      'Received quantity',
                      order == null ? '0' : '${order.totalReceivedQuantity}',
                    ),
                    _statusRow(
                      'Receiving session',
                      session?.status.name ?? 'Not started',
                    ),
                    _statusRow(
                      'Detected quantity',
                      session == null
                          ? '0'
                          : '${session.totalDetectedQuantity}',
                    ),
                    _statusRow(
                      'Accepted quantity',
                      session == null
                          ? '0'
                          : '${session.totalAcceptedQuantity}',
                    ),
                    _statusRow(
                      'Ledger transaction',
                      transaction?.type.name ?? 'Not committed',
                    ),
                    _statusRow(
                      'Available stock',
                      '$_availableQuantity units (from ledger)',
                    ),
                    _statusRow(
                      'Stored stock snapshot',
                      '${stockItem?.availableQuantity ?? 0} units',
                    ),
                    _statusRow(
                      'Checkout status',
                      checkout?.status.name ?? 'Not started',
                    ),
                    _statusRow(
                      'Checkout cart quantity',
                      checkout == null ? '0' : '${checkout.totalQuantity}',
                    ),
                    _statusRow(
                      'Checkout subtotal',
                      checkout == null
                          ? '0.00'
                          : checkout.subtotal.toStringAsFixed(2),
                    ),
                    _statusRow(
                      'Checkout expected profit',
                      checkout == null
                          ? '0.00'
                          : checkout.expectedProfit.toStringAsFixed(2),
                    ),
                    _statusRow(
                      'Checkout payment reference',
                      checkout?.paymentReference ?? 'Not confirmed',
                    ),
                    _statusRow(
                      'Business events',
                      '${BusinessEventEngine.events.length}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
