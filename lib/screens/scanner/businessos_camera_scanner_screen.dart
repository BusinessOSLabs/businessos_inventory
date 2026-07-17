import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'businessos_web_scanner_launcher_stub.dart'
    if (dart.library.html) 'businessos_web_scanner_launcher_web.dart';

class BusinessOSCameraScannerScreen extends StatefulWidget {
  final String title;
  final String instructions;

  const BusinessOSCameraScannerScreen({
    super.key,
    this.title = 'Scan Product',
    this.instructions = 'Point the camera at the product barcode.',
  });

  @override
  State<BusinessOSCameraScannerScreen> createState() =>
      _BusinessOSCameraScannerScreenState();
}

class _BusinessOSCameraScannerScreenState
    extends State<BusinessOSCameraScannerScreen> {
  bool _isOpeningScanner = false;
  String? _errorMessage;

  Future<void> _openWebScanner() async {
    if (_isOpeningScanner) {
      return;
    }

    setState(() {
      _isOpeningScanner = true;
      _errorMessage = null;
    });

    try {
      final code = await BusinessOSWebScannerLauncher.scan();

      if (!mounted) {
        return;
      }

      if (code != null && code.trim().isNotEmpty) {
        Navigator.pop(context, code.trim());
        return;
      }

      setState(() {
        _isOpeningScanner = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isOpeningScanner = false;
        _errorMessage = error.toString();
      });
    }
  }

  Future<void> _enterCodeManually() async {
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Enter Product Code'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Barcode or SKU',
            hintText: 'Type the code or use a hardware scanner',
            prefixIcon: Icon(Icons.keyboard),
          ),
          onSubmitted: (value) {
            final code = value.trim();

            if (code.isNotEmpty) {
              Navigator.pop(dialogContext, code);
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final code = controller.text.trim();

              if (code.isNotEmpty) {
                Navigator.pop(dialogContext, code);
              }
            },
            child: const Text('Use Code'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (!mounted || result == null || result.trim().isEmpty) {
      return;
    }

    Navigator.pop(context, result.trim());
  }

  void _handleNativeDetection(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();

      if (value == null || value.isEmpty) {
        continue;
      }

      Navigator.pop(context, value);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: MobileScanner(onDetect: _handleNativeDetection),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(26),
                child: Column(
                  children: [
                    const Icon(Icons.qr_code_scanner, size: 64),
                    const SizedBox(height: 18),
                    Text(
                      widget.title,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 10),
                    Text(widget.instructions, textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _isOpeningScanner ? null : _openWebScanner,
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          child: Text(
                            _isOpeningScanner
                                ? 'Camera Scanner Open'
                                : 'Open Camera Scanner',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _enterCodeManually,
                        icon: const Icon(Icons.keyboard),
                        label: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 15),
                          child: Text('Enter Code or Use Hardware Scanner'),
                        ),
                      ),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 18),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
