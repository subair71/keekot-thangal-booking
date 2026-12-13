import '../../../app/theme/app_theme.dart';

import 'package:keekot_thangal/core/widgets/adaptive_presentation.dart';

import '../../../core/localization/app_language.dart';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Closing this dialog disposes the camera before verifying the pass.
class PassScannerDialog extends StatefulWidget {
  const PassScannerDialog({super.key});

  @override
  State<PassScannerDialog> createState() => _PassScannerDialogState();
}

class _PassScannerDialogState extends State<PassScannerDialog> {
  final controller = MobileScannerController(
    facing: CameraFacing.back,
    formats: const [BarcodeFormat.qrCode],
  );
  bool captured = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scanner = MobileScanner(
      controller: controller,
      onDetect: (capture) {
        if (captured || !mounted) return;
        for (final barcode in capture.barcodes) {
          final value = barcode.rawValue?.trim();
          if (value == null || value.isEmpty) continue;
          captured = true;
          Navigator.of(context).pop(value);
          break;
        }
      },
      errorBuilder: (context, error) => const ColoredBox(
        color: Color(0xFFF2F5F3),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: AppText(
            'Camera unavailable. Allow camera access in your browser settings and try again, or close this scanner and paste the QR token.',
          ),
        ),
      ),
    );
    const instructions = AppText(
      'Point the camera at the QR code. A valid pass confirms the visit automatically.',
    );
    final close = TextButton(
      onPressed: () => Navigator.pop(context),
      child: const AppText('Close scanner'),
    );
    if (SanctuaryLayout.mobile(context)) {
      return Scaffold(
        appBar: AppBar(
          leading: const BackButton(),
          title: const AppText('Scan visitor pass'),
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              const Padding(padding: EdgeInsets.all(16), child: instructions),
              Expanded(child: SizedBox.expand(child: scanner)),
              close,
            ],
          ),
        ),
      );
    }
    return MaqamAlertDialog(
      scrollable: true,
      title: const AppText('Scan visitor pass'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            instructions,
            const SizedBox(height: 16),
            AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: scanner,
              ),
            ),
          ],
        ),
      ),
      actions: [close],
    );
  }
}
