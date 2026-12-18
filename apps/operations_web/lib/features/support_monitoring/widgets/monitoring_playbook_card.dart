import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../support/models/support_ticket.dart';
import '../../support/widgets/support_work_theme.dart';

/// Quy trình xử lý sự cố giám sát theo từng bước cụ thể để CSKH biết ngay việc cần làm.
class MonitoringPlaybookCard extends StatelessWidget {
  const MonitoringPlaybookCard({
    required this.ticket,
    this.onOpenJourneyReplay,
    this.canConvertToRisk = false,
    this.onConvertToRisk,
    super.key,
  });

  final SupportTicket ticket;
  final ValueChanged<String>? onOpenJourneyReplay;
  final bool canConvertToRisk;
  final VoidCallback? onConvertToRisk;

  @override
  Widget build(BuildContext context) {
    final accepted = ticket.assignedTo != null;
    final contacted = ticket.firstResponseAt != null;
    final closed = ticket.status.isClosed;
    final orderId = ticket.orderId;

    return Container(
      key: const Key('monitoring-playbook-card'),
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(color: SupportWorkColors.border),
        boxShadow: SupportWorkColors.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: const BoxDecoration(
              color: SupportWorkColors.bgPage,
              border: Border(
                bottom: BorderSide(color: SupportWorkColors.border),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.list_bullet_indent,
                  size: 14,
                  color: SupportWorkColors.cyan,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Quy trình xử lý giám sát',
                    style: SupportWorkText.sans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: SupportWorkColors.text,
                    ),
                  ),
                ),
                SupportWorkTag(
                  label: closed ? 'Đã hoàn tất' : '4 bước',
                  foreground: closed
                      ? SupportWorkColors.success
                      : SupportWorkColors.cyan,
                  background: closed
                      ? SupportWorkColors.successSoft
                      : SupportWorkColors.cyanSoft,
                  border: closed
                      ? SupportWorkColors.successBorder
                      : SupportWorkColors.cyanBorder,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PlaybookStepRow(
                  step: '1',
                  done: accepted || closed,
                  title: 'Tiếp nhận hồ sơ giám sát',
                  detail: accepted
                      ? 'Đã có người phụ trách theo dõi.'
                      : 'Nhấn "Nhận xử lý" hoặc gửi tin nhắn đầu tiên.',
                ),
                const SizedBox(height: 8),
                _PlaybookStepRow(
                  step: '2',
                  done: contacted || closed,
                  title: 'Liên hệ tài xế & khách hàng',
                  detail:
                      'Gọi trực tiếp hoặc nhắn CSKH ở khung Liên hệ nhanh để xác minh tình trạng GPS và hàng hóa.',
                ),
                const SizedBox(height: 8),
                _PlaybookStepRow(
                  step: '3',
                  done: closed,
                  title: 'Đối chiếu vị trí & hành trình GPS',
                  detail:
                      'Kiểm tra điểm GPS cuối trên bản đồ và phát lại hành trình 14 ngày nếu có sai lệch tuyến.',
                  action: orderId != null && onOpenJourneyReplay != null
                      ? _PlaybookInlineAction(
                          key: const Key('monitoring-playbook-replay'),
                          icon: CupertinoIcons.location_north_fill,
                          label: 'Phát lại hành trình GPS',
                          tone: SupportWorkColors.cyan,
                          onTap: () => onOpenJourneyReplay!(orderId),
                        )
                      : null,
                ),
                const SizedBox(height: 8),
                _PlaybookStepRow(
                  step: '4',
                  done: closed,
                  title: 'Quyết định xử lý & kết thúc',
                  detail: ticket.riskReportId != null
                      ? 'Đã liên kết hồ sơ sự cố — theo dõi và hoàn tất khi đơn giao/hoàn xong.'
                      : 'Nếu tài xế mất liên lạc hoặc cần hoàn hàng/bàn giao, chuyển sang Báo cáo sự cố; nếu ổn định, nhấn Kết thúc.',
                  action: ticket.riskReportId != null
                      ? _PlaybookInlineAction(
                          key: const Key('monitoring-playbook-open-risk'),
                          icon: CupertinoIcons.shield_fill,
                          label: 'Mở hồ sơ sự cố liên quan',
                          tone: SupportWorkColors.warning,
                          onTap: () => context.push(
                            '/support-case/${ticket.riskReportId}',
                          ),
                        )
                      : canConvertToRisk && onConvertToRisk != null
                      ? _PlaybookInlineAction(
                          key: const Key('monitoring-playbook-convert-risk'),
                          icon: CupertinoIcons.exclamationmark_shield_fill,
                          label: 'Chuyển báo cáo sự cố / hoàn hàng',
                          tone: SupportWorkColors.error,
                          onTap: onConvertToRisk!,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaybookStepRow extends StatelessWidget {
  const _PlaybookStepRow({
    required this.step,
    required this.done,
    required this.title,
    required this.detail,
    this.action,
  });

  final String step;
  final bool done;
  final String title;
  final String detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 20,
        height: 20,
        margin: const EdgeInsets.only(top: 1),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: done
              ? SupportWorkColors.successSoft
              : SupportWorkColors.cyanSoft,
          shape: BoxShape.circle,
          border: Border.all(
            color: done
                ? SupportWorkColors.successBorder
                : SupportWorkColors.cyanBorder,
          ),
        ),
        child: done
            ? const Icon(
                CupertinoIcons.checkmark,
                size: 11,
                color: SupportWorkColors.success,
              )
            : Text(
                step,
                style: SupportWorkText.mono(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: SupportWorkColors.cyan,
                ),
              ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: SupportWorkText.sans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: done
                    ? SupportWorkColors.success
                    : SupportWorkColors.text,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              detail,
              style: SupportWorkText.sans(
                fontSize: 11.5,
                color: SupportWorkColors.textSecondary,
                height: 1.38,
              ),
            ),
            if (action != null) ...[const SizedBox(height: 6), action!],
          ],
        ),
      ),
    ],
  );
}

class _PlaybookInlineAction extends StatelessWidget {
  const _PlaybookInlineAction({
    required this.icon,
    required this.label,
    required this.tone,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final Color tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: tone.withValues(alpha: 0.12),
    borderRadius: SupportWorkRadius.controlBorder,
    child: InkWell(
      onTap: onTap,
      borderRadius: SupportWorkRadius.controlBorder,
      hoverColor: tone.withValues(alpha: 0.22),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: SupportWorkRadius.controlBorder,
          border: Border.all(color: tone.withValues(alpha: 0.42)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: tone),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SupportWorkText.sans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: tone,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
