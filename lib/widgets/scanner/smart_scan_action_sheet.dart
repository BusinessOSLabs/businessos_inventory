import 'package:flutter/material.dart';

import '../../models/stock_item.dart';

enum SmartScanAction {
  addStock,
  receivePurchaseOrder,
  recordSale,
  viewProduct,
  editProduct,
  stockCount,
  checkout,
}

class SmartScanActionSheet extends StatelessWidget {
  final StockItem item;
  final String scannedCode;
  final int availableQuantity;
  final String currencySymbol;

  const SmartScanActionSheet({
    super.key,
    required this.item,
    required this.scannedCode,
    required this.availableQuantity,
    required this.currencySymbol,
  });

  static Future<SmartScanAction?> show({
    required BuildContext context,
    required StockItem item,
    required String scannedCode,
    required int availableQuantity,
    required String currencySymbol,
  }) {
    return showModalBottomSheet<SmartScanAction>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SmartScanActionSheet(
        item: item,
        scannedCode: scannedCode,
        availableQuantity: availableQuantity,
        currencySymbol: currencySymbol,
      ),
    );
  }

  void _choose(BuildContext context, SmartScanAction action) {
    Navigator.pop(context, action);
  }

  Widget _actionButton({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required SmartScanAction action,
    bool primary = false,
  }) {
    final child = ListTile(
      leading: CircleAvatar(child: Icon(icon)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _choose(context, action),
    );

    if (!primary) {
      return Card(margin: const EdgeInsets.only(bottom: 8), child: child);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: Theme.of(context).colorScheme.primaryContainer,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final profit = item.defaultSellingPrice - item.costBasis;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          4,
          18,
          18 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.primaryContainer,
                    child: const Icon(Icons.check_circle_outline, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Product recognized',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.name,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _summaryRow(
                        'Available stock',
                        '$availableQuantity ${item.baseUnit}'
                            '${availableQuantity == 1 ? "" : "s"}',
                      ),
                      _summaryRow(
                        'Selling price',
                        '$currencySymbol'
                            '${item.defaultSellingPrice.toStringAsFixed(2)}',
                      ),
                      _summaryRow(
                        'Potential profit',
                        '$currencySymbol${profit.toStringAsFixed(2)} each',
                      ),
                      _summaryRow('SKU', item.internalSku ?? 'Not assigned'),
                      _summaryRow('Scanned code', scannedCode),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'What would you like to do?',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              _actionButton(
                context: context,
                icon: Icons.add_box_outlined,
                title: 'Add Stock',
                subtitle: 'Add reseller inventory or stock already on hand.',
                action: SmartScanAction.addStock,
                primary: true,
              ),
              _actionButton(
                context: context,
                icon: Icons.local_shipping_outlined,
                title: 'Receive Purchase Order',
                subtitle: 'Receive stock from a formal supplier order.',
                action: SmartScanAction.receivePurchaseOrder,
              ),
              _actionButton(
                context: context,
                icon: Icons.point_of_sale_outlined,
                title: 'Record Sale',
                subtitle: 'Open the Register and sell this product.',
                action: SmartScanAction.recordSale,
              ),
              _actionButton(
                context: context,
                icon: Icons.visibility_outlined,
                title: 'View Product',
                subtitle: 'Review stock, prices, barcodes, and history.',
                action: SmartScanAction.viewProduct,
              ),
              _actionButton(
                context: context,
                icon: Icons.edit_outlined,
                title: 'Edit Product',
                subtitle: 'Change product details, prices, or location.',
                action: SmartScanAction.editProduct,
              ),
              _actionButton(
                context: context,
                icon: Icons.fact_check_outlined,
                title: 'Stock Count',
                subtitle: 'Record the physically counted quantity.',
                action: SmartScanAction.stockCount,
              ),
              _actionButton(
                context: context,
                icon: Icons.shopping_cart_checkout,
                title: 'Checkout',
                subtitle: 'Add the product to a checkout cart.',
                action: SmartScanAction.checkout,
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
}
