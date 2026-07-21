import 'package:flutter/material.dart';

import '../../models/business_profile.dart';
import '../../services/businessos_services.dart';

class SetupCurrencyOption {
  final String code;
  final String name;
  final String symbol;

  const SetupCurrencyOption({
    required this.code,
    required this.name,
    required this.symbol,
  });
}

class SetupScreen extends StatefulWidget {
  final VoidCallback onSetupComplete;

  const SetupScreen({super.key, required this.onSetupComplete});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final TextEditingController _businessNameController = TextEditingController();

  SetupCurrencyOption? _selectedCurrency;
  bool _isSaving = false;
  String? _errorMessage;

  final List<SetupCurrencyOption> _currencies = const [
    SetupCurrencyOption(code: 'USD', name: 'US Dollar', symbol: r'$'),
    SetupCurrencyOption(code: 'NGN', name: 'Nigerian Naira', symbol: '₦'),
    SetupCurrencyOption(code: 'EUR', name: 'Euro', symbol: '€'),
    SetupCurrencyOption(code: 'GBP', name: 'British Pound', symbol: '£'),
    SetupCurrencyOption(code: 'GHS', name: 'Ghanaian Cedi', symbol: 'GH₵'),
    SetupCurrencyOption(code: 'KES', name: 'Kenyan Shilling', symbol: 'KSh'),
    SetupCurrencyOption(code: 'ZAR', name: 'South African Rand', symbol: 'R'),
    SetupCurrencyOption(code: 'CAD', name: 'Canadian Dollar', symbol: r'C$'),
    SetupCurrencyOption(code: 'AUD', name: 'Australian Dollar', symbol: r'A$'),
    SetupCurrencyOption(code: 'JPY', name: 'Japanese Yen', symbol: '¥'),
    SetupCurrencyOption(code: 'CNY', name: 'Chinese Yuan', symbol: '¥'),
    SetupCurrencyOption(code: 'INR', name: 'Indian Rupee', symbol: '₹'),
  ];

  @override
  void dispose() {
    _businessNameController.dispose();
    super.dispose();
  }

  Future<void> chooseCurrency() async {
    var searchQuery = '';

    final selected = await showModalBottomSheet<SetupCurrencyOption>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, sheetSetState) {
            final query = searchQuery.trim().toLowerCase();

            final filteredCurrencies = _currencies.where((currency) {
              return query.isEmpty ||
                  currency.name.toLowerCase().contains(query) ||
                  currency.code.toLowerCase().contains(query) ||
                  currency.symbol.toLowerCase().contains(query);
            }).toList();

            return FractionallySizedBox(
              heightFactor: 0.88,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  MediaQuery.viewInsetsOf(context).bottom + 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Choose your currency',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      autofocus: true,
                      onChanged: (value) {
                        sheetSetState(() {
                          searchQuery = value;
                        });
                      },
                      decoration: const InputDecoration(
                        labelText: 'Search currencies',
                        hintText: 'Dollar, Naira, USD, NGN...',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: filteredCurrencies.isEmpty
                          ? const Center(
                              child: Text('No currencies match your search.'),
                            )
                          : ListView.separated(
                              itemCount: filteredCurrencies.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 6),
                              itemBuilder: (context, index) {
                                final currency = filteredCurrencies[index];
                                final isSelected =
                                    currency.code == _selectedCurrency?.code;

                                return Card(
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      child: Text(currency.symbol),
                                    ),
                                    title: Text(currency.name),
                                    subtitle: Text(currency.code),
                                    trailing: isSelected
                                        ? const Icon(
                                            Icons.check_circle,
                                            color: Colors.green,
                                          )
                                        : const Icon(Icons.chevron_right),
                                    onTap: () {
                                      Navigator.pop(sheetContext, currency);
                                    },
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (selected == null || !mounted) return;

    setState(() {
      _selectedCurrency = selected;
      _errorMessage = null;
    });
  }

  Future<void> completeSetup() async {
    final selectedCurrency = _selectedCurrency;

    if (selectedCurrency == null) {
      setState(() {
        _errorMessage = 'Please choose your business currency.';
      });
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await BusinessOSServices.settings.setCurrency(
        code: selectedCurrency.code,
        name: selectedCurrency.name,
        symbol: selectedCurrency.symbol,
      );

      final businessName = _businessNameController.text.trim();

      if (businessName.isNotEmpty) {
        final now = DateTime.now();

        await BusinessOSServices.businessProfile.saveProfile(
          BusinessProfile(
            businessName: businessName,
            createdAt: now,
            updatedAt: now,
          ),
        );

        await BusinessOSServices.analytics.trackBusinessProfileCreated();
      }

      await BusinessOSServices.settings.completeOnboarding();

      if (!mounted) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.onSetupComplete();
        }
      });
    } catch (error, stackTrace) {
      debugPrint('BusinessOS setup failed: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _errorMessage = 'Setup could not be completed. Please try again.';
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 520;
    final selectedCurrency = _selectedCurrency;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(isMobile ? 16 : 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: EdgeInsets.all(isMobile ? 22 : 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.inventory_2_outlined,
                        size: isMobile ? 56 : 64,
                        color: Colors.deepPurple,
                      ),
                      SizedBox(height: isMobile ? 16 : 20),
                      Text(
                        'Welcome to BusinessOS Inventory',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: isMobile ? 24 : 28,
                          height: 1.15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Let’s prepare BusinessOS for your business.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: isMobile ? 15 : 16,
                        ),
                      ),
                      SizedBox(height: isMobile ? 24 : 28),
                      TextField(
                        controller: _businessNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Business name',
                          hintText: 'Optional — example: Jay’s Store',
                          helperText:
                              'You can add or change this later in Settings.',
                          helperMaxLines: 2,
                          prefixIcon: Icon(Icons.storefront_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 18),
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: _isSaving ? null : chooseCurrency,
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Business currency',
                            prefixIcon: Icon(Icons.payments_outlined),
                            suffixIcon: Icon(Icons.keyboard_arrow_down),
                            border: OutlineInputBorder(),
                          ),
                          child: Text(
                            selectedCurrency == null
                                ? 'Choose a currency'
                                : '${selectedCurrency.name} '
                                      '(${selectedCurrency.code}) — '
                                      '${selectedCurrency.symbol}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: selectedCurrency == null
                                  ? Colors.grey.shade700
                                  : null,
                            ),
                          ),
                        ),
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: _isSaving ? null : completeSetup,
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.arrow_forward),
                          label: Text(
                            _isSaving
                                ? 'Preparing BusinessOS...'
                                : 'Start Using BusinessOS',
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Your setup and business records remain stored '
                        'locally on this device.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
