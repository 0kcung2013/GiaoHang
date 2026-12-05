import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';

import '../../../support_reviews/twin/review_hud_theme.dart';
import '../../constants/account_strings.dart';
import '../../data/account_control_repository.dart';
import '../../dialogs/account_decision_dialog.dart';
import '../../models/staff_account.dart';
import '../account_hud.dart';

/// Ngăn hồ sơ & quyết định quản trị cố định bên phải (tối giản, ít chữ theo Stitch v2).
class AdminUserInspector extends StatefulWidget {
  const AdminUserInspector({
    required this.account,
    required this.repository,
    required this.onChanged,
    required this.onOpenFullDossier,
    this.riskReportId,
    this.ticketId,
    this.onClose,
    super.key,
  });

  final StaffAccount account;
  final AccountControlRepository repository;
  final VoidCallback onChanged;
  final VoidCallback onOpenFullDossier;
  final String? riskReportId, ticketId;
  final VoidCallback? onClose;

  @override
  State<AdminUserInspector> createState() => _AdminUserInspectorState();
}

class _AdminUserInspectorState extends State<AdminUserInspector> {
  final List<AccountEvent> _events = [];
  bool _loadingHistory = true;
  bool _historyFailed = false;
  int _tab = 0; // 0 = Hồ sơ, 1 = Lịch sử

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void didUpdateWidget(covariant AdminUserInspector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.account.id != widget.account.id ||
        oldWidget.account.eventId != widget.account.eventId ||
        oldWidget.account.disabled != widget.account.disabled) {
      _loadHistory();
    }
  }

  Future<void> _loadHistory() async {
    final targetId = widget.account.id;
    setState(() {
      _loadingHistory = true;
      _historyFailed = false;
      _events.clear();
    });
    try {
      final page = await widget.repository.history(targetId);
      if (!mounted || widget.account.id != targetId) return;
      setState(() {
        _events.addAll(page.rows);
        _loadingHistory = false;
      });
    } catch (_) {
      if (!mounted || widget.account.id != targetId) return;
      setState(() {
        _historyFailed = true;
        _loadingHistory = false;
      });
    }
  }

  Future<void> _decide(String action) async {
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Theme(
        data: reviewHudThemeData(Theme.of(dialogContext)),
        child: AccountDecisionDialog(
          account: widget.account,
          action: action,
          repository: widget.repository,
          riskReportId: widget.riskReportId,
          ticketId: widget.ticketId,
        ),
      ),
    );
    if (!mounted) return;
    widget.onChanged();
    await _loadHistory();
  }

  void _openCase(AccountEvent event, bool isRisk) {
    final id = isRisk ? event.riskReportId : event.ticketId;
    if (id == null) return;
    GoRouter.of(context).push('/admin-${isRisk ? 'case' : 'ticket'}/$id');
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.account;
    final roleColor = accountRoleHudColor(a.role);
    final shortId = a.id.length > 10 ? a.id.substring(0, 10).toUpperCase() : a.id;

    return RepaintBoundary(
      child: Container(
        key: const ValueKey('admin-user-inspector'),
        decoration: BoxDecoration(
          color: const Color(0xEB071428),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: ReviewHudColors.border),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header gọn: Avatar + Tên + ID copy + Trạng thái
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: (a.disabled ? ReviewHudColors.red : roleColor)
                        .withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: (a.disabled ? ReviewHudColors.red : roleColor)
                          .withValues(alpha: 0.55),
                    ),
                  ),
                  child: Icon(
                    accountRoleIcon(a),
                    size: 20,
                    color: a.disabled ? ReviewHudColors.red : roleColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            a.name.isEmpty ? AccountStrings.missing : a.name,
                            style: AppTextStyles.labelLarge.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: a.id));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Đã sao chép ID'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0B1F3B),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: ReviewHudColors.borderSubtle,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    shortId,
                                    style: AppTextStyles.mono.copyWith(
                                      fontSize: 9.5,
                                      color: ReviewHudColors.cyan,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  const Icon(
                                    Icons.copy_rounded,
                                    size: 10,
                                    color: ReviewHudColors.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _StatusBadge(account: a),
                          Text(
                            a.role == 'customer'
                                ? AccountStrings.customerKindLabel(
                                    a.customerType,
                                  )
                                : AccountStrings.role(a.role),
                            style: AppTextStyles.bodySmall.copyWith(
                              fontSize: 11,
                              color: ReviewHudColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (widget.onClose != null)
                  IconButton(
                    tooltip: AccountStrings.close,
                    onPressed: widget.onClose,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: ReviewHudColors.textMuted,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 26,
                      minHeight: 26,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // 3 tab ngắn: Hồ sơ | Đơn & GD (mở hồ sơ khách) | Lịch sử
            Container(
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                color: const Color(0xFF040D1E),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: ReviewHudColors.borderSubtle),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TabPill(
                      label: 'Hồ sơ',
                      selected: _tab == 0,
                      onTap: () => setState(() => _tab = 0),
                    ),
                  ),
                  if (a.role == 'customer')
                    Expanded(
                      child: _TabPill(
                        label: a.activeOrders > 0
                            ? 'Đơn (${a.activeOrders})'
                            : 'Đơn & GD',
                        selected: false,
                        onTap: widget.onOpenFullDossier,
                      ),
                    ),
                  Expanded(
                    child: _TabPill(
                      label: _events.isNotEmpty
                          ? 'Lịch sử (${_events.length})'
                          : 'Lịch sử',
                      selected: _tab == 1,
                      onTap: () => setState(() => _tab = 1),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            if (_tab == 0) ...[
              // Thông tin liên hệ & doanh nghiệp dạng icon + 1 dòng (ít chữ)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0x99040D1E),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: ReviewHudColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _InfoLine(
                      icon: Icons.phone_outlined,
                      text: a.phone?.isNotEmpty == true
                          ? a.phone!
                          : AccountStrings.missing,
                      mono: true,
                    ),
                    const SizedBox(height: 6),
                    _InfoLine(
                      icon: Icons.mail_outline_rounded,
                      text: a.email?.isNotEmpty == true
                          ? a.email!
                          : AccountStrings.missing,
                    ),
                    if (a.role == 'customer' && a.customerType == 'business') ...[
                      const SizedBox(height: 6),
                      _InfoLine(
                        icon: Icons.storefront_outlined,
                        text: a.businessName?.isNotEmpty == true
                            ? a.businessName!
                            : AccountStrings.missing,
                        trailingTag: a.businessTaxCode?.isNotEmpty == true
                            ? a.businessTaxCode!
                            : 'Tự khai',
                      ),
                      if (a.businessAddress?.isNotEmpty == true) ...[
                        const SizedBox(height: 6),
                        _InfoLine(
                          icon: Icons.location_on_outlined,
                          text: a.businessAddress!,
                        ),
                      ],
                    ],
                  ],
                ),
              ),

              // Thanh đơn đang xử lý 1 dòng gọn (bấm mở hồ sơ)
              if (a.activeOrders > 0) ...[
                const SizedBox(height: 10),
                InkWell(
                  onTap: a.role == 'customer' ? widget.onOpenFullDossier : null,
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: ReviewHudColors.blue.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: ReviewHudColors.blue.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 15,
                          color: ReviewHudColors.amber,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            AccountStrings.activeOrders(a.activeOrders),
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 11.5,
                              letterSpacing: 0,
                              color: ReviewHudColors.text,
                            ),
                          ),
                        ),
                        if (a.role == 'customer')
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 15,
                            color: ReviewHudColors.cyan,
                          ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 12),

              // Nút hành động quản trị rõ ràng
              if (a.controllable)
                if (a.disabled)
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          key: const ValueKey('admin-user-release'),
                          onPressed: () => _decide('release'),
                          style: FilledButton.styleFrom(
                            backgroundColor: ReviewHudColors.emerald,
                            foregroundColor: const Color(0xFF031410),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                          icon: const Icon(Icons.lock_open_rounded, size: 16),
                          label: const Text('Gỡ khóa'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const ValueKey('admin-user-adjust'),
                          onPressed: () => _decide('adjust'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: ReviewHudColors.amber,
                            side: BorderSide(
                              color: ReviewHudColors.amber.withValues(
                                alpha: 0.65,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                          icon: const Icon(Icons.schedule_rounded, size: 16),
                          label: const Text('Đổi thời hạn'),
                        ),
                      ),
                    ],
                  )
                else
                  OutlinedButton.icon(
                    key: const ValueKey('admin-user-disable'),
                    onPressed: () => _decide('disable'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: ReviewHudColors.red,
                      side: BorderSide(
                        color: ReviewHudColors.red.withValues(alpha: 0.7),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    icon: const Icon(Icons.lock_outline_rounded, size: 16),
                    label: Text(AccountStrings.action('disable')),
                  )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x88040D1E),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: ReviewHudColors.borderSubtle),
                  ),
                  child: Text(
                    AccountStrings.staffReadOnly,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 10.5,
                      color: ReviewHudColors.textMuted,
                    ),
                  ),
                ),

              const SizedBox(height: 14),
              // Lịch sử gần nhất (tối đa 3 dòng siêu gọn)
              Text(
                'LỊCH SỬ GẦN NHẤT',
                style: AppTextStyles.mono.copyWith(
                  fontSize: 9.5,
                  letterSpacing: 0.7,
                  color: ReviewHudColors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              _buildHistoryList(limit: 3),
            ] else ...[
              _buildHistoryList(limit: 12),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryList({required int limit}) {
    if (_loadingHistory) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: LinearProgressIndicator(
          minHeight: 2,
          color: ReviewHudColors.cyan,
          backgroundColor: ReviewHudColors.surfaceSubtle,
        ),
      );
    }
    if (_historyFailed) {
      return Row(
        children: [
          Expanded(
            child: Text(
              AccountStrings.error,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 11,
                color: ReviewHudColors.red,
              ),
            ),
          ),
          TextButton(
            onPressed: _loadHistory,
            child: const Text(AccountStrings.retry),
          ),
        ],
      );
    }
    if (_events.isEmpty) {
      return Text(
        AccountStrings.historyEmpty,
        style: AppTextStyles.bodySmall.copyWith(
          fontSize: 11,
          color: ReviewHudColors.textMuted,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final ev in _events.take(limit))
          _HistoryRow(
            event: ev,
            onOpenRisk: ev.riskReportId == null
                ? null
                : () => _openCase(ev, true),
            onOpenTicket: ev.ticketId == null
                ? null
                : () => _openCase(ev, false),
          ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.account});
  final StaffAccount account;

  @override
  Widget build(BuildContext context) {
    final c = account.disabled ? ReviewHudColors.red : ReviewHudColors.emerald;
    final until = account.disabledUntil;
    String text;
    if (!account.disabled) {
      text = 'Hoạt động';
    } else if (until == null) {
      text = 'Khóa vĩnh viễn';
    } else {
      final diff = until.difference(DateTime.now());
      text = diff.inDays >= 1
          ? 'Khóa · còn ${diff.inDays} ngày'
          : diff.inHours >= 1
          ? 'Khóa · còn ${diff.inHours} giờ'
          : 'Đang khóa';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: c.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5.5,
            height: 5.5,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: AppTextStyles.mono.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: c,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(4),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFF0E2342) : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: selected ? ReviewHudColors.borderStrong : Colors.transparent,
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: AppTextStyles.labelSmall.copyWith(
          fontSize: 11,
          letterSpacing: 0,
          color: selected ? ReviewHudColors.cyan : ReviewHudColors.textSecondary,
        ),
      ),
    ),
  );
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.icon,
    required this.text,
    this.mono = false,
    this.trailingTag,
  });

  final IconData icon;
  final String text;
  final bool mono;
  final String? trailingTag;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 14, color: ReviewHudColors.textMuted),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: (mono ? AppTextStyles.mono : AppTextStyles.bodySmall).copyWith(
            fontSize: 11.5,
            color: ReviewHudColors.text,
          ),
        ),
      ),
      if (trailingTag != null) ...[
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
          decoration: BoxDecoration(
            color: const Color(0xFF0B1F3B),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: ReviewHudColors.borderSubtle),
          ),
          child: Text(
            trailingTag!,
            style: AppTextStyles.mono.copyWith(
              fontSize: 9.5,
              color: ReviewHudColors.textSecondary,
            ),
          ),
        ),
      ],
    ],
  );
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.event,
    this.onOpenRisk,
    this.onOpenTicket,
  });

  final AccountEvent event;
  final VoidCallback? onOpenRisk, onOpenTicket;

  @override
  Widget build(BuildContext context) {
    final color = switch (event.action) {
      'disable' => ReviewHudColors.red,
      'adjust' => ReviewHudColors.amber,
      'release' => ReviewHudColors.emerald,
      _ => ReviewHudColors.cyan,
    };
    final local = event.createdAt.toLocal();
    final dd = local.day.toString().padLeft(2, '0');
    final mm = local.month.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mi = local.minute.toString().padLeft(2, '0');

    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0x88040D1E),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: ReviewHudColors.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Tooltip(
              message: event.reason,
              child: Text(
                '${AccountStrings.action(event.action)} · $dd/$mm $hh:$mi',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 11,
                  color: ReviewHudColors.text,
                ),
              ),
            ),
          ),
          if (onOpenRisk != null)
            InkWell(
              onTap: onOpenRisk,
              child: Text(
                'Sự cố',
                style: AppTextStyles.mono.copyWith(
                  fontSize: 10,
                  color: ReviewHudColors.cyan,
                  decoration: TextDecoration.underline,
                ),
              ),
            )
          else if (onOpenTicket != null)
            InkWell(
              onTap: onOpenTicket,
              child: Text(
                'Hỗ trợ',
                style: AppTextStyles.mono.copyWith(
                  fontSize: 10,
                  color: ReviewHudColors.cyan,
                  decoration: TextDecoration.underline,
                ),
              ),
            )
          else if (event.actorName != null)
            Text(
              event.actorName!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.mono.copyWith(
                fontSize: 9.5,
                color: ReviewHudColors.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}
