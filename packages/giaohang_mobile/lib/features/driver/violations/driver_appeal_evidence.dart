import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../order_help/controllers/support_chat_attachment_draft.dart';
import '../../order_help/widgets/support_chat/support_chat_attachment_preview.dart';
import '../screens/widgets/driver_ui_tokens.dart';
import 'driver_violation_repository.dart';

const driverAppealImageLimit = 5;
const driverAppealSavedImageLimit = 3;
const driverAppealEvidenceGuideLabel = 'Hướng dẫn minh chứng';

class DriverAppealEvidence extends StatelessWidget {
  const DriverAppealEvidence({
    super.key,
    required this.savedProofs,
    required this.selectedProofs,
    required this.images,
    required this.enabled,
    required this.picking,
    required this.onPick,
    required this.onRemove,
    required this.onToggleProof,
    required this.onPreviewProof,
  });

  final List<ViolationRow> savedProofs;
  final Set<String> selectedProofs;
  final List<SupportChatImageDraft> images;
  final bool enabled;
  final bool picking;
  final VoidCallback onPick;
  final ValueChanged<SupportChatImageDraft> onRemove;
  final ValueChanged<String> onToggleProof;
  final ValueChanged<ViolationRow> onPreviewProof;

  @override
  Widget build(BuildContext context) {
    final count = images.length + selectedProofs.length;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DriverColors.bgLight,
        borderRadius: DriverRadius.md,
        border: Border.all(color: DriverColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xs,
                    children: [
                      Text('Ảnh minh chứng', style: AppTextStyles.labelLarge),
                      Text(
                        '$count/$driverAppealImageLimit ảnh · Không bắt buộc',
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: driverAppealEvidenceGuideLabel,
                  onPressed: enabled ? () => _showGuide(context) : null,
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(48),
                    foregroundColor: DriverColors.accentInk,
                  ),
                  icon: const Icon(Icons.help_outline_rounded),
                ),
              ],
            ),
            if (images.isNotEmpty)
              SupportChatAttachmentPreview(
                images: images,
                enabled: enabled,
                onRemove: onRemove,
              ),
            OutlinedButton.icon(
              onPressed: enabled && count < driverAppealImageLimit
                  ? onPick
                  : null,
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: picking
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_photo_alternate_outlined),
              label: Text(picking ? 'Đang đọc ảnh…' : 'Thêm ảnh từ thư viện'),
            ),
            if (savedProofs.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                shape: const Border(),
                collapsedShape: const Border(),
                title: const Text('Chọn ảnh giao nhận đã lưu'),
                subtitle: const Text(
                  'Tối đa $driverAppealSavedImageLimit ảnh đã lưu',
                ),
                children: [
                  for (final proof in savedProofs)
                    if (proof['id'] case final String id)
                      Row(
                        children: [
                          Expanded(
                            child: CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(proofStageLabel(proof['stage'])),
                              controlAffinity: ListTileControlAffinity.leading,
                              value: selectedProofs.contains(id),
                              onChanged:
                                  enabled &&
                                      (selectedProofs.contains(id) ||
                                          (count < driverAppealImageLimit &&
                                              selectedProofs.length <
                                                  driverAppealSavedImageLimit))
                                  ? (_) => onToggleProof(id)
                                  : null,
                            ),
                          ),
                          IconButton(
                            tooltip:
                                'Xem ${proofStageLabel(proof['stage']).toLowerCase()}',
                            onPressed: enabled
                                ? () => onPreviewProof(proof)
                                : null,
                            icon: const Icon(Icons.visibility_outlined),
                          ),
                        ],
                      ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showGuide(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: const Text(driverAppealEvidenceGuideLabel),
    scrollable: true,
    content: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.md,
      children: [
        Text(
          'Chọn ảnh liên quan trực tiếp đến đơn và nội dung bạn muốn được xem lại.',
        ),
        Text(
          '• Giao đúng người hoặc địa chỉ. Gửi ảnh bàn giao, biên nhận hoặc tin nhắn xác nhận đã nhận hàng.',
        ),
        Text(
          '• Tình trạng kiện hàng. Gửi ảnh lúc lấy, lúc giao hoặc lúc trả hàng, thấy rõ kiện hàng và niêm phong.',
        ),
        Text(
          '• Đổi điểm giao hoặc có sự cố. Gửi trao đổi với khách hoặc CSKH, kèm mốc giờ và nội dung đã thống nhất.',
        ),
        Text(
          'Giữ rõ mã đơn, ngày giờ và phần cần đối chiếu. Che thông tin cá nhân không liên quan. Mỗi ảnh tối đa 5 MB.',
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        child: const Text('Đã hiểu'),
      ),
    ],
  ),
);
