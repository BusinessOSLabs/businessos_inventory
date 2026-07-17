import 'package:flutter/material.dart';

import '../../engine/business_event_engine.dart';
import '../../engine/inventory_engine.dart';
import '../../models/business_event.dart';
import '../../models/inventory_transaction.dart';
import '../../models/stock_item.dart';
import '../../services/businessos_services.dart';

enum StockAcquisitionType {
  resellerPurchase,
  stockAlreadyOwned,
  informalPurchase,
  other,
}

class AddStockScreen extends StatefulWidget {
  final StockItem item;
  final String? scannedCode;

  const AddStockScreen({super.key, required this.item, this.scannedCode});

  @override
  State<AddStockScreen> createState() => _AddStockScreenState();
}

class _AddStockScreenState extends State<AddStockScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _quantityController;
  late final TextEditingController _unitCostController;
  late final TextEditingController _sellingPriceController;
  late final TextEditingController _sourceController;
  late final TextEditingController _locationController;
  late final TextEditingController _notesController;

  StockAcquisitionType _acquisitionType = StockAcquisitionType.resellerPurchase;

  late StockItemCondition _condition;

  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    _quantityController = TextEditingController(text: '1');
    _unitCostController = TextEditingController(
      text: widget.item.costBasis.toStringAsFixed(2),
    );
    _sellingPriceController = TextEditingController(
      text: widget.item.defaultSellingPrice.toStringAsFixed(2),
    );
    _sourceController = TextEditingController();
    _locationController = TextEditingController(
      text: widget.item.location ?? '',
    );
    _notesController = TextEditingController();

    _condition = widget.item.condition;
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _unitCostController.dispose();
    _sellingPriceController.dispose();
    _sourceController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String get _currencySymbol {
    return BusinessOSServices.settings.currencySymbol;
  }

  String _acquisitionLabel(StockAcquisitionType type) {
    return switch (type) {
      StockAcquisitionType.resellerPurchase => 'Reseller purchase',
      StockAcquisitionType.stockAlreadyOwned => 'Stock already on hand',
      StockAcquisitionType.informalPurchase => 'Informal purchase',
      StockAcquisitionType.other => 'Other acquisition',
    };
  }

  InventoryTransactionType get _transactionType {
    return _acquisitionType == StockAcquisitionType.resellerPurchase
        ? InventoryTransactionType.resellerLotReceipt
        : InventoryTransactionType.quickAdd;
  }

  BusinessEventType get _businessEventType {
    return _acquisitionType == StockAcquisitionType.resellerPurchase
        ? BusinessEventType.resellerLotCreated
        : BusinessEventType.quickAddCompleted;
  }

  Future<void> _saveStock() async {
    if (_isSaving || !_formKey.currentState!.validate()) {
      return;
    }

    final quantity = int.parse(_quantityController.text.trim());
    final unitCost = double.parse(_unitCostController.text.trim());
    final sellingPrice = double.parse(_sellingPriceController.text.trim());

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final now = DateTime.now();
      final uniqueId = now.microsecondsSinceEpoch.toString();

      final eventId = 'stock-add-event-$uniqueId';
      final transactionId = 'stock-add-transaction-$uniqueId';

      final metadata = <String, dynamic>{
        'workflow': 'addStock',
        'acquisitionType': _acquisitionType.name,
        'source': _sourceController.text.trim(),
        'condition': _condition.name,
        'location': _locationController.text.trim(),
        'scannedCode': widget.scannedCode,
        'quantity': quantity,
        'unitCost': unitCost,
        'unitSellingPrice': sellingPrice,
      };

      final event = BusinessEvent(
        id: eventId,
        type: _businessEventType,
        status: BusinessEventStatus.completed,
        createdAt: now,
        completedAt: now,
        relatedProductIds: [widget.item.id],
        relatedTransactionIds: [transactionId],
        reason: _acquisitionLabel(_acquisitionType),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        metadata: metadata,
      );

      final transaction = InventoryTransaction(
        id: transactionId,
        stockItemId: widget.item.id,
        businessEventId: eventId,
        type: _transactionType,
        status: InventoryTransactionStatus.completed,
        quantityChange: quantity,
        baseUnit: widget.item.baseUnit,
        unitCost: unitCost,
        unitSellingPrice: sellingPrice,
        reason: _acquisitionLabel(_acquisitionType),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        createdAt: now,
        completedAt: now,
        metadata: metadata,
      );

      BusinessEventEngine.commit(event);
      InventoryEngine.commit(transaction);

      await BusinessOSServices.engineStorage.saveBusinessEvents();
      await BusinessOSServices.engineStorage.saveInventoryTransactions();

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _errorMessage = error.toString();
      });
    }
  }

  String? _requiredPositiveInteger(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');

    if (parsed == null || parsed <= 0) {
      return 'Enter a quantity greater than zero.';
    }

    return null;
  }

  String? _requiredNonNegativeMoney(String? value) {
    final parsed = double.tryParse(value?.trim() ?? '');

    if (parsed == null || parsed < 0) {
      return 'Enter a valid amount.';
    }

    return null;
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 14),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentQuantity = InventoryEngine.availableQuantityFor(
      widget.item.id,
    );

    final parsedQuantity = int.tryParse(_quantityController.text.trim()) ?? 0;
    final parsedCost = double.tryParse(_unitCostController.text.trim()) ?? 0;

    final stockValueIncrease = parsedQuantity * parsedCost;

    return Scaffold(
      appBar: AppBar(title: const Text('Add Stock')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              widget.item.name,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              'Add acquired inventory without creating a purchase order.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _summaryRow(
                      'Current stock',
                      '$currentQuantity ${widget.item.baseUnit}'
                          '${currentQuantity == 1 ? "" : "s"}',
                    ),
                    _summaryRow(
                      'SKU',
                      widget.item.internalSku ?? 'Not assigned',
                    ),
                    if (widget.scannedCode != null)
                      _summaryRow('Scanned code', widget.scannedCode!),
                    _summaryRow(
                      'Estimated value added',
                      '$_currencySymbol'
                          '${stockValueIncrease.toStringAsFixed(2)}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            DropdownButtonFormField<StockAcquisitionType>(
              initialValue: _acquisitionType,
              decoration: const InputDecoration(
                labelText: 'How was this stock acquired?',
                prefixIcon: Icon(Icons.inventory_2_outlined),
              ),
              items: StockAcquisitionType.values
                  .map(
                    (type) => DropdownMenuItem(
                      value: type,
                      child: Text(_acquisitionLabel(type)),
                    ),
                  )
                  .toList(),
              onChanged: _isSaving
                  ? null
                  : (value) {
                      if (value == null) return;

                      setState(() {
                        _acquisitionType = value;
                      });
                    },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _quantityController,
              keyboardType: TextInputType.number,
              validator: _requiredPositiveInteger,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Quantity to add *',
                suffixText: widget.item.baseUnit,
                prefixIcon: const Icon(Icons.add_box_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _unitCostController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: _requiredNonNegativeMoney,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Cost per unit *',
                      prefixText: _currencySymbol,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _sellingPriceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: _requiredNonNegativeMoney,
                    decoration: InputDecoration(
                      labelText: 'Selling price *',
                      prefixText: _currencySymbol,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<StockItemCondition>(
              initialValue: _condition,
              decoration: const InputDecoration(
                labelText: 'Condition',
                prefixIcon: Icon(Icons.verified_outlined),
              ),
              items: StockItemCondition.values
                  .map(
                    (condition) => DropdownMenuItem(
                      value: condition,
                      child: Text(condition.name),
                    ),
                  )
                  .toList(),
              onChanged: _isSaving
                  ? null
                  : (value) {
                      if (value == null) return;

                      setState(() {
                        _condition = value;
                      });
                    },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _sourceController,
              decoration: const InputDecoration(
                labelText: 'Source optional',
                hintText: 'Example: thrift store, liquidation lot, wholesaler',
                prefixIcon: Icon(Icons.storefront_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'Storage location optional',
                hintText: 'Example: Shelf 2 or Garage Bin A',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes optional',
                prefixIcon: Icon(Icons.notes_outlined),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(_errorMessage!),
                ),
              ),
            ],
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _isSaving ? null : _saveStock,
              icon: _isSaving
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_circle_outline),
              label: Padding(
                padding: const EdgeInsets.symmetric(vertical: 15),
                child: Text(
                  _isSaving ? 'Adding Stock…' : 'Confirm and Add to Stock',
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'This creates a completed inventory-ledger transaction. '
              'The available quantity and inventory value update immediately.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
