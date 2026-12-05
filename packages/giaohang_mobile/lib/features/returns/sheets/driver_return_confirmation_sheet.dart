import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/delivery_proof_watermark_service.dart';
import '../../../core/theme/mobile_ui_style.dart';
import '../../driver/screens/navigation/widgets/driver_proof_photo_field.dart';
import '../widgets/return_signature_pad.dart';
import '../utils/return_completion_guard.dart';
import '../utils/return_confirmation_strings.dart';

class DriverReturnConfirmationResult {
  const DriverReturnConfirmationResult({
    required this.receiverName,
    required this.photos,
    required this.signature,
    this.note,
  });
  final String receiverName;
  final List<DeliveryProofCapture> photos;
  final XFile signature;
  final String? note;
}

Future<DriverReturnConfirmationResult?> showDriverReturnConfirmationSheet(
  BuildContext context, {
  required DeliveryProofLocationProvider locationProvider,
  required Future<void> Function(DriverReturnConfirmationResult) onConfirm,
  CaptureProofPhoto? capturePhoto,
  DeliveryProofWatermarker? watermarkPhoto,
  DeliveryProofAddressResolver? resolveAddress,
}) => showModalBottomSheet<DriverReturnConfirmationResult>(
  context: context,
  isScrollControlled: true,
  isDismissible: false,
  enableDrag: false,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  constraints: const BoxConstraints(maxWidth: 520),
  builder: (_) => _ConfirmationSheet(
    locationProvider: locationProvider,
    onConfirm: onConfirm,
    capturePhoto: capturePhoto,
    watermarkPhoto: watermarkPhoto,
    resolveAddress: resolveAddress,
  ),
);

class _ConfirmationSheet extends StatefulWidget {
  const _ConfirmationSheet({
    required this.locationProvider,
    required this.onConfirm,
    this.capturePhoto,
    this.watermarkPhoto,
    this.resolveAddress,
  });
  final DeliveryProofLocationProvider locationProvider;
  final Future<void> Function(DriverReturnConfirmationResult) onConfirm;
  final CaptureProofPhoto? capturePhoto;
  final DeliveryProofWatermarker? watermarkPhoto;
  final DeliveryProofAddressResolver? resolveAddress;
  @override
  State<_ConfirmationSheet> createState() => _ConfirmationSheetState();
}

class _ConfirmationSheetState extends State<_ConfirmationSheet> {
  final _receiver = TextEditingController();
  final _note = TextEditingController();
  final _scroll = ScrollController();
  List<DeliveryProofCapture> _photos = [];
  ReturnSignature? _signature;
  XFile? _signatureImage;
  bool _secondStep = false, _capturing = false, _exporting = false;
  String? _error;

  @override
  void dispose() {
    _receiver.dispose();
    _note.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    return PopScope(
      canPop: !_exporting && !_capturing && !_secondStep,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_exporting && !_capturing) {
          setState(() => _secondStep = false);
        }
      },
      child: Container(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
        ),
        decoration: BoxDecoration(
          color: style.bgCard,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ReturnConfirmationStrings.title,
                style: AppTextStyles.headingMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                _secondStep
                    ? ReturnConfirmationStrings.receiverStep
                    : ReturnConfirmationStrings.photoStep,
                style: AppTextStyles.labelMedium.copyWith(color: style.accent),
              ),
              const SizedBox(height: AppSpacing.lg),
              Flexible(
                child: SingleChildScrollView(
                  controller: _scroll,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Offstage keeps the camera gallery and signature when going back.
                      Offstage(
                        offstage: _secondStep,
                        child: DriverProofPhotoField.gallery(
                          capturePhoto: widget.capturePhoto,
                          watermarkPhoto: widget.watermarkPhoto,
                          resolveAddress: widget.resolveAddress,
                          galleryTitle: ReturnConfirmationStrings.photos,
                          guidance: ReturnConfirmationStrings.guidance,
                          accent: style.accent,
                          locationProvider: widget.locationProvider,
                          enabled: !_exporting,
                          onPhotosChanged: (photos) => setState(() {
                            _photos = photos;
                            _error = null;
                          }),
                          onCaptureStateChanged: (value) =>
                              setState(() => _capturing = value),
                        ),
                      ),
                      Offstage(
                        offstage: !_secondStep,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              key: const Key('return-receiver-name'),
                              controller: _receiver,
                              enabled: !_exporting,
                              maxLength: 80,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: ReturnConfirmationStrings.receiver,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            IgnorePointer(
                              ignoring: _exporting,
                              child: ReturnSignaturePad(
                                onChanged: (value) => setState(() {
                                  _signature = value;
                                  _signatureImage = null;
                                  _error = null;
                                }),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextField(
                              controller: _note,
                              enabled: !_exporting,
                              maxLength: 4000,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: ReturnConfirmationStrings.note,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.md),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              _error!,
                              style: TextStyle(color: style.error),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _exporting || _capturing
                          ? null
                          : () {
                              if (_secondStep) {
                                if (_scroll.hasClients) _scroll.jumpTo(0);
                                setState(() {
                                  _secondStep = false;
                                  _error = null;
                                });
                              } else {
                                Navigator.pop(context);
                              }
                            },
                      child: const Text(ReturnConfirmationStrings.back),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      key: Key(
                        _secondStep
                            ? 'confirm-order-return'
                            : 'return-proof-next',
                      ),
                      onPressed: _exporting || _capturing ? null : _continue,
                      style: FilledButton.styleFrom(
                        backgroundColor: style.accent,
                        foregroundColor: style.textOnAccent,
                        minimumSize: const Size.fromHeight(52),
                      ),
                      child: Text(
                        _exporting
                            ? ReturnConfirmationStrings.saving
                            : _secondStep
                            ? ReturnConfirmationStrings.complete
                            : ReturnConfirmationStrings.next,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _continue() async {
    if (_photos.isEmpty || _photos.length > 5) {
      setState(() => _error = ReturnConfirmationStrings.requirePhotos);
      return;
    }
    if (!_secondStep) {
      if (_scroll.hasClients) _scroll.jumpTo(0);
      setState(() {
        _secondStep = true;
        _error = null;
      });
      return;
    }
    if (_receiver.text.trim().length < 2 || _signature?.isValid != true) {
      setState(() => _error = ReturnConfirmationStrings.requireReceiver);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _exporting = true);
    try {
      _signatureImage ??= XFile.fromData(
        await _signature!.toPng(),
        name: 'return_signature.png',
        mimeType: 'image/png',
      );
      if (!mounted) return;
      final result = DriverReturnConfirmationResult(
        receiverName: _receiver.text.trim(),
        photos: List.unmodifiable(_photos),
        signature: _signatureImage!,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      );
      await widget.onConfirm(result);
      if (mounted) Navigator.pop(context, result);
    } catch (error) {
      if (mounted) {
        setState(() {
          _exporting = false;
          _error = ReturnCompletionGuard.userMessage(error);
        });
      }
    }
  }
}
