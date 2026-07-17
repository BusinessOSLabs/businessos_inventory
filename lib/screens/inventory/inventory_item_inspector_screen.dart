import 'package:flutter/material.dart';

import '../../engine/barcode_engine.dart';
import '../../engine/inventory_engine.dart';
import '../../engine/product_catalog_engine.dart';
import '../../models/inventory_transaction.dart';
import '../../models/stock_item.dart';
import '../../services/businessos_services.dart';

class InventoryItemInspectorScreen extends StatelessWidget {
  final StockItem item;

  const InventoryItemInspectorScreen({super.key, required this.item});

  String get _currencySymbol {
    return BusinessOSServices.settings.currencySymbol;
  }

  String _transactionLabel(InventoryTransactionType type) {
    return switch (type) {
      InventoryTransactionType.openingStock => 'Opening stock',
      InventoryTransactionType.purchaseReceipt => 'Purchase-order receipt',
      InventoryTransactionType.quickAdd => 'Stock added',
      InventoryTransactionType.resellerLotReceipt =>
        'Reseller inventory acquired',
      InventoryTransactionType.unplannedDelivery => 'Unplanned stock receipt',
      InventoryTransactionType.sale => 'Sale',
      InventoryTransactionType.returnToStock => 'Returned to stock',
      InventoryTransactionType.damage => 'Damaged stock',
      InventoryTransactionType.expiration => 'Expired stock',
      InventoryTransactionType.supplierShortage => 'Supplier shortage',
      InventoryTransactionType.excessDelivery => 'Excess delivery',
      InventoryTransactionType.stockAdjustment => 'Stock adjustment',
      InventoryTransactionType.inventoryCountAdjustment =>
        'Inventory count adjustment',
      InventoryTransactionType.transferIn => 'Transfer in',
      InventoryTransactionType.transferOut => 'Transfer out',
      InventoryTransactionType.reservation => 'Reserved',
      InventoryTransactionType.releaseReservation => 'Reservation released',
      InventoryTransactionType.correction => 'Correction',
      InventoryTransactionType.reversal => 'Reversal',
    };
  }

  String _formatDateTime(DateTime date) {
    final hour = date.hour == 0
        ? 12
        : date.hour > 12
        ? date.hour - 12
        : date.hour;

    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '${date.month}/${date.day}/${date.year} '
        '$hour:$minute $period';
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 16),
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
    final quantity = InventoryEngine.availableQuantityFor(item.id);

    final inventoryValue = quantity * item.costBasis;

    final catalogProduct = item.catalogProductId == null
        ? null
        : ProductCatalogEngine.findById(item.catalogProductId!);

    final barcodes = BarcodeEngine.mappingsForStockItem(item.id);

    final transactions = InventoryEngine.transactionsForStockItem(item.id);

    final latestTransaction = transactions.isEmpty ? null : transactions.first;

    return Scaffold(
      appBar: AppBar(title: Text(item.name)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            item.name,
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          const Text('Live inventory information from the BusinessOS ledger.'),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  _detailRow(
                    'Available stock',
                    '$quantity ${item.baseUnit}'
                        '${quantity == 1 ? "" : "s"}',
                  ),
                  _detailRow(
                    'Inventory value',
                    '$_currencySymbol'
                        '${inventoryValue.toStringAsFixed(2)}',
                  ),
                  _detailRow(
                    'Cost per unit',
                    '$_currencySymbol'
                        '${item.costBasis.toStringAsFixed(2)}',
                  ),
                  _detailRow(
                    'Selling price',
                    '$_currencySymbol'
                        '${item.defaultSellingPrice.toStringAsFixed(2)}',
                  ),
                  _detailRow(
                    'Potential profit each',
                    '$_currencySymbol'
                        '${item.potentialProfitPerUnit.toStringAsFixed(2)}',
                  ),
                  _detailRow('SKU', item.internalSku ?? 'Not assigned'),
                  _detailRow(
                    'Category',
                    item.category ?? catalogProduct?.category ?? 'Not assigned',
                  ),
                  _detailRow('Brand', catalogProduct?.brand ?? 'Not assigned'),
                  _detailRow('Location', item.location ?? 'Not assigned'),
                  _detailRow('Condition', item.condition.name),
                  _detailRow(
                    'Barcodes',
                    barcodes.isEmpty
                        ? 'Not assigned'
                        : barcodes
                              .map((mapping) => mapping.normalizedBarcode)
                              .join(', '),
                  ),
                  _detailRow('Ledger entries', '${transactions.length}'),
                  _detailRow(
                    'Latest stock activity',
                    latestTransaction == null
                        ? 'No stock transaction recorded'
                        : _transactionLabel(latestTransaction.type),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Inventory History',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          if (transactions.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'No inventory transaction has been recorded for this '
                  'product yet.',
                ),
              ),
            )
          else
            ...transactions.map(
              (transaction) => Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Icon(
                      transaction.quantityChange > 0 ? Icons.add : Icons.remove,
                    ),
                  ),
                  title: Text(
                    _transactionLabel(transaction.type),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${_formatDateTime(transaction.createdAt)}'
                    '${transaction.reason == null ? "" : "\n${transaction.reason}"}',
                  ),
                  trailing: Text(
                    '${transaction.quantityChange > 0 ? "+" : ""}'
                    '${transaction.quantityChange}',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: transaction.quantityChange > 0
                          ? Colors.green
                          : Colors.red,
                    ),
                  ),
                ),
              ),
            ),
          if (item.notes != null && item.notes!.trim().isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'Notes',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Text(item.notes!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
