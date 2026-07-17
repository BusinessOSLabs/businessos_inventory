import 'package:flutter/widgets.dart';

class BusinessOSWebScanner extends StatelessWidget {
  final ValueChanged<String> onDetected;
  final ValueChanged<String> onError;

  const BusinessOSWebScanner({
    super.key,
    required this.onDetected,
    required this.onError,
  });

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
