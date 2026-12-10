import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_storage/giaohang_storage.dart';

import '../../../core/services/delivery_proof_service.dart';
import '../../order_help/controllers/support_chat_attachment_draft.dart';
import '../screens/widgets/driver_ui_tokens.dart';
import 'driver_appeal_evidence.dart';
import 'driver_violation_repository.dart';

Future<bool?> showDriverAppeal(
  BuildContext context,
  ViolationRow item,
  DriverViolationRepository repository, {
  SupportChatAttachmentDraft? attachments,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  enableDrag: false,
  useSafeArea: true,
  backgroundColor: DriverColors.bgCard,
  shape: const RoundedRectangleBorder(borderRadius: DriverRadius.xl2),
  builder: (_) => _DriverAppealSheet(
    item: item,
    repository: repository,
    attachments: attachments,
  ),
);

class _DriverAppealSheet extends StatefulWidget {
  const _DriverAppealSheet({
    required this.item,
    required this.repository,
    this.attachments,
  });
  final ViolationRow item;
  final DriverViolationRepository repository;
  final SupportChatAttachmentDraft? attachments;

  @override
  State<_DriverAppealSheet> createState() => _DriverAppealSheetState();
}

class _DriverAppealSheetState extends State<_DriverAppealSheet> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  final _proofs = <String>{};
  late final _attachments =
      widget.attachments ??
      SupportChatAttachmentDraft(
        contextId: widget.item['order_id'] as String? ?? '',
      );
  bool _picking = false;
  bool _sending = false;
  String? _error;

  bool get _busy => _picking || _sending;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      await _attachments.pick(
        maxImages: driverAppealImageLimit - _proofs.length,
      );
    } on R2MediaException catch (error) {
      _error = error.message;
    } catch (_) {
      _error = 'Không đọc được ảnh từ thư viện. Vui lòng thử lại.';
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _send() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final reason = _reason.text.trim();
      final proofs = _proofs.toList();
      if (_attachments.images.isNotEmpty) {
        final images = await _attachments.upload();
        await widget.repository.appealWithImages(
          widget.item,
          reason: reason,
          proofs: proofs,
          images: images,
        );
      } else if (widget.item['recovery'] == null) {
        await widget.repository.appeal(
          id: widget.item['review_id'] as String,
          reason: reason,
          proofs: proofs,
        );
      } else {
        await widget.repository.changeRecovery(
          widget.item,
          'appeal',
          reason: reason,
          proofs: proofs,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _sending = false;
          final message = error.toString();
          _error =
              message.contains('REVIEW_APPEAL_NOT_ALLOWED') ||
                  message.contains('RECOVERY_NOT_ALLOWED') ||
                  message.contains('RECOVERY_CHANGED') ||
                  message.contains('DRIVER_APPEAL_ALREADY_SENT') ||
                  message.contains('DRIVER_APPEAL_NOT_ALLOWED')
              ? 'Hồ sơ vừa thay đổi. Hãy tải lại để xem trạng thái.'
              : error is R2MediaException
              ? 'Chưa tải được ảnh. Ảnh đã chọn vẫn được giữ để gửi lại.'
              : 'Chưa gửi được kháng cáo. Vui lòng thử lại.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xl,
        ),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Gửi kháng cáo',
                      style: AppTextStyles.headingMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng biểu mẫu kháng cáo',
                    onPressed: _busy ? null : () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(48),
                    ),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _reason,
                minLines: 3,
                maxLines: 6,
                maxLength: 2000,
                enabled: !_sending,
                decoration: const InputDecoration(
                  labelText: 'Lý do cần xem lại',
                  alignLabelWithHint: true,
                ),
                validator: (value) =>
                    value!.trim().isEmpty ? 'Nhập lý do cần xem lại.' : null,
              ),
              DriverAppealEvidence(
                savedProofs: violationRows(widget.item['proofs']),
                selectedProofs: _proofs,
                images: _attachments.images,
                enabled: !_busy,
                picking: _picking,
                onPick: _pickImages,
                onRemove: (image) => setState(() {
                  _attachments.remove(image);
                  _error = null;
                }),
                onToggleProof: (id) => setState(() {
                  if (!_proofs.remove(id)) _proofs.add(id);
                  _error = null;
                }),
                onPreviewProof: (proof) =>
                    showDriverReviewProof(context, proof),
              ),
              if (_error case final String error) ...[
                const SizedBox(height: AppSpacing.sm),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: DriverColors.error,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: _busy ? null : _send,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 52),
                  backgroundColor: DriverColors.accent,
                  foregroundColor: DriverColors.textOnAccent,
                ),
                child: Text(_sending ? 'Đang gửi…' : 'Gửi kháng cáo'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showDriverReviewProof(BuildContext context, ViolationRow proof) {
  final url = DeliveryProofService().createSignedUrl(
    storagePath: proof['storage_path'] as String,
  );
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(proofStageLabel(proof['stage'])),
      content: SizedBox(
        width: 320,
        child: FutureBuilder<String>(
          future: url,
          builder: (_, snapshot) {
            const unavailable = Text('Không mở được ảnh.');
            if (snapshot.hasError) return unavailable;
            final image = snapshot.data;
            if (image == null) return const LinearProgressIndicator();
            return InteractiveViewer(
              child: Image.network(
                image,
                fit: BoxFit.contain,
                semanticLabel: proofStageLabel(proof['stage']),
                errorBuilder: (_, _, _) => unavailable,
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Đóng'),
        ),
      ],
    ),
  );
}
