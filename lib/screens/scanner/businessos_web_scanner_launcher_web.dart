// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;

class BusinessOSWebScannerLauncher {
  BusinessOSWebScannerLauncher._();

  static Future<String?> scan() async {
    final scannerId =
        'businessos-scanner-${DateTime.now().microsecondsSinceEpoch}';

    final completer = Completer<String?>();

    StreamSubscription<html.MessageEvent>? subscription;
    Timer? timeoutTimer;

    final scannerUrl = Uri(
      path: '/businessos_scanner_v4.html',
      queryParameters: {'scannerId': scannerId, 'v': '4'},
    ).toString();

    final popup = html.window.open(
      scannerUrl,
      'businessosScanner',
      'popup=yes,width=520,height=760',
    );

    Future<void> finish(String? result) async {
      if (completer.isCompleted) {
        return;
      }

      timeoutTimer?.cancel();
      await subscription?.cancel();

      try {
        popup.close();
      } catch (_) {}

      completer.complete(result);
    }

    subscription = html.window.onMessage.listen((event) {
      if (event.origin != html.window.location.origin) {
        return;
      }

      final rawData = event.data;

      if (rawData is! String || rawData.trim().isEmpty) {
        return;
      }

      try {
        final decoded = jsonDecode(rawData);

        if (decoded is! Map<String, dynamic>) {
          return;
        }

        if (decoded['scannerId'] != scannerId) {
          return;
        }

        final type = decoded['type'] as String?;

        if (type == 'businessos-barcode-detected') {
          final code = (decoded['code'] as String?)?.trim();

          if (code != null && code.isNotEmpty) {
            finish(code);
          }

          return;
        }

        if (type == 'businessos-scanner-canceled') {
          finish(null);
          return;
        }

        if (type == 'businessos-scanner-error') {
          final error =
              decoded['error'] as String? ??
              'The camera scanner could not start.';

          if (!completer.isCompleted) {
            timeoutTimer?.cancel();
            subscription?.cancel();

            completer.completeError(StateError(error));
          }
        }
      } catch (_) {
        return;
      }
    });

    timeoutTimer = Timer(const Duration(minutes: 3), () => finish(null));

    return completer.future;
  }
}
