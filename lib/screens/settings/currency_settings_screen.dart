import 'package:flutter/material.dart';

import '../../services/businessos_services.dart';

class CurrencyOption {
  final String code;
  final String name;
  final String symbol;

  const CurrencyOption({
    required this.code,
    required this.name,
    required this.symbol,
  });
}

class CurrencySettingsScreen extends StatefulWidget {
  const CurrencySettingsScreen({super.key});

  @override
  State<CurrencySettingsScreen> createState() => _CurrencySettingsScreenState();
}

class _CurrencySettingsScreenState extends State<CurrencySettingsScreen> {
  final TextEditingController _searchController = TextEditingController();

  final List<CurrencyOption> currencies = const [
    CurrencyOption(code: 'USD', name: 'US Dollar', symbol: r'$'),
    CurrencyOption(code: 'NGN', name: 'Nigerian Naira', symbol: '₦'),
    CurrencyOption(code: 'EUR', name: 'Euro', symbol: '€'),
    CurrencyOption(code: 'GBP', name: 'British Pound', symbol: '£'),
    CurrencyOption(code: 'GHS', name: 'Ghanaian Cedi', symbol: 'GH₵'),
    CurrencyOption(code: 'KES', name: 'Kenyan Shilling', symbol: 'KSh'),
    CurrencyOption(code: 'ZAR', name: 'South African Rand', symbol: 'R'),
    CurrencyOption(code: 'CAD', name: 'Canadian Dollar', symbol: r'C$'),
    CurrencyOption(code: 'AUD', name: 'Australian Dollar', symbol: r'A$'),
    CurrencyOption(code: 'JPY', name: 'Japanese Yen', symbol: '¥'),
    CurrencyOption(code: 'CNY', name: 'Chinese Yuan', symbol: '¥'),
    CurrencyOption(code: 'INR', name: 'Indian Rupee', symbol: '₹'),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CurrencyOption> get filteredCurrencies {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) return currencies;

    return currencies.where((currency) {
      return currency.name.toLowerCase().contains(query) ||
          currency.code.toLowerCase().contains(query) ||
          currency.symbol.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> selectCurrency(CurrencyOption currency) async {
    final currentCode = BusinessOSServices.settings.currencyCode;

    if (currency.code == currentCode) {
      return;
    }

    await BusinessOSServices.settings.setCurrency(
      code: currency.code,
      name: currency.name,
      symbol: currency.symbol,
    );

    await BusinessOSServices.analytics.trackCurrencyChanged();

    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${currency.name} selected.')));

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final settings = BusinessOSServices.settings;

    return Scaffold(
      appBar: AppBar(title: const Text('Currency')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Choose your business currency.',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          Text(
            'Search by name, code, or symbol. This only changes how money appears in BusinessOS.',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 15),
          ),
          const SizedBox(height: 24),
          ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: Text('${settings.currencyName} (${settings.currencyCode})'),
            subtitle: Text('Current symbol: ${settings.currencySymbol}'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Search currency',
              hintText: 'Example: Dollar, Naira, USD, NGN',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          ...filteredCurrencies.map((currency) {
            final isSelected = currency.code == settings.currencyCode;

            return Card(
              child: ListTile(
                leading: CircleAvatar(child: Text(currency.symbol)),
                title: Text(currency.name),
                subtitle: Text(currency.code),
                trailing: isSelected
                    ? const Icon(Icons.check_circle, color: Colors.green)
                    : const Icon(Icons.chevron_right),
                onTap: isSelected ? null : () => selectCurrency(currency),
              ),
            );
          }),
        ],
      ),
    );
  }
}
