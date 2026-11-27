import 'dart:typed_data';
import '../../widgets/driver_ui_tokens.dart';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../../../core/services/reverse_geocoding_service.dart';
import '../../../../../core/services/delivery_proof_watermark_service.dart';
import '../../../../../core/services/delivery_proof_service.dart';
import 'driver_proof_photo_gallery.dart';

typedef CaptureProofPhoto = Future<XFile?> Function();

class DriverProofPhotoField extends StatefulWidget {
  const DriverProofPhotoField({
    super.key,
    required this.accent,
    required ValueChanged<DeliveryProofCapture?> this.onChanged,
    required this.locationProvider,
    this.guidance = 'Chụp rõ kiện hàng và bối cảnh bàn giao',
    this.capturePhoto,
    this.resolveAddress,
    this.watermarkPhoto,
  }) : onPhotosChanged = null,
       galleryTitle = null,
       onCaptureStateChanged = null,
       enabled = true;

  const DriverProofPhotoField.gallery({
    super.key,
    required String this.galleryTitle,
    required this.guidance,
    required this.accent,
    required this.locationProvider,
    required ValueChanged<List<DeliveryProofCapture>> this.onPhotosChanged,
    required this.onCaptureStateChanged,
    required this.enabled,
    this.capturePhoto,
    this.resolveAddress,
    this.watermarkPhoto,
  }) : onChanged = null;

  final Color accent;
  final ValueChanged<DeliveryProofCapture?>? onChanged;
  final ValueChanged<List<DeliveryProofCapture>>? onPhotosChanged;
  final String? galleryTitle;
  final ValueChanged<bool>? onCaptureStateChanged;
  final bool enabled;
  final DeliveryProofLocationProvider locationProvider;
  final String guidance;
  final CaptureProofPhoto? capturePhoto;
  final DeliveryProofAddressResolver? resolveAddress;
  final DeliveryProofWatermarker? watermarkPhoto;

  @override
  State<DriverProofPhotoField> createState() => _DriverProofPhotoFieldState();
}

class _DriverProofPhotoFieldState extends State<DriverProofPhotoField> {
  final _photos = <({Uint8List bytes, DeliveryProofCapture proof})>[];
  bool _isCapturing = false;
  String? _error;

  bool get _usesGallery => widget.galleryTitle != null;

  void _notifyChanged() {
    widget.onPhotosChanged?.call(
      List.unmodifiable(_photos.map((photo) => photo.proof)),
    );
    widget.onChanged?.call(_photos.firstOrNull?.proof);
  }

  void _remove(int index) {
    setState(() {
      _photos.removeAt(index);
      _error = null;
    });
    _notifyChanged();
  }

  void _showError(String message, Color color) {
    if (!mounted) return;
    if (_usesGallery) {
      setState(() => _error = message);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _capture() async {
    if (!widget.enabled ||
        _isCapturing ||
        (_usesGallery &&
            _photos.length >= DeliveryProofService.maxProofPhotos)) {
      return;
    }
    setState(() {
      _isCapturing = true;
      _error = null;
    });
    widget.onCaptureStateChanged?.call(true);
    try {
      final capturePhoto = widget.capturePhoto;
      final photo = capturePhoto != null
          ? await capturePhoto()
          : await ImagePicker().pickImage(
              source: ImageSource.camera,
              imageQuality: 82,
              maxWidth: 1600,
              requestFullMetadata: false,
            );
      if (photo == null) return;

      final location = widget.locationProvider();
      if (location == null) {
        throw const _ProofLocationUnavailable();
      }
      final capturedAt = DateTime.now();
      final address = await _resolveAddress(location);
      final stampedPhoto =
          await (widget.watermarkPhoto ??
              const DeliveryProofWatermarkService().apply)(
            source: photo,
            capturedAt: capturedAt,
            location: location,
            address: address,
          );
      final bytes = await stampedPhoto.readAsBytes();
      if (!mounted) return;
      final proof = DeliveryProofCapture(
        image: stampedPhoto,
        capturedAt: capturedAt,
        location: location,
        address: address,
      );
      setState(() {
        if (!_usesGallery) _photos.clear();
        _photos.add((bytes: bytes, proof: proof));
      });
      _notifyChanged();
    } on _ProofLocationUnavailable {
      _showError(
        'Chưa xác định được GPS. Vui lòng bật vị trí rồi chụp lại.',
        DriverColors.warning,
      );
    } on DeliveryProofWatermarkException catch (error) {
      _showError(error.message, DriverColors.error);
    } catch (_) {
      _showError(
        'Không thể mở máy ảnh. Vui lòng kiểm tra quyền camera.',
        DriverColors.error,
      );
    } finally {
      if (mounted) {
        setState(() => _isCapturing = false);
        widget.onCaptureStateChanged?.call(false);
      }
    }
  }

  Future<String> _resolveAddress(DeliveryProofLocation location) async {
    try {
      final injectedResolver = widget.resolveAddress;
      if (injectedResolver != null) {
        final address = await injectedResolver(location);
        if (address?.trim().isNotEmpty == true) return address!.trim();
      } else {
        final service = ReverseGeocodingService();
        try {
          final result = await service.resolve(
            LatLng(location.latitude, location.longitude),
          );
          if (result.displayAddress.trim().isNotEmpty) {
            return result.displayAddress.trim();
          }
        } finally {
          service.dispose();
        }
      }
    } catch (_) {
      // GPS remains authoritative when the public geocoder is unavailable.
    }
    return 'Không xác định được địa chỉ';
  }

  @override
  Widget build(BuildContext context) {
    final galleryTitle = widget.galleryTitle;
    if (galleryTitle != null) {
      return DriverProofPhotoGallery(
        title: galleryTitle,
        guidance: widget.guidance,
        accent: widget.accent,
        photos: _photos.map((photo) => photo.bytes).toList(),
        isCapturing: _isCapturing,
        error: _error,
        onAdd: widget.enabled && !_isCapturing ? _capture : null,
        onRemove: widget.enabled && !_isCapturing ? _remove : null,
      );
    }
    final hasPhoto = _photos.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'ẢNH XÁC NHẬN BẮT BUỘC',
                style: AppTextStyles.labelSmall.copyWith(
                  color: DriverColors.textMuted,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            if (hasPhoto)
              const Icon(
                Icons.verified_rounded,
                size: 18,
                color: DriverColors.success,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Material(
          color: DriverColors.bgLight,
          borderRadius: DriverRadius.lg,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _capture,
            child: AnimatedContainer(
              duration: AppDuration.normal,
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 168),
              decoration: BoxDecoration(
                borderRadius: DriverRadius.lg,
                border: Border.all(
                  color: hasPhoto ? DriverColors.success : widget.accent,
                  width: hasPhoto ? 2 : 1.5,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (hasPhoto)
                    SizedBox(
                      width: double.infinity,
                      height: 168,
                      child: Image.memory(
                        _photos.first.bytes,
                        fit: BoxFit.cover,
                      ),
                    )
                  else
                    _EmptyPhotoState(
                      accent: widget.accent,
                      isCapturing: _isCapturing,
                      guidance: widget.guidance,
                    ),
                  if (hasPhoto)
                    Positioned(
                      right: AppSpacing.sm,
                      bottom: AppSpacing.sm,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: DriverColors.primary.withValues(alpha: 0.88),
                          borderRadius: DriverRadius.full,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.camera_alt_rounded,
                              color: DriverColors.textOnDark,
                              size: 17,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              'Chụp lại',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: DriverColors.textOnDark,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Thời gian, GPS và địa chỉ được đóng dấu trực tiếp trong ảnh.',
          style: AppTextStyles.bodySmall.copyWith(
            color: DriverColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _ProofLocationUnavailable implements Exception {
  const _ProofLocationUnavailable();
}

class _EmptyPhotoState extends StatelessWidget {
  const _EmptyPhotoState({
    required this.accent,
    required this.isCapturing,
    required this.guidance,
  });

  final Color accent;
  final bool isCapturing;
  final String guidance;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isCapturing
                    ? Icons.hourglass_top_rounded
                    : Icons.camera_alt_rounded,
                color: accent,
                size: 26,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              isCapturing ? 'Đang mở máy ảnh...' : 'Chạm để chụp ảnh',
              textAlign: TextAlign.center,
              style: AppTextStyles.labelMedium.copyWith(
                color: DriverColors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              guidance,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: DriverColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
