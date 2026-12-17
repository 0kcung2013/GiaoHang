import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../support_review_labels.dart';
import '../support_review_repository.dart';
import 'review_ops_style.dart';

/// Card 1: Clean single-row floating header card with tracking code, status,
/// labeled demo call actions, Xem đơn, and primary CTA.
class ReviewCaseHeaderCard extends StatelessWidget {
  const ReviewCaseHeaderCard({
    required this.row,
    required this.busy,
    required this.onCallCustomer,
    required this.onCallDriver,
    required this.onPrimaryAction,
    required this.onOpenOrder,
    required this.onRefresh,
    required this.onClose,
    super.key,
  });

  final ReviewRow? row;
  final bool busy;
  final VoidCallback? onCallCustomer;
  final VoidCallback? onCallDriver;
  final VoidCallback? onPrimaryAction;
  final VoidCallback? onOpenOrder;
  final VoidCallback? onRefresh;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = ReviewOpsPalette.of(context);
    final data = row;
    final state = data?['state'] as String?;
    final appeal = data?['appeal_state'] == 'pending';
    final canConclude = data?['mine'] == true && state == 'investigating';
    final rating = (data?['rating'] as num?)?.toInt();
    final trackingCode = (data?['tracking_code'] as String?)?.trim();
    final isCustomerToDriver = data?['direction'] != 'driver_to_customer';
    final customerName = data == null
        ? null
        : (isCustomerToDriver ? data['sender_name'] : data['recipient_name'])
              as String?;
    final customerPhone = data == null
        ? null
        : (isCustomerToDriver ? data['sender_phone'] : data['recipient_phone'])
              as String?;
    final driverName = data == null
        ? null
        : (isCustomerToDriver ? data['recipient_name'] : data['sender_name'])
              as String?;
    final driverPhone = data == null
        ? null
        : (isCustomerToDriver ? data['recipient_phone'] : data['sender_phone'])
              as String?;
    final statusStyle = p.stateStyle(state, data?['appeal_state'] as String?);
    final statusLabel =
        reviewAppeals[data?['appeal_state']] ?? reviewStates[state] ?? '—';

    final primaryLabel = appeal
        ? 'Giải quyết'
        : state == 'new'
        ? 'Nhận xử lý'
        : canConclude
        ? 'Kết luận'
        : null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: AppRadius.md,
        border: Border.all(color: p.cardBorder),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (rating != null) _StarPill(rating: rating),
              if (trackingCode != null && trackingCode.isNotEmpty)
                InkWell(
                  borderRadius: AppRadius.xs,
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: trackingCode));
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text('Đã sao chép $trackingCode'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        trackingCode,
                        style: reviewMonoStyle(fontSize: 13.5, color: p.ink),
                      ),
                      const SizedBox(width: 5),
                      Icon(Icons.copy_rounded, size: 14, color: p.inkMuted),
                    ],
                  ),
                )
              else
                Text(
                  reviewTitle,
                  style: AppTextStyles.headingSmall.copyWith(color: p.ink),
                ),
              if (data != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusStyle.bg,
                    borderRadius: AppRadius.xs,
                    border: p.isDarkHud
                        ? Border.all(color: statusStyle.border)
                        : null,
                  ),
                  child: Text(
                    statusLabel,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: statusStyle.fg,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                    ),
                  ),
                ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (data != null) ...[
                _HeaderCallButton(
                  key: const Key('review-call-customer-button'),
                  label: 'Gọi khách',
                  tooltip: _callTooltip(
                    'khách hàng',
                    customerName,
                    customerPhone,
                  ),
                  onPressed: busy ? null : onCallCustomer,
                ),
                _HeaderCallButton(
                  key: const Key('review-call-driver-button'),
                  label: 'Gọi tài xế',
                  tooltip: _callTooltip('tài xế', driverName, driverPhone),
                  onPressed: busy ? null : onCallDriver,
                ),
                OutlinedButton(
                  onPressed: busy ? null : onOpenOrder,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.ink,
                    side: BorderSide(color: p.cardBorder),
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.sm,
                    ),
                    textStyle: AppTextStyles.labelSmall.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0,
                    ),
                  ),
                  child: const Text('Xem đơn'),
                ),
                if (primaryLabel != null)
                  FilledButton(
                    onPressed: busy ? null : onPrimaryAction,
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: p.onAccent,
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.sm,
                      ),
                      textStyle: AppTextStyles.labelSmall.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                    child: Text(primaryLabel),
                  ),
              ],
              IconButton(
                tooltip: 'Làm mới',
                onPressed: busy ? null : onRefresh,
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.refresh_rounded, size: 18, color: p.inkMuted),
              ),
              IconButton(
                tooltip: 'Đóng',
                onPressed: onClose,
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.close_rounded, size: 18, color: p.inkMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Card 2: Compact horizontal 4-item info strip + single-line route bar.
class ReviewTripSummaryCard extends StatelessWidget {
  const ReviewTripSummaryCard({
    required this.row,
    required this.busy,
    required this.onOpenJourney,
    this.onCallDriver,
    this.onCallCustomer,
    this.extraLinks = const [],
    super.key,
  });

  final ReviewRow row;
  final bool busy;
  final VoidCallback onOpenJourney;
  final VoidCallback? onCallDriver;
  final VoidCallback? onCallCustomer;
  final List<Widget> extraLinks;

  @override
  Widget build(BuildContext context) {
    final isCustomerToDriver = row['direction'] != 'driver_to_customer';
    final customerName =
        (isCustomerToDriver ? row['sender_name'] : row['recipient_name'])
            as String?;
    final customerPhone =
        ((isCustomerToDriver ? row['sender_phone'] : row['recipient_phone'])
                as String?)
            ?.trim();
    final driverName =
        (isCustomerToDriver ? row['recipient_name'] : row['sender_name'])
            as String?;
    final driverPhone =
        ((isCustomerToDriver ? row['recipient_phone'] : row['sender_phone'])
                as String?)
            ?.trim();
    final pickupAddress = (row['pickup_address'] as String?)?.trim();
    final deliveryAddress = (row['delivery_address'] as String?)?.trim();
    final goodsValue = (row['goods_value'] as num?)?.toInt() ?? 0;

    final expectedAt = DateTime.tryParse(
      (row['expected_delivery_at'] ?? row['estimated_delivery_at'])
              ?.toString() ??
          '',
    );
    final deliveredAt = DateTime.tryParse('${row['delivered_at'] ?? ''}');
    int? delayMinutes;
    if (expectedAt != null && deliveredAt != null) {
      delayMinutes = deliveredAt.difference(expectedAt).inMinutes;
    }

    final p = ReviewOpsPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: AppRadius.md,
        border: Border.all(color: p.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final items = [
                _InfoColumn(
                  label: 'Tài xế',
                  value: driverName ?? '—',
                  phone: driverPhone,
                  onCall: busy ? null : onCallDriver,
                ),
                _InfoColumn(
                  label: 'Khách',
                  value: customerName ?? '—',
                  phone: customerPhone,
                  onCall: busy ? null : onCallCustomer,
                ),
                _InfoColumn(
                  label: 'Giao hàng',
                  value: reviewDate(row['delivered_at']),
                  pill: delayMinutes == null
                      ? null
                      : delayMinutes > 0
                      ? _SoftPill(
                          label: 'Trễ ${delayMinutes}p',
                          bg: p.criticalBg,
                          fg: p.criticalText,
                        )
                      : _SoftPill(
                          label: 'Đúng giờ',
                          bg: p.successBg,
                          fg: p.successText,
                        ),
                ),
                _InfoColumn(
                  label: 'Giá trị',
                  value: reviewMoney(goodsValue),
                  mono: true,
                ),
              ];
              if (constraints.maxWidth >= 520) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [for (final item in items) Expanded(child: item)],
                );
              }
              return Wrap(spacing: 20, runSpacing: 12, children: items);
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(
              height: 1,
              color: p.isDarkHud ? p.cardBorder : p.subtleBg,
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _RouteDot(color: AppColors.markerPickup),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      pickupAddress?.isNotEmpty == true
                          ? pickupAddress!
                          : 'Lấy ${reviewDate(row['pickup_at'])}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: p.ink,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 13,
                      color: p.inkMuted,
                    ),
                  ),
                  const _RouteDot(color: AppColors.markerDrop),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      deliveryAddress?.isNotEmpty == true
                          ? deliveryAddress!
                          : 'Giao ${reviewDate(row['delivered_at'])}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: p.ink,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 4,
                children: [
                  InkWell(
                    borderRadius: AppRadius.xs,
                    onTap: busy ? null : onOpenJourney,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Text(
                        'Hành trình',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: p.accentDark,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                  ),
                  ...extraLinks,
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Card 3: Minimal review card — 5 stars + reason pill + timestamp + italic comment + proofs.
class ReviewFeedbackCard extends StatelessWidget {
  const ReviewFeedbackCard({
    required this.row,
    required this.proofsWidget,
    super.key,
  });

  final ReviewRow row;
  final Widget proofsWidget;

  @override
  Widget build(BuildContext context) {
    final p = ReviewOpsPalette.of(context);
    final rating = (row['rating'] as num?)?.toInt() ?? 1;
    final comment = (row['comment'] as String?)?.trim();
    final categoryLabel = reviewCategories[row['category']];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: AppRadius.md,
        border: Border.all(color: p.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                Icon(
                  i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: 16,
                  color: i <= rating
                      ? (rating <= 1 ? p.criticalText : p.warningText)
                      : p.cardBorder,
                ),
              if (categoryLabel != null) ...[
                const SizedBox(width: 10),
                _SoftPill(
                  label: categoryLabel,
                  bg: p.criticalBg,
                  fg: p.criticalText,
                ),
              ],
              const Spacer(),
              Text(
                reviewDate(row['created_at']),
                style: reviewMonoStyle(fontSize: 11, color: p.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SelectableText(
            comment?.isNotEmpty == true ? '“$comment”' : 'Không có nhận xét',
            style: AppTextStyles.bodyMedium.copyWith(
              color: p.ink,
              fontStyle: comment?.isNotEmpty == true
                  ? FontStyle.italic
                  : FontStyle.normal,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          proofsWidget,
        ],
      ),
    );
  }
}

/// Card 4: Tabbed bottom card ("Ghi chú & Lịch sử" | "Thao tác").
class ReviewActivityTabsCard extends StatefulWidget {
  const ReviewActivityTabsCard({
    required this.events,
    required this.busy,
    required this.onSubmitNote,
    required this.onCustomerChat,
    required this.onDriverChat,
    required this.actionsChild,
    super.key,
  });

  final List<ReviewRow> events;
  final bool busy;
  final ValueChanged<String> onSubmitNote;
  final VoidCallback onCustomerChat;
  final VoidCallback onDriverChat;
  final Widget actionsChild;

  @override
  State<ReviewActivityTabsCard> createState() => _ReviewActivityTabsCardState();
}

class _ReviewActivityTabsCardState extends State<ReviewActivityTabsCard> {
  final _noteController = TextEditingController();
  int _tab = 0;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _send() {
    final text = _noteController.text.trim();
    if (text.isEmpty) return;
    widget.onSubmitNote(text);
    _noteController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final p = ReviewOpsPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: AppRadius.md,
        border: Border.all(color: p.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: p.cardBorder)),
            ),
            child: Row(
              children: [
                _CardTab(
                  label: 'Ghi chú & Lịch sử',
                  selected: _tab == 0,
                  onTap: () => setState(() => _tab = 0),
                ),
                const SizedBox(width: 18),
                _CardTab(
                  label: 'Thao tác',
                  selected: _tab == 1,
                  onTap: () => setState(() => _tab = 1),
                ),
                const Spacer(),
                TextButton(
                  onPressed: widget.busy ? null : widget.onCustomerChat,
                  style: TextButton.styleFrom(
                    foregroundColor: p.inkMuted,
                    minimumSize: const Size(0, 30),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: AppTextStyles.labelSmall.copyWith(
                      letterSpacing: 0,
                    ),
                  ),
                  child: const Text('Chat khách'),
                ),
                TextButton(
                  onPressed: widget.busy ? null : widget.onDriverChat,
                  style: TextButton.styleFrom(
                    foregroundColor: p.inkMuted,
                    minimumSize: const Size(0, 30),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: AppTextStyles.labelSmall.copyWith(
                      letterSpacing: 0,
                    ),
                  ),
                  child: const Text('Chat tài xế'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_tab == 0) ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _noteController,
                    onSubmitted: (_) => _send(),
                    style: AppTextStyles.bodySmall.copyWith(color: p.ink),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'Nhập ghi chú xử lý khiếu nại...',
                      hintStyle: AppTextStyles.bodySmall.copyWith(
                        color: p.inkMuted,
                      ),
                      filled: true,
                      fillColor: p.subtleBg,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: AppRadius.sm,
                        borderSide: BorderSide(color: p.cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: AppRadius.sm,
                        borderSide: BorderSide(color: p.cardBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: AppRadius.sm,
                        borderSide: BorderSide(color: p.accent, width: 1.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: widget.busy ? null : _send,
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.sm,
                    ),
                  ),
                  child: const Text('Lưu'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (widget.events.isEmpty)
              Text(
                'Chưa có thao tác xử lý.',
                style: AppTextStyles.bodySmall.copyWith(color: p.inkMuted),
              )
            else
              for (final (index, event) in widget.events.indexed)
                _CompactTimelineRow(event: event, highlight: index == 0),
          ] else
            widget.actionsChild,
        ],
      ),
    );
  }
}

class _CompactTimelineRow extends StatelessWidget {
  const _CompactTimelineRow({required this.event, required this.highlight});

  final ReviewRow event;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final p = ReviewOpsPalette.of(context);
    final detail = event['detail'] as Map? ?? const {};
    final actionText =
        '${reviewEvents[event['action']] ?? 'Cập nhật'} · ${event['actor_name'] ?? '—'}';
    final reason = detail['reason']?.toString();
    final hasPoints = detail['from_points'] != detail['to_points'];
    final hasState = detail['from_state'] != detail['to_state'];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.isDarkHud ? p.subtleBg : p.workspaceBg,
        borderRadius: AppRadius.sm,
        border: p.isDarkHud ? Border.all(color: p.cardBorder) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: highlight ? p.accent : p.inkMuted,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  actionText,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 12.5,
                    color: p.ink,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0,
                  ),
                ),
                if (reason != null && reason.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: SelectableText(
                      reason,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: p.inkSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                if (hasPoints || hasState)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Wrap(
                      spacing: 10,
                      children: [
                        if (hasPoints)
                          Text(
                            'Điểm: ${detail['from_points'] ?? '—'} → ${detail['to_points'] ?? '—'}',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: p.inkMuted,
                              letterSpacing: 0,
                            ),
                          ),
                        if (hasState)
                          Text(
                            '${reviewStates[detail['from_state']]} → ${reviewStates[detail['to_state']]}',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: p.inkMuted,
                              letterSpacing: 0,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            reviewDate(event['created_at']),
            style: reviewMonoStyle(fontSize: 11, color: p.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _CardTab extends StatelessWidget {
  const _CardTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = ReviewOpsPalette.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? p.accent : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            fontSize: 12.5,
            letterSpacing: 0,
            color: selected ? (p.isDarkHud ? p.accent : p.ink) : p.inkMuted,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _InfoColumn extends StatelessWidget {
  const _InfoColumn({
    required this.label,
    required this.value,
    this.phone,
    this.onCall,
    this.pill,
    this.mono = false,
  });

  final String label;
  final String value;
  final String? phone;
  final VoidCallback? onCall;
  final Widget? pill;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final p = ReviewOpsPalette.of(context);
    final hasPhone = phone != null && phone!.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            fontSize: 11,
            color: p.inkMuted,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 4),
        if (pill != null)
          pill!
        else
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: mono
                ? reviewMonoStyle(fontSize: 13, color: p.ink)
                : AppTextStyles.labelMedium.copyWith(
                    color: p.ink,
                    fontSize: 13,
                  ),
          ),
        if (hasPhone) ...[
          const SizedBox(height: 3),
          InkWell(
            onTap: onCall,
            borderRadius: AppRadius.xs,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 1),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    CupertinoIcons.phone_fill,
                    size: 11,
                    color: p.successText,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      phone!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: reviewMonoStyle(
                        fontSize: 11.5,
                        color: p.successText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

String _callTooltip(String role, String? name, String? phone) {
  final cleanName = name?.trim();
  final cleanPhone = phone?.trim();
  final parts = <String>[
    'Gọi demo $role',
    if (cleanName != null && cleanName.isNotEmpty) cleanName,
    if (cleanPhone != null && cleanPhone.isNotEmpty) cleanPhone,
  ];
  return parts.join(' · ');
}

class _HeaderCallButton extends StatelessWidget {
  const _HeaderCallButton({
    required this.label,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final String label;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final p = ReviewOpsPalette.of(context);
    return Tooltip(
      message: tooltip,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: p.successText,
          backgroundColor: p.successBg.withValues(alpha: 0.7),
          side: BorderSide(color: p.successBorder),
          minimumSize: const Size(0, 34),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.sm),
          textStyle: AppTextStyles.labelSmall.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
        ),
        icon: Icon(CupertinoIcons.phone_fill, size: 13, color: p.successText),
        label: Text(label),
      ),
    );
  }
}

class _RouteDot extends StatelessWidget {
  const _RouteDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _StarPill extends StatelessWidget {
  const _StarPill({required this.rating});

  final int rating;

  @override
  Widget build(BuildContext context) {
    final p = ReviewOpsPalette.of(context);
    final style = p.starStyle(rating);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: AppRadius.xs,
        border: p.isDarkHud ? Border.all(color: style.border) : null,
      ),
      child: Text(
        '$rating★',
        style: AppTextStyles.labelSmall.copyWith(
          color: style.fg,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class _SoftPill extends StatelessWidget {
  const _SoftPill({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: bg, borderRadius: AppRadius.xs),
    child: Text(
      label,
      style: AppTextStyles.labelSmall.copyWith(
        color: fg,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
    ),
  );
}
