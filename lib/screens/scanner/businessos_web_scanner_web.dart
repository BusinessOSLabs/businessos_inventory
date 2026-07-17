import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

@JS('businessOSStartScanner')
external JSPromise<JSAny?> _businessOSStartScanner(
  JSString elementId,
  JSFunction onDetected,
  JSFunction onError,
);

@JS('businessOSStopScanner')
external void _businessOSStopScanner(JSString elementId);

class BusinessOSWebScanner extends StatefulWidget {
  final ValueChanged<String> onDetected;
  final ValueChanged<String> onError;

  const BusinessOSWebScanner({
    super.key,
    required this.onDetected,
    required this.onError,
  });

  @override
  State<BusinessOSWebScanner> createState() => _BusinessOSWebScannerState();
}

class _BusinessOSWebScannerState extends State<BusinessOSWebScanner> {
  late final String _elementId;
  late final String _viewType;

  bool _started = false;

  @override
  void initState() {
    super.initState();

    final uniqueId = DateTime.now().microsecondsSinceEpoch;

    _elementId = 'businessos-scanner-$uniqueId';
    _viewType = 'businessos-scanner-view-$uniqueId';

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (
      int viewId, {
      Object? params,
    }) {
      final element = web.HTMLDivElement()..id = _elementId;

      element.style
        ..width = '100%'
        ..height = '100%'
        ..backgroundColor = '#000000'
        ..borderRadius = '18px'
        ..overflow = 'hidden';

      return element;
    });
  }

  void _startScanner() {
    if (_started) {
      return;
    }

    _started = true;

    final detectedCallback = ((JSString rawCode) {
      final code = rawCode.toDart.trim();

      if (code.isNotEmpty) {
        widget.onDetected(code);
      }
    }).toJS;

    final errorCallback = ((JSString rawError) {
      final error = rawError.toDart.trim();

      widget.onError(
        error.isEmpty ? 'The browser camera scanner could not start.' : error,
      );
    }).toJS;

    _businessOSStartScanner(
      _elementId.toJS,
      detectedCallback,
      errorCallback,
    ).toDart.catchError((Object error) {
      widget.onError('Unable to start the web scanner: $error');

      return null;
    });
  }

  @override
  void dispose() {
    _businessOSStopScanner(_elementId.toJS);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(
      viewType: _viewType,
      onPlatformViewCreated: (_) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _startScanner());
      },
    );
  }
}
