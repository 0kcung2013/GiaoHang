import 'package:flutter/material.dart';
import '../screens/widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/services/delivery_proof_service.dart';
import 'driver_violation_repository.dart';

Future<bool?> showDriverAppeal(
  BuildContext context,
  ViolationRow item,
  DriverViolationRepository repository,
) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: DriverColors.bgCard,
  shape: const RoundedRectangleBorder(borderRadius: DriverRadius.xl2),
  builder: (_) => _DriverAppealSheet(item: item, repository: repository),
);

class _DriverAppealSheet extends StatefulWidget {
  const _DriverAppealSheet({required this.item, required this.repository});
  final ViolationRow item;
  final DriverViolationRepository repository;

  @override
  State<_DriverAppealSheet> createState() => _DriverAppealSheetState();
}

class _DriverAppealSheetState extends State<_DriverAppealSheet> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  final _proofs = <String>{};
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      if (widget.item['recovery'] == null) {
        await widget.repository.appeal(
          id: widget.item['review_id'] as String,
          reason: _reason.text.trim(),
          proofs: _proofs.toList(),
        );
      } else {
        await widget.repository.changeRecovery(
          widget.item,
          'appeal',
          reason: _reason.text.trim(),
          proofs: _proofs.toList(),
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
                  message.contains('RECOVERY_CHANGED')
              ? 'Hồ sơ vừa thay đổi. Hãy tải lại để xem trạng thái.'
              : 'Chưa gửi được kháng cáo. Vui lòng thử lại.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_sending,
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
              Text('Gửi kháng cáo', style: AppTextStyles.headingMedium),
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
              for (final proof in violationRows(widget.item['proofs']))
                Row(
                  children: [
                    Expanded(
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(proofStageLabel(proof['stage'])),
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _proofs.contains(proof['id']),
                        onChanged: _sending
                            ? null
                            : (selected) => setState(() {
                                if (selected == true) {
                                  _proofs.add(proof['id'] as String);
                                } else {
                                  _proofs.remove(proof['id']);
                                }
                              }),
                      ),
                    ),
                    IconButton(
                      tooltip:
                          'Xem ${proofStageLabel(proof['stage']).toLowerCase()}',
                      onPressed: _sending
                          ? null
                          : () => showDriverReviewProof(context, proof),
                      icon: const Icon(Icons.visibility_rounded),
                    ),
                  ],
                ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Bạn có thể gửi ảnh bổ sung cho CSKH trong chi tiết kháng cáo.',
                style: AppTextStyles.bodySmall,
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: DriverColors.error,
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: _sending ? null : _send,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 52),
                  backgroundColor: DriverColors.accent,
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
