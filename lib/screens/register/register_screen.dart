import 'package:flutter/material.dart';

import '../../engine/checkout_commit_coordinator.dart';
import '../../engine/checkout_engine.dart';
import '../../engine/inventory_engine.dart';
import '../../engine/stock_item_engine.dart';
import '../../models/checkout_session.dart';
import '../../services/businessos_services.dart';
import '../scanner/businessos_camera_scanner_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _barcodeController = TextEditingController();
  final TextEditingController _paymentReferenceController =
      TextEditingController();

  final FocusNode _barcodeFocusNode = FocusNode();

  String? _activeSessionId;
  String _salesChannel = 'In-store Register';
  bool _isWorking = false;
  String? _message;
  bool _isError = false;

  CheckoutSession? get _session {
    final sessionId = _activeSessionId;

    if (sessionId == null) {
      return null;
    }

    return CheckoutEngine.findById(sessionId);
  }

  @override
  void initState() {
    super.initState();

    final activeSessions = CheckoutEngine.sessions
        .where((session) => !session.isTerminal)
        .toList();

    if (activeSessions.isNotEmpty) {
      _activeSessionId = activeSessions.first.id;
      _salesChannel = activeSessions.first.salesChannel;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _barcodeFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _paymentReferenceController.dispose();
    _barcodeFocusNode.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_isWorking) return;

    setState(() {
      _isWorking = true;
      _message = null;
      _isError = false;
    });

    try {
      await action();

      if (!mounted) return;

      setState(() {
        _isWorking = false;
      });

      _barcodeFocusNode.requestFocus();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isWorking = false;
        _isError = true;
        _message = error.toString();
      });
    }
  }

  void _success(String message) {
    setState(() {
      _isError = false;
      _message = message;
    });
  }

  Future<void> _startNewCheckout() async {
    final existing = _session;

    if (existing != null && !existing.isTerminal) {
      throw StateError(
        'Finish or cancel the current checkout before starting another.',
      );
    }

    final now = DateTime.now();
    final uniqueId = now.microsecondsSinceEpoch.toString();

    final currencyCode = BusinessOSServices.settings.currencyCode.trim().isEmpty
        ? 'USD'
        : BusinessOSServices.settings.currencyCode;

    final session = CheckoutEngine.start(
      CheckoutSession(
        id: 'register-checkout-$uniqueId',
        source: CheckoutInputSource.register,
        currencyCode: currencyCode,
        salesChannel: _salesChannel,
        startedAt: now,
        updatedAt: now,
        notes: 'Created from BusinessOS Register.',
      ),
    );

    _activeSessionId = session.id;

    await BusinessOSServices.engineStorage.saveCheckoutSessions();

    _success('New checkout started.');
  }

  Future<void> _scanBarcodeWithCamera() async {
    final session = _session;

    if (session == null) {
      throw StateError('Start a checkout first.');
    }

    if (!session.isEditable) {
      throw StateError('Products cannot be added after payment has started.');
    }

    final scannedCode = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const BusinessOSCameraScannerScreen(
          title: 'Scan Sale Product',
          instructions:
              'Point the camera at the product, pack, or carton barcode. '
              'The resolved quantity will be added to the cart.',
        ),
      ),
    );

    if (scannedCode == null || scannedCode.trim().isEmpty || !mounted) {
      return;
    }

    _barcodeController.text = scannedCode.trim();
    await _scanBarcode();
  }

  Future<void> _scanBarcode() async {
    final session = _session;

    if (session == null) {
      throw StateError('Start a checkout first.');
    }

    if (!session.isEditable) {
      throw StateError('Items cannot be changed after payment has started.');
    }

    final barcode = _barcodeController.text.trim();

    if (barcode.isEmpty) {
      throw StateError('Enter or scan a barcode.');
    }

    CheckoutEngine.addBarcode(
      sessionId: session.id,
      barcode: barcode,
      scannedAt: DateTime.now(),
    );

    await BusinessOSServices.engineStorage.saveCheckoutSessions();

    _barcodeController.clear();

    _success(
      'Product added. Stock remains unchanged until checkout completes.',
    );
  }

  Future<void> _addStockItem(String stockItemId) async {
    final session = _session;

    if (session == null) {
      throw StateError('Start a checkout first.');
    }

    CheckoutEngine.addStockItem(
      sessionId: session.id,
      stockItemId: stockItemId,
      addedAt: DateTime.now(),
    );

    await BusinessOSServices.engineStorage.saveCheckoutSessions();

    _success('Product added to cart.');
  }

  Future<void> _changeQuantity(CheckoutLine line, int newQuantity) async {
    final session = _session;

    if (session == null) return;

    if (newQuantity <= 0) {
      CheckoutEngine.removeLine(
        sessionId: session.id,
        lineId: line.id,
        removedAt: DateTime.now(),
      );
    } else {
      CheckoutEngine.setLineQuantity(
        sessionId: session.id,
        lineId: line.id,
        quantity: newQuantity,
        changedAt: DateTime.now(),
      );
    }

    await BusinessOSServices.engineStorage.saveCheckoutSessions();

    setState(() {});
  }

  Future<void> _requestPayment() async {
    final session = _session;

    if (session == null) {
      throw StateError('Start a checkout first.');
    }

    CheckoutEngine.requestPayment(
      sessionId: session.id,
      requestedAt: DateTime.now(),
    );

    await BusinessOSServices.engineStorage.saveCheckoutSessions();

    _success('Payment requested. Inventory has not changed.');
  }

  Future<void> _confirmPayment() async {
    final session = _session;

    if (session == null) {
      throw StateError('Start a checkout first.');
    }

    var reference = _paymentReferenceController.text.trim();

    if (reference.isEmpty) {
      reference = 'REGISTER-${DateTime.now().microsecondsSinceEpoch}';
    }

    CheckoutEngine.confirmPayment(
      sessionId: session.id,
      paymentReference: reference,
      confirmedAt: DateTime.now(),
    );

    await BusinessOSServices.engineStorage.saveCheckoutSessions();

    _success(
      'Payment confirmed. Stock will decrease when the sale is completed.',
    );
  }

  Future<void> _completeCheckout() async {
    final session = _session;

    if (session == null) {
      throw StateError('Start a checkout first.');
    }

    final now = DateTime.now();
    final uniqueId = now.microsecondsSinceEpoch.toString();
    final paymentReference = _paymentReferenceController.text.trim();

    final result = CheckoutCommitCoordinator.commit(
      sessionId: session.id,
      saleId: 'register-sale-$uniqueId',
      businessEventId: 'register-sale-event-$uniqueId',
      transactionIdByCheckoutLineId: {
        for (final line in session.lines)
          line.id: 'register-sale-transaction-$uniqueId-${line.id}',
      },
      committedAt: now,
      notes: 'Completed through BusinessOS Register.',
    );

    for (final sale in result.saleRecords) {
      await BusinessOSServices.sales.addSale(sale);

      await BusinessOSServices.activity.logSale(
        itemName: sale.itemName,
        quantity: sale.quantity,
        totalSale: sale.totalSale,
        profit: sale.profit,
        channel: sale.channel,
        paymentReference: paymentReference.isEmpty ? null : paymentReference,
      );
    }

    await BusinessOSServices.engineStorage.saveBusinessEvents();
    await BusinessOSServices.engineStorage.saveInventoryTransactions();
    await BusinessOSServices.engineStorage.saveCheckoutSessions();

    _paymentReferenceController.clear();

    _success(
      'Sale completed. Inventory, sales, profit, reports, and activity '
      'were updated automatically.',
    );
  }

  Future<void> _cancelCheckout() async {
    final session = _session;

    if (session == null) {
      throw StateError('There is no active checkout.');
    }

    CheckoutEngine.cancel(
      sessionId: session.id,
      canceledAt: DateTime.now(),
      reason: 'Canceled from BusinessOS Register.',
    );

    await BusinessOSServices.engineStorage.saveCheckoutSessions();

    _success('Checkout canceled. Inventory was not changed.');
  }

  Widget _summaryCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon),
            const Spacer(),
            Text(title),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final symbol = BusinessOSServices.settings.currencySymbol;

    final sellableItems = StockItemEngine.items
        .where((item) => InventoryEngine.availableQuantityFor(item.id) > 0)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('BusinessOS Register'),
        actions: [
          if (session != null && !session.isTerminal)
            TextButton.icon(
              onPressed: _isWorking ? null : () => _run(_cancelCheckout),
              icon: const Icon(Icons.close),
              label: const Text('Cancel Sale'),
            ),
          const SizedBox(width: 12),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Point of Sale',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          const Text(
            'Scan products, collect payment, and complete the sale. '
            'Inventory changes only after checkout is completed.',
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 800 ? 4 : 2;
              final isCompact = constraints.maxWidth < 520;

              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: columns,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: isCompact ? 0.92 : 1.35,
                children: [
                  _summaryCard(
                    'Status',
                    session?.status.name ?? 'Not started',
                    'Checkout state',
                    Icons.point_of_sale,
                  ),
                  _summaryCard(
                    'Cart Items',
                    '${session?.totalQuantity ?? 0}',
                    'Total quantity',
                    Icons.shopping_cart_outlined,
                  ),
                  _summaryCard(
                    'Subtotal',
                    '$symbol${(session?.subtotal ?? 0).toStringAsFixed(2)}',
                    'Amount due',
                    Icons.payments_outlined,
                  ),
                  _summaryCard(
                    'Expected Profit',
                    '$symbol${(session?.expectedProfit ?? 0).toStringAsFixed(2)}',
                    'Before expenses',
                    Icons.trending_up,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          if (session == null || session.isTerminal)
            FilledButton.icon(
              onPressed: _isWorking ? null : () => _run(_startNewCheckout),
              icon: const Icon(Icons.add_shopping_cart),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('Start New Checkout'),
              ),
            ),
          if (session?.isEditable == true) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _isWorking
                        ? null
                        : () => _run(_scanBarcodeWithCamera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Text('Scan with Camera'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: _isWorking
                      ? null
                      : () => _barcodeFocusNode.requestFocus(),
                  icon: const Icon(Icons.keyboard),
                  label: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text('Hardware Scanner'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _barcodeController,
              focusNode: _barcodeFocusNode,
              autofocus: true,
              onSubmitted: (_) => _run(_scanBarcode),
              decoration: InputDecoration(
                labelText: 'Scan or enter barcode',
                hintText: 'USB/Bluetooth scanners can type here',
                prefixIcon: const Icon(Icons.qr_code_scanner),
                suffixIcon: IconButton(
                  onPressed: _isWorking ? null : () => _run(_scanBarcode),
                  icon: const Icon(Icons.add),
                ),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Add product manually',
                prefixIcon: Icon(Icons.inventory_2_outlined),
              ),
              items: sellableItems
                  .map(
                    (item) => DropdownMenuItem(
                      value: item.id,
                      child: Text(
                        '${item.name} — '
                        '${InventoryEngine.availableQuantityFor(item.id)} available',
                      ),
                    ),
                  )
                  .toList(),
              onChanged: _isWorking
                  ? null
                  : (value) {
                      if (value != null) {
                        _run(() => _addStockItem(value));
                      }
                    },
            ),
          ],
          const SizedBox(height: 24),
          Text(
            'Cart',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Card(
            child: session == null || session.lines.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('No products in the cart.'),
                  )
                : Column(
                    children: session.lines.map((line) {
                      return ListTile(
                        title: Text(line.productName),
                        subtitle: Text(
                          '$symbol${line.unitSellingPrice.toStringAsFixed(2)} each • '
                          '${InventoryEngine.availableQuantityFor(line.stockItemId)} in stock',
                        ),
                        leading: const Icon(Icons.inventory_2_outlined),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: session.isEditable && !_isWorking
                                  ? () => _run(
                                      () => _changeQuantity(
                                        line,
                                        line.quantity - 1,
                                      ),
                                    )
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Text(
                              '${line.quantity}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              onPressed: session.isEditable && !_isWorking
                                  ? () => _run(
                                      () => _changeQuantity(
                                        line,
                                        line.quantity + 1,
                                      ),
                                    )
                                  : null,
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              '$symbol${line.totalRevenue.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(
            initialValue: _salesChannel,
            decoration: const InputDecoration(labelText: 'Sales channel'),
            items: const [
              DropdownMenuItem(
                value: 'In-store Register',
                child: Text('In-store Register'),
              ),
              DropdownMenuItem(
                value: 'Self Checkout',
                child: Text('Self Checkout'),
              ),
              DropdownMenuItem(
                value: 'Phone Order',
                child: Text('Phone Order'),
              ),
              DropdownMenuItem(value: 'Other', child: Text('Other')),
            ],
            onChanged: session == null
                ? (value) {
                    if (value != null) {
                      setState(() => _salesChannel = value);
                    }
                  }
                : null,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _paymentReferenceController,
            enabled: session?.status == CheckoutSessionStatus.awaitingPayment,
            decoration: const InputDecoration(
              labelText: 'Payment reference (optional)',
              hintText: 'Generated automatically when empty',
            ),
          ),
          const SizedBox(height: 18),
          if (session?.canAwaitPayment == true)
            FilledButton.icon(
              onPressed: _isWorking ? null : () => _run(_requestPayment),
              icon: const Icon(Icons.payments_outlined),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('Request Payment'),
              ),
            ),
          if (session?.canConfirmPayment == true)
            FilledButton.icon(
              onPressed: _isWorking ? null : () => _run(_confirmPayment),
              icon: const Icon(Icons.verified_outlined),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('Confirm Payment'),
              ),
            ),
          if (session?.canComplete == true)
            FilledButton.icon(
              onPressed: _isWorking ? null : () => _run(_completeCheckout),
              icon: const Icon(Icons.check_circle_outline),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('Complete Sale and Update Inventory'),
              ),
            ),
          if (_isWorking) ...[
            const SizedBox(height: 18),
            const Center(child: CircularProgressIndicator()),
          ],
          if (_message != null) ...[
            const SizedBox(height: 18),
            Card(
              color: _isError
                  ? Theme.of(context).colorScheme.errorContainer
                  : Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_message!),
              ),
            ),
          ],
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
