import 'package:flutter/material.dart';

import '../../engine/barcode_engine.dart';
import '../../engine/inventory_engine.dart';
import '../../engine/product_catalog_engine.dart';
import '../../engine/stock_item_engine.dart';
import '../../models/barcode_mapping.dart';
import '../../models/catalog_product.dart';
import '../../models/stock_item.dart';
import '../../services/businessos_services.dart';
import '../scanner/businessos_camera_scanner_screen.dart';
import '../receiving/purchases_receiving_screen.dart';
import '../register/register_screen.dart';
import '../stock/add_stock_screen.dart';
import '../../widgets/scanner/smart_scan_action_sheet.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _query = '';

  List<StockItem> get _filteredItems {
    if (_query.trim().isEmpty) {
      return StockItemEngine.items;
    }

    return StockItemEngine.search(_query);
  }

  int get _totalUnits {
    return StockItemEngine.items.fold(
      0,
      (total, item) => total + InventoryEngine.availableQuantityFor(item.id),
    );
  }

  double get _inventoryValue {
    return StockItemEngine.items.fold(0, (total, item) {
      final quantity = InventoryEngine.availableQuantityFor(item.id);
      return total + (quantity * item.costBasis);
    });
  }

  int get _lowStockCount {
    return StockItemEngine.items.where((item) {
      final quantity = InventoryEngine.availableQuantityFor(item.id);
      return quantity <= item.minimumStockLevel;
    }).length;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String? _cleanOptional(String value) {
    final clean = value.trim();
    return clean.isEmpty ? null : clean;
  }

  Future<void> _showSmartScanActions({
    required StockItem item,
    required String scannedCode,
  }) async {
    final action = await SmartScanActionSheet.show(
      context: context,
      item: item,
      scannedCode: scannedCode,
      availableQuantity: InventoryEngine.availableQuantityFor(item.id),
      currencySymbol: BusinessOSServices.settings.currencySymbol,
    );

    if (!mounted || action == null) {
      return;
    }

    switch (action) {
      case SmartScanAction.addStock:
        final added = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) =>
                AddStockScreen(item: item, scannedCode: scannedCode),
          ),
        );

        if (added == true && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Stock added successfully for ${item.name}.'),
            ),
          );
        }
        break;

      case SmartScanAction.receivePurchaseOrder:
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PurchasesReceivingScreen()),
        );
        break;

      case SmartScanAction.recordSale:
      case SmartScanAction.checkout:
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const RegisterScreen()));
        break;

      case SmartScanAction.viewProduct:
        _showProductDetails(item);
        break;

      case SmartScanAction.editProduct:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Edit Product for ${item.name} is the next workflow '
              'we will connect.',
            ),
          ),
        );
        break;

      case SmartScanAction.stockCount:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Stock Count for ${item.name} is the next inventory '
              'workflow we will build.',
            ),
          ),
        );
        break;
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _scanProductCode() async {
    final scannedCode = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const BusinessOSCameraScannerScreen(
          title: 'Scan Product',
          instructions:
              'Point the camera at the product barcode. '
              'You can also tap Enter Code for a hardware scanner or manual entry.',
        ),
      ),
    );

    if (scannedCode == null || scannedCode.trim().isEmpty || !mounted) {
      return;
    }

    final code = scannedCode.trim();
    final resolution = BarcodeEngine.resolve(code);

    StockItem? matchedItem;

    if (resolution.isMatched) {
      final mapping = resolution.mapping!;

      switch (mapping.targetType) {
        case BarcodeTargetType.stockItem:
          final stockItemId = mapping.stockItemId;

          if (stockItemId != null) {
            matchedItem = StockItemEngine.findById(stockItemId);
          }
          break;

        case BarcodeTargetType.catalogProduct:
          final catalogProductId = mapping.catalogProductId;

          if (catalogProductId != null) {
            final linkedItems = StockItemEngine.forCatalogProduct(
              catalogProductId,
            );

            if (linkedItems.length == 1) {
              matchedItem = linkedItems.single;
            }
          }
          break;

        case BarcodeTargetType.packagingRule:
          break;
      }
    }

    matchedItem ??= StockItemEngine.findBySku(code);

    if (matchedItem != null) {
      await _showSmartScanActions(item: matchedItem, scannedCode: code);
      return;
    }

    final shouldCreate = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Unknown Product Code'),
        content: Text(
          'BusinessOS could not find "$code".\n\n'
          'Create a new product and permanently link this code to it?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Not Now'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.add_box_outlined),
            label: const Text('Create Product'),
          ),
        ],
      ),
    );

    if (shouldCreate == true && mounted) {
      await _addProduct(initialBarcode: code);
    }
  }

  Future<StockItem?> _addProduct({
    String? initialBarcode,
    bool addStockAfterCreation = false,
  }) async {
    StockItem? createdItem;

    final nameController = TextEditingController();
    final brandController = TextEditingController();
    final categoryController = TextEditingController();
    final skuController = TextEditingController();
    final locationController = TextEditingController();
    final costController = TextEditingController();
    final sellingPriceController = TextEditingController();
    final minimumStockController = TextEditingController(text: '0');
    final reorderLevelController = TextEditingController(text: '0');
    final barcodeController = TextEditingController(text: initialBarcode ?? '');
    final notesController = TextEditingController();

    StockItemCondition selectedCondition = StockItemCondition.newItem;
    bool tested = false;
    bool saving = false;
    String? validationMessage;

    await showDialog<void>(
      context: context,
      barrierDismissible: !saving,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, dialogSetState) {
          return AlertDialog(
            title: const Text('Add Product'),
            content: SizedBox(
              width: 560,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Product name *',
                        hintText: 'Example: Peak Milk 170g',
                      ),
                    ),
                    TextField(
                      controller: brandController,
                      decoration: const InputDecoration(labelText: 'Brand'),
                    ),
                    TextField(
                      controller: categoryController,
                      decoration: const InputDecoration(labelText: 'Category'),
                    ),
                    TextField(
                      controller: skuController,
                      decoration: const InputDecoration(
                        labelText: 'Internal SKU',
                        hintText: 'Must be unique when provided',
                      ),
                    ),
                    TextField(
                      controller: barcodeController,
                      decoration: const InputDecoration(
                        labelText: 'Barcode optional',
                      ),
                    ),
                    TextField(
                      controller: locationController,
                      decoration: const InputDecoration(
                        labelText: 'Location',
                        hintText: 'Example: Shelf A2',
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: costController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Cost price *',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: sellingPriceController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Selling price *',
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: minimumStockController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Low-stock level',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: reorderLevelController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Reorder level',
                            ),
                          ),
                        ),
                      ],
                    ),
                    DropdownButtonFormField<StockItemCondition>(
                      initialValue: selectedCondition,
                      decoration: const InputDecoration(labelText: 'Condition'),
                      items: StockItemCondition.values
                          .map(
                            (condition) => DropdownMenuItem(
                              value: condition,
                              child: Text(condition.name),
                            ),
                          )
                          .toList(),
                      onChanged: saving
                          ? null
                          : (value) {
                              if (value != null) {
                                dialogSetState(() => selectedCondition = value);
                              }
                            },
                    ),
                    CheckboxListTile(
                      value: tested,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Tested / checked'),
                      onChanged: saving
                          ? null
                          : (value) {
                              dialogSetState(() => tested = value ?? false);
                            },
                    ),
                    TextField(
                      controller: notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'Notes'),
                    ),
                    if (validationMessage != null) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          validationMessage!,
                          style: TextStyle(
                            color: Theme.of(dialogContext).colorScheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        final name = nameController.text.trim();
                        final cost = double.tryParse(costController.text);
                        final sellingPrice = double.tryParse(
                          sellingPriceController.text,
                        );
                        final minimumStock =
                            int.tryParse(minimumStockController.text) ?? 0;
                        final reorderLevel =
                            int.tryParse(reorderLevelController.text) ?? 0;

                        if (name.isEmpty ||
                            cost == null ||
                            sellingPrice == null ||
                            cost < 0 ||
                            sellingPrice < 0 ||
                            minimumStock < 0 ||
                            reorderLevel < 0) {
                          dialogSetState(() {
                            validationMessage =
                                'Enter a name and valid non-negative prices '
                                'and stock levels.';
                          });
                          return;
                        }

                        dialogSetState(() {
                          saving = true;
                          validationMessage = null;
                        });

                        final now = DateTime.now();
                        final uniqueId = now.microsecondsSinceEpoch.toString();
                        final productId = 'product-$uniqueId';
                        final stockItemId = 'stock-$uniqueId';
                        final barcode = barcodeController.text.trim();

                        try {
                          ProductCatalogEngine.commit(
                            CatalogProduct(
                              id: productId,
                              name: name,
                              category: _cleanOptional(categoryController.text),
                              brand: _cleanOptional(brandController.text),
                              matchStatus: CatalogMatchStatus.manuallyCreated,
                              matchConfidence: CatalogMatchConfidence.manual,
                              createdAt: now,
                              updatedAt: now,
                            ),
                          );

                          StockItemEngine.commit(
                            StockItem(
                              id: stockItemId,
                              catalogProductId: productId,
                              name: name,
                              category: _cleanOptional(categoryController.text),
                              internalSku: _cleanOptional(skuController.text),
                              location: _cleanOptional(locationController.text),
                              condition: selectedCondition,
                              status: StockItemStatus.active,
                              tested: tested,
                              notes: _cleanOptional(notesController.text),
                              costBasis: cost,
                              defaultSellingPrice: sellingPrice,
                              baseUnit: 'unit',
                              minimumStockLevel: minimumStock,
                              reorderLevel: reorderLevel,
                              createdAt: now,
                              updatedAt: now,
                            ),
                          );

                          if (barcode.isNotEmpty) {
                            BarcodeEngine.commit(
                              BarcodeMapping(
                                id: 'barcode-$uniqueId',
                                barcode: barcode,
                                targetType: BarcodeTargetType.stockItem,
                                stockItemId: stockItemId,
                                quantityMultiplier: 1,
                                userConfirmed: true,
                                source: 'Products & Stock',
                                createdAt: now,
                                updatedAt: now,
                              ),
                            );
                          }

                          await BusinessOSServices.engineStorage
                              .saveCatalogProducts();
                          await BusinessOSServices.engineStorage
                              .saveStockItems();

                          if (barcode.isNotEmpty) {
                            await BusinessOSServices.engineStorage
                                .saveBarcodeMappings();
                          }

                          createdItem = StockItemEngine.findById(stockItemId);

                          if (!dialogContext.mounted) return;
                          Navigator.pop(dialogContext);
                        } catch (error) {
                          dialogSetState(() {
                            saving = false;
                            validationMessage = error.toString();
                          });
                        }
                      },
                child: saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Create Product'),
              ),
            ],
          );
        },
      ),
    );

    // Let the dialog finish its closing animation before disposing
    // controllers that were attached to its text fields.
    await Future<void>.delayed(const Duration(milliseconds: 350));

    nameController.dispose();
    brandController.dispose();
    categoryController.dispose();
    skuController.dispose();
    locationController.dispose();
    costController.dispose();
    sellingPriceController.dispose();
    minimumStockController.dispose();
    reorderLevelController.dispose();
    barcodeController.dispose();
    notesController.dispose();

    if (createdItem != null && mounted) {
      setState(() {});
    }

    final item = createdItem;
    final cameFromScan =
        initialBarcode != null && initialBarcode.trim().isNotEmpty;

    final shouldAddStock = cameFromScan || addStockAfterCreation;

    if (item != null && shouldAddStock && mounted) {
      final added = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) =>
              AddStockScreen(item: item, scannedCode: initialBarcode?.trim()),
        ),
      );

      if (added == true && mounted) {
        setState(() {});

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${item.name} was created and added to stock successfully.',
            ),
          ),
        );
      }
    }

    return item;
  }

  Future<void> _assignBarcode(StockItem item) async {
    final controller = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Assign barcode to ${item.name}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Barcode',
            hintText: 'Scan or type barcode',
          ),
          onSubmitted: (_) async {
            await _saveBarcode(dialogContext, item, controller.text);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await _saveBarcode(dialogContext, item, controller.text);
            },
            child: const Text('Save Barcode'),
          ),
        ],
      ),
    );

    controller.dispose();
  }

  Future<void> _saveBarcode(
    BuildContext dialogContext,
    StockItem item,
    String rawBarcode,
  ) async {
    final barcode = rawBarcode.trim();

    if (barcode.isEmpty) return;

    final now = DateTime.now();

    BarcodeEngine.commit(
      BarcodeMapping(
        id: 'barcode-${now.microsecondsSinceEpoch}',
        barcode: barcode,
        targetType: BarcodeTargetType.stockItem,
        stockItemId: item.id,
        quantityMultiplier: 1,
        userConfirmed: true,
        source: 'Products & Stock',
        createdAt: now,
        updatedAt: now,
      ),
    );

    await BusinessOSServices.engineStorage.saveBarcodeMappings();

    if (!dialogContext.mounted) return;
    Navigator.pop(dialogContext);

    if (!mounted) return;
    setState(() {});
  }

  void _showProductDetails(StockItem item) {
    final product = item.catalogProductId == null
        ? null
        : ProductCatalogEngine.findById(item.catalogProductId!);

    final quantity = InventoryEngine.availableQuantityFor(item.id);
    final mappings = BarcodeEngine.mappingsForStockItem(item.id);
    final transactions = InventoryEngine.transactions
        .where((transaction) => transaction.stockItemId == item.id)
        .toList();

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(item.name),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detailRow('Available stock', '$quantity ${item.baseUnit}s'),
                _detailRow(
                  'Inventory value',
                  '${BusinessOSServices.settings.currencySymbol}'
                      '${(quantity * item.costBasis).toStringAsFixed(2)}',
                ),
                _detailRow('SKU', item.internalSku ?? 'Not assigned'),
                _detailRow('Category', item.category ?? 'Not assigned'),
                _detailRow('Brand', product?.brand ?? 'Not assigned'),
                _detailRow('Location', item.location ?? 'Not assigned'),
                _detailRow('Condition', item.condition.name),
                _detailRow('Status', item.status.name),
                _detailRow('Tested', item.tested == true ? 'Yes' : 'No'),
                _detailRow(
                  'Cost price',
                  '${BusinessOSServices.settings.currencySymbol}'
                      '${item.costBasis.toStringAsFixed(2)}',
                ),
                _detailRow(
                  'Selling price',
                  '${BusinessOSServices.settings.currencySymbol}'
                      '${item.defaultSellingPrice.toStringAsFixed(2)}',
                ),
                _detailRow(
                  'Potential profit each',
                  '${BusinessOSServices.settings.currencySymbol}'
                      '${item.potentialProfitPerUnit.toStringAsFixed(2)}',
                ),
                _detailRow('Low-stock level', '${item.minimumStockLevel}'),
                _detailRow('Reorder level', '${item.reorderLevel}'),
                _detailRow(
                  'Barcodes',
                  mappings.isEmpty
                      ? 'None assigned'
                      : mappings
                            .map((mapping) => mapping.normalizedBarcode)
                            .join(', '),
                ),
                _detailRow('Ledger entries', '${transactions.length}'),
                if (item.notes != null && item.notes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Notes',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(item.notes!),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              _assignBarcode(item);
            },
            icon: const Icon(Icons.qr_code),
            label: const Text('Assign Barcode'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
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

  Widget _summaryCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 26),
            const SizedBox(height: 10),
            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredItems;
    final symbol = BusinessOSServices.settings.currencySymbol;
    final isCompact = MediaQuery.sizeOf(context).width < 520;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Products & Stock'),
        actions: [
          OutlinedButton.icon(
            onPressed: _scanProductCode,
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Scan Product'),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: () => _addProduct(addStockAfterCreation: true),
            icon: const Icon(Icons.add),
            label: const Text('Add Product'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      floatingActionButton: isCompact
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _addProduct(addStockAfterCreation: true),
              icon: const Icon(Icons.add_box_outlined),
              label: const Text('Add Product'),
            ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Products & Stock',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          const Text(
            'Manage product identities, stock records, pricing, SKUs, '
            'barcodes, locations, and ledger-derived quantities.',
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
                childAspectRatio: constraints.maxWidth < 520 ? 0.86 : 1.35,
                children: [
                  _summaryCard(
                    title: 'Products',
                    value: '${StockItemEngine.items.length}',
                    subtitle: 'Stock identities',
                    icon: Icons.inventory_2_outlined,
                  ),
                  _summaryCard(
                    title: 'Units Available',
                    value: '$_totalUnits',
                    subtitle: 'From inventory ledger',
                    icon: Icons.shelves,
                  ),
                  _summaryCard(
                    title: 'Inventory Value',
                    value: '$symbol${_inventoryValue.toStringAsFixed(2)}',
                    subtitle: 'Based on cost',
                    icon: Icons.account_balance_wallet_outlined,
                  ),
                  _summaryCard(
                    title: 'Low Stock',
                    value: '$_lowStockCount',
                    subtitle: 'At or below minimum',
                    icon: Icons.warning_amber_rounded,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compactPanel = constraints.maxWidth < 520;

                  final description = Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.qr_code_scanner, size: 30),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text(
                          'Scan a product barcode or SKU. Known products open '
                          'immediately; unknown codes start a prefilled product.',
                        ),
                      ),
                    ],
                  );

                  final scanButton = FilledButton.icon(
                    onPressed: _scanProductCode,
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Scan Code'),
                  );

                  if (compactPanel) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        description,
                        const SizedBox(height: 14),
                        scanButton,
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: description),
                      const SizedBox(width: 16),
                      scanButton,
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() => _query = value);
            },
            decoration: InputDecoration(
              labelText: 'Search products',
              hintText: 'Name, category, SKU, location, or notes',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(Icons.clear),
                    ),
            ),
          ),
          const SizedBox(height: 18),
          if (items.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    const Icon(Icons.inventory_2_outlined, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      _query.isEmpty
                          ? 'No products yet'
                          : 'No matching products',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _query.isEmpty
                          ? 'Create a product and receive stock when it arrives.'
                          : 'Try another product name, SKU, category, or location.',
                      textAlign: TextAlign.center,
                    ),
                    if (_query.isEmpty) ...[
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () =>
                            _addProduct(addStockAfterCreation: true),
                        icon: const Icon(Icons.add),
                        label: const Text('Add First Product'),
                      ),
                    ],
                  ],
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: items.map((item) {
                  final quantity = InventoryEngine.availableQuantityFor(
                    item.id,
                  );
                  final lowStock = quantity <= item.minimumStockLevel;
                  final mappings = BarcodeEngine.mappingsForStockItem(item.id);

                  return ListTile(
                    onTap: () => _showProductDetails(item),
                    leading: CircleAvatar(
                      child: Icon(
                        lowStock
                            ? Icons.warning_amber_rounded
                            : Icons.inventory_2_outlined,
                      ),
                    ),
                    title: Text(
                      item.name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      '${item.internalSku ?? "No SKU"} • '
                      '${item.location ?? "No location"} • '
                      '${mappings.length} barcode${mappings.length == 1 ? "" : "s"}\n'
                      '$symbol${item.costBasis.toStringAsFixed(2)} cost • '
                      '$symbol${item.defaultSellingPrice.toStringAsFixed(2)} sell',
                    ),
                    isThreeLine: true,
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '$quantity ${item.baseUnit}${quantity == 1 ? "" : "s"}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: lowStock
                                ? Theme.of(context).colorScheme.error
                                : null,
                          ),
                        ),
                        Text(
                          lowStock ? 'Low stock' : 'Available',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 90),
        ],
      ),
    );
  }
}
