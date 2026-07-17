import 'package:flutter/material.dart';

import '../../engine/barcode_engine.dart';
import '../../engine/purchase_order_engine.dart';
import '../../engine/receiving_commit_coordinator.dart';
import '../../engine/receiving_session_engine.dart';
import '../../engine/stock_item_engine.dart';
import '../../models/purchase_order.dart';
import '../../models/receiving_session.dart';
import '../../models/stock_item.dart';
import '../../services/businessos_services.dart';

class PurchasesReceivingScreen extends StatefulWidget {
  const PurchasesReceivingScreen({super.key});

  @override
  State<PurchasesReceivingScreen> createState() =>
      _PurchasesReceivingScreenState();
}

class _PurchasesReceivingScreenState extends State<PurchasesReceivingScreen> {
  String? _message;
  bool _isError = false;
  bool _isWorking = false;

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

  Future<void> _createPurchaseOrder() async {
    if (StockItemEngine.items.isEmpty) {
      throw StateError(
        'Create at least one product in Products & Stock first.',
      );
    }

    final supplierController = TextEditingController();
    final orderNumberController = TextEditingController(
      text: 'PO-${DateTime.now().millisecondsSinceEpoch}',
    );
    final quantityController = TextEditingController(text: '1');
    final unitCostController = TextEditingController();
    final notesController = TextEditingController();

    StockItem selectedItem = StockItemEngine.items.first;
    unitCostController.text = selectedItem.costBasis.toStringAsFixed(2);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, dialogSetState) => AlertDialog(
          title: const Text('Create Purchase Order'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  TextField(
                    controller: orderNumberController,
                    decoration: const InputDecoration(
                      labelText: 'Order number',
                    ),
                  ),
                  TextField(
                    controller: supplierController,
                    decoration: const InputDecoration(
                      labelText: 'Supplier name',
                    ),
                  ),
                  DropdownButtonFormField<StockItem>(
                    initialValue: selectedItem,
                    decoration: const InputDecoration(labelText: 'Product'),
                    items: StockItemEngine.items
                        .map(
                          (item) => DropdownMenuItem(
                            value: item,
                            child: Text(item.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;

                      dialogSetState(() {
                        selectedItem = value;
                        unitCostController.text = value.costBasis
                            .toStringAsFixed(2);
                      });
                    },
                  ),
                  TextField(
                    controller: quantityController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Ordered quantity',
                    ),
                  ),
                  TextField(
                    controller: unitCostController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Unit cost'),
                  ),
                  TextField(
                    controller: notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Notes'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final supplier = supplierController.text.trim();
                final orderNumber = orderNumberController.text.trim();
                final quantity =
                    int.tryParse(quantityController.text.trim()) ?? 0;
                final unitCost =
                    double.tryParse(unitCostController.text.trim()) ?? -1;

                if (supplier.isEmpty ||
                    orderNumber.isEmpty ||
                    quantity <= 0 ||
                    unitCost < 0) {
                  return;
                }

                final now = DateTime.now();
                final id = now.microsecondsSinceEpoch.toString();
                final currencyCode =
                    BusinessOSServices.settings.currencyCode.trim().isEmpty
                    ? 'USD'
                    : BusinessOSServices.settings.currencyCode;

                PurchaseOrderEngine.commit(
                  PurchaseOrder(
                    id: 'po-$id',
                    orderNumber: orderNumber,
                    supplierName: supplier,
                    status: PurchaseOrderStatus.ordered,
                    orderDate: now,
                    currencyCode: currencyCode,
                    lines: [
                      PurchaseOrderLine(
                        id: 'po-line-$id',
                        stockItemId: selectedItem.id,
                        productName: selectedItem.name,
                        orderedQuantity: quantity,
                        baseUnit: selectedItem.baseUnit,
                        unitCost: unitCost,
                        notes: notesController.text.trim().isEmpty
                            ? null
                            : notesController.text.trim(),
                      ),
                    ],
                    notes: notesController.text.trim().isEmpty
                        ? null
                        : notesController.text.trim(),
                    createdAt: now,
                    updatedAt: now,
                  ),
                );

                await BusinessOSServices.engineStorage.savePurchaseOrders();

                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);

                if (!mounted) return;
                setState(() {});
                _success('Purchase order created and saved locally.');
              },
              child: const Text('Create Order'),
            ),
          ],
        ),
      ),
    );

    supplierController.dispose();
    orderNumberController.dispose();
    quantityController.dispose();
    unitCostController.dispose();
    notesController.dispose();
  }

  Future<void> _startReceiving(PurchaseOrder order) async {
    if (!order.canReceive) {
      throw StateError(
        'Purchase order ${order.orderNumber} cannot receive stock.',
      );
    }

    final now = DateTime.now();
    final id = now.microsecondsSinceEpoch.toString();

    final lines = order.lines
        .map(
          (line) => ReceivingSessionLine(
            id: 'receiving-line-$id-${line.id}',
            stockItemId: line.stockItemId,
            productName: line.productName,
            purchaseOrderLineId: line.id,
            barcodeMappingId:
                BarcodeEngine.mappingsForStockItem(line.stockItemId).isEmpty
                ? null
                : BarcodeEngine.mappingsForStockItem(line.stockItemId).first.id,
            baseUnit: line.baseUnit,
            expectedQuantity: line.orderedQuantity,
            previouslyReceivedQuantity: line.receivedQuantity,
          ),
        )
        .toList(growable: false);

    final session = ReceivingSessionEngine.commit(
      ReceivingSession(
        id: 'receiving-$id',
        purchaseOrderId: order.id,
        supplierName: order.supplierName,
        status: ReceivingSessionStatus.draft,
        lines: lines,
        startedAt: now,
        updatedAt: now,
        notes: 'Created from Purchases & Receiving.',
      ),
    );

    ReceivingSessionEngine.open(sessionId: session.id, openedAt: now);

    await BusinessOSServices.engineStorage.saveReceivingSessions();

    _success(
      'Receiving started for ${order.orderNumber}. '
      'Inventory is unchanged until final acceptance.',
    );
  }

  Future<void> _recordDetectedQuantity(
    ReceivingSession session,
    ReceivingSessionLine line,
  ) async {
    final quantityController = TextEditingController(
      text:
          '${line.remainingExpectedQuantity > 0 ? line.remainingExpectedQuantity : 1}',
    );

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Receive ${line.productName}'),
        content: TextField(
          controller: quantityController,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Detected quantity',
            helperText:
                'Enter the count or use the scanner workflow when connected.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final quantity =
                  int.tryParse(quantityController.text.trim()) ?? 0;

              if (quantity <= 0) return;

              ReceivingSessionEngine.addDetectedQuantity(
                sessionId: session.id,
                lineId: line.id,
                quantity: quantity,
                detectedAt: DateTime.now(),
                barcodeMappingId: line.barcodeMappingId,
              );

              await BusinessOSServices.engineStorage.saveReceivingSessions();

              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);

              if (!mounted) return;
              setState(() {});
              _success('$quantity unit(s) detected. Stock is still unchanged.');
            },
            child: const Text('Record Quantity'),
          ),
        ],
      ),
    );

    quantityController.dispose();
  }

  Future<void> _reviewLine(
    ReceivingSession session,
    ReceivingSessionLine line,
  ) async {
    final acceptedController = TextEditingController(
      text: '${line.detectedQuantity}',
    );
    final damagedController = TextEditingController(text: '0');
    final rejectedController = TextEditingController(text: '0');

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Review ${line.productName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: acceptedController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Accepted quantity'),
            ),
            TextField(
              controller: damagedController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Damaged quantity'),
            ),
            TextField(
              controller: rejectedController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Rejected quantity'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final accepted =
                  int.tryParse(acceptedController.text.trim()) ?? 0;
              final damaged = int.tryParse(damagedController.text.trim()) ?? 0;
              final rejected =
                  int.tryParse(rejectedController.text.trim()) ?? 0;

              if (accepted < 0 || damaged < 0 || rejected < 0) return;

              final classifications = <ReceivingLineClassification>[
                if (accepted > 0) ReceivingLineClassification.expected,
                if (damaged > 0) ReceivingLineClassification.damaged,
                if (rejected > 0) ReceivingLineClassification.rejected,
              ];

              ReceivingSessionEngine.classifyLine(
                sessionId: session.id,
                lineId: line.id,
                acceptedQuantity: accepted,
                damagedQuantity: damaged,
                rejectedQuantity: rejected,
                verificationStatus:
                    ReceivingVerificationStatus.individuallyCounted,
                classifications: classifications,
                reviewedAt: DateTime.now(),
              );

              await BusinessOSServices.engineStorage.saveReceivingSessions();

              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);

              if (!mounted) return;
              setState(() {});
              _success('Receiving line reviewed.');
            },
            child: const Text('Save Review'),
          ),
        ],
      ),
    );

    acceptedController.dispose();
    damagedController.dispose();
    rejectedController.dispose();
  }

  Future<void> _requestConfirmation(ReceivingSession session) async {
    ReceivingSessionEngine.requestConfirmation(
      sessionId: session.id,
      requestedAt: DateTime.now(),
    );

    await BusinessOSServices.engineStorage.saveReceivingSessions();

    _success(
      'Receiving is ready for final acceptance. '
      'Inventory is still unchanged.',
    );
  }

  Future<void> _acceptDelivery(ReceivingSession session) async {
    final now = DateTime.now();
    final uniqueId = now.microsecondsSinceEpoch.toString();

    final acceptedLines = session.lines
        .where((line) => line.acceptedQuantity > 0)
        .toList(growable: false);

    final result = ReceivingCommitCoordinator.commit(
      sessionId: session.id,
      businessEventId: 'receiving-event-$uniqueId',
      transactionIdByReceivingLineId: {
        for (final line in acceptedLines)
          line.id: 'receiving-transaction-$uniqueId-${line.id}',
      },
      committedAt: now,
      notes: 'Accepted through Purchases & Receiving.',
    );

    await BusinessOSServices.engineStorage.saveBusinessEvents();
    await BusinessOSServices.engineStorage.saveInventoryTransactions();
    await BusinessOSServices.engineStorage.savePurchaseOrders();
    await BusinessOSServices.engineStorage.saveReceivingSessions();

    _success(
      'Delivery accepted. ${result.session.totalAcceptedQuantity} '
      'unit(s) were added to the inventory ledger.',
    );
  }

  Widget _summaryCard({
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

  Widget _orderCard(PurchaseOrder order) {
    final symbol = BusinessOSServices.settings.currencySymbol;
    final activeSessions = ReceivingSessionEngine.sessionsForPurchaseOrder(
      order.id,
    );
    final activeSession = activeSessions
        .where((session) => !session.isTerminal)
        .firstOrNull;

    return Card(
      child: ExpansionTile(
        title: Text(
          '${order.orderNumber} • ${order.supplierName}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          '${order.status.name} • '
          '${order.totalReceivedQuantity}/${order.totalOrderedQuantity} received • '
          '$symbol${order.totalCost.toStringAsFixed(2)}',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          ...order.lines.map(
            (line) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.inventory_2_outlined),
              title: Text(line.productName),
              subtitle: Text(
                '${line.receivedQuantity}/${line.orderedQuantity} received • '
                '$symbol${line.unitCost.toStringAsFixed(2)} each',
              ),
            ),
          ),
          if (activeSession == null && order.canReceive)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isWorking
                    ? null
                    : () => _run(() => _startReceiving(order)),
                icon: const Icon(Icons.local_shipping_outlined),
                label: const Text('Start Receiving'),
              ),
            ),
          if (activeSession != null) _receivingSessionPanel(activeSession),
        ],
      ),
    );
  }

  Widget _receivingSessionPanel(ReceivingSession session) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        Text(
          'Receiving Session • ${session.status.name}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        ...session.lines.map((line) {
          return Card(
            child: ListTile(
              title: Text(line.productName),
              subtitle: Text(
                'Expected ${line.expectedQuantity} • '
                'Detected ${line.detectedQuantity} • '
                'Accepted ${line.acceptedQuantity} • '
                'Damaged ${line.damagedQuantity} • '
                'Rejected ${line.rejectedQuantity}',
              ),
              trailing: Wrap(
                spacing: 8,
                children: [
                  if (session.canScan)
                    OutlinedButton(
                      onPressed: _isWorking
                          ? null
                          : () => _run(
                              () => _recordDetectedQuantity(session, line),
                            ),
                      child: const Text('Count'),
                    ),
                  if (line.detectedQuantity > 0 &&
                      !session.isTerminal &&
                      session.status !=
                          ReceivingSessionStatus.awaitingConfirmation)
                    FilledButton(
                      onPressed: _isWorking
                          ? null
                          : () => _run(() => _reviewLine(session, line)),
                      child: const Text('Review'),
                    ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
        if (!session.isTerminal &&
            session.lines.isNotEmpty &&
            session.lines.every((line) => line.isFullyClassified) &&
            session.totalAcceptedQuantity > 0 &&
            session.status != ReceivingSessionStatus.awaitingConfirmation)
          FilledButton.icon(
            onPressed: _isWorking
                ? null
                : () => _run(() => _requestConfirmation(session)),
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Request Final Confirmation'),
          ),
        if (session.canComplete)
          FilledButton.icon(
            onPressed: _isWorking
                ? null
                : () => _run(() => _acceptDelivery(session)),
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Accept Delivery and Update Stock'),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = PurchaseOrderEngine.orders;
    final activeSessions = ReceivingSessionEngine.activeSessions;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Purchases & Receiving'),
        actions: [
          FilledButton.icon(
            onPressed: _isWorking ? null : () => _run(_createPurchaseOrder),
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('New Purchase Order'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isWorking ? null : () => _run(_createPurchaseOrder),
        icon: const Icon(Icons.add_shopping_cart),
        label: const Text('New Order'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Purchases & Receiving',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          const Text(
            'Create purchase orders, count deliveries, review damaged or '
            'rejected goods, and add only accepted stock to the ledger.',
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 850 ? 4 : 2;

              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: columns,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.35,
                children: [
                  _summaryCard(
                    title: 'Purchase Orders',
                    value: '${orders.length}',
                    subtitle: 'All orders',
                    icon: Icons.shopping_cart_outlined,
                  ),
                  _summaryCard(
                    title: 'Outstanding',
                    value: '${PurchaseOrderEngine.outstandingOrders.length}',
                    subtitle: 'Awaiting stock',
                    icon: Icons.pending_actions_outlined,
                  ),
                  _summaryCard(
                    title: 'Active Receiving',
                    value: '${activeSessions.length}',
                    subtitle: 'Open sessions',
                    icon: Icons.local_shipping_outlined,
                  ),
                  _summaryCard(
                    title: 'Receivable',
                    value: '${PurchaseOrderEngine.receivableOrders.length}',
                    subtitle: 'Ready to receive',
                    icon: Icons.inventory_outlined,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          if (_isWorking) const Center(child: CircularProgressIndicator()),
          if (_message != null) ...[
            Card(
              color: _isError
                  ? Theme.of(context).colorScheme.errorContainer
                  : Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_message!),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (orders.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    const Icon(Icons.shopping_cart_outlined, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      'No purchase orders yet',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Create an order for an existing product, then receive '
                      'the delivery when it arrives.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _isWorking
                          ? null
                          : () => _run(_createPurchaseOrder),
                      icon: const Icon(Icons.add),
                      label: const Text('Create First Order'),
                    ),
                  ],
                ),
              ),
            )
          else
            ...orders.map(_orderCard),
          const SizedBox(height: 90),
        ],
      ),
    );
  }
}
