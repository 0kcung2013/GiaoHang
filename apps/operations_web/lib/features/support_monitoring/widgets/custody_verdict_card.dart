import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../goods_recovery/goods_recovery_entries.dart';
import '../../support/widgets/support_work_theme.dart';
import '../constants/custody_strings.dart';
import '../models/custody_escalation.dart';

/// Chọn và lưu kết luận xác minh; mở lối vào truy thu khi nghi chiếm giữ.
class CustodyVerdictCard extends StatefulWidget {
  const CustodyVerdictCard({
    required this.record,
    required this.canWrite,
    required this.closed,
    required this.onSave,
    this.orderId,
    super.key,
  });

  final CustodyVerdictRecord? record;
  final bool canWrite;
  final bool closed;
  final String? orderId;
  final Future<void> Function(CustodyVerdict verdict, String note) onSave;

  @override
  State<CustodyVerdictCard> createState() => _CustodyVerdictCardState();
}

class _CustodyVerdictCardState extends State<CustodyVerdictCard> {
  final _note = TextEditingController();
  CustodyVerdict? _selected;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selected = widget.record?.verdict;
  }

  @override
  void didUpdateWidget(CustodyVerdictCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final record = widget.record;
    if (record != null &&
        record.recordedAt != oldWidget.record?.recordedAt &&
        !_saving) {
      _selected = record.verdict;
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final verdict = _selected;
    if (verdict == null || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(verdict, _note.text);
      _note.clear();
    } catch (_) {
      if (mounted) setState(() => _error = CustodyStrings.saveError);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    final editable = widget.canWrite && !widget.closed;
    final shown = editable ? _selected : record?.verdict;
    final showRecovery =
        widget.orderId != null && shown == CustodyVerdict.suspected;

    return Container(
      key: const Key('custody-verdict-card'),
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(color: SupportWorkColors.border),
        boxShadow: SupportWorkColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.checkmark_shield,
                  size: 15,
                  color: SupportWorkColors.cyan,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: CustodyStrings.verdictTitle,
                      style: SupportWorkText.sans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SupportWorkColors.text,
                      ),
                      children: [
                        TextSpan(
                          text:
                              '  ${record != null
                                  ? CustodyStrings.verdictRecorded(record.recordedAt)
                                  : widget.closed
                                  ? CustodyStrings.verdictNone
                                  : CustodyStrings.verdictRequired}',
                          style: SupportWorkText.sans(
                            fontSize: 12,
                            color: SupportWorkColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: SupportWorkColors.border),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final options = [
                      for (final verdict in CustodyVerdict.values)
                        _VerdictOption(
                          verdict: verdict,
                          selected: shown == verdict,
                          onTap: editable
                              ? () => setState(() => _selected = verdict)
                              : null,
                        ),
                    ];
                    if (constraints.maxWidth < 520) {
                      return Column(spacing: 8, children: options);
                    }
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 8,
                        children: [
                          for (final option in options) Expanded(child: option),
                        ],
                      ),
                    );
                  },
                ),
                if (record != null && record.note.isNotEmpty)
                  Text(
                    record.note,
                    style: SupportWorkText.sans(
                      fontSize: 12.5,
                      color: SupportWorkColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                if (editable) ...[
                  TextField(
                    key: const Key('custody-verdict-note'),
                    controller: _note,
                    minLines: 2,
                    maxLines: 4,
                    style: SupportWorkText.sans(
                      fontSize: 13,
                      color: SupportWorkColors.text,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: CustodyStrings.notePlaceholder,
                      hintStyle: SupportWorkText.sans(
                        fontSize: 12.5,
                        color: SupportWorkColors.textMuted,
                      ),
                      border: const OutlineInputBorder(
                        borderRadius: SupportWorkRadius.controlBorder,
                        borderSide: BorderSide(
                          color: SupportWorkColors.borderStrong,
                        ),
                      ),
                    ),
                  ),
                  if (_error != null)
                    Text(
                      _error!,
                      style: SupportWorkText.sans(
                        fontSize: 12,
                        color: SupportWorkColors.error,
                      ),
                    ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360),
                        child: Text(
                          CustodyStrings.closeHint,
                          style: SupportWorkText.sans(
                            fontSize: 11.5,
                            color: SupportWorkColors.textMuted,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        key: const Key('custody-verdict-save'),
                        onPressed: _selected == null || _saving ? null : _save,
                        style: FilledButton.styleFrom(
                          backgroundColor: SupportWorkColors.cyan,
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: _saving
                            ? const SizedBox.square(
                                dimension: 13,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(CupertinoIcons.checkmark, size: 14),
                        label: const Text(CustodyStrings.saveVerdict),
                      ),
                    ],
                  ),
                ] else if (!widget.closed)
                  Text(
                    CustodyStrings.needAssignment,
                    style: SupportWorkText.sans(
                      fontSize: 12,
                      color: SupportWorkColors.textMuted,
                    ),
                  ),
                if (showRecovery)
                  GoodsRecoveryEntry(orderId: widget.orderId, prominent: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VerdictOption extends StatelessWidget {
  const _VerdictOption({
    required this.verdict,
    required this.selected,
    this.onTap,
  });

  final CustodyVerdict verdict;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = switch (verdict) {
      CustodyVerdict.safe => (
        CupertinoIcons.checkmark_circle_fill,
        SupportWorkColors.success,
      ),
      CustodyVerdict.unreachable => (
        CupertinoIcons.phone_down_fill,
        SupportWorkColors.warning,
      ),
      CustodyVerdict.suspected => (
        CupertinoIcons.exclamationmark_octagon_fill,
        SupportWorkColors.error,
      ),
    };
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: Material(
        color: selected ? SupportWorkColors.selectedRow : Colors.white,
        borderRadius: SupportWorkRadius.controlBorder,
        child: InkWell(
          key: Key('custody-verdict-${verdict.name}'),
          onTap: onTap,
          borderRadius: SupportWorkRadius.controlBorder,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: SupportWorkRadius.controlBorder,
              border: Border.all(
                color: selected
                    ? SupportWorkColors.cyan
                    : SupportWorkColors.border,
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 15, color: tone),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        verdict.label,
                        style: SupportWorkText.sans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: SupportWorkColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  verdict.hint,
                  style: SupportWorkText.sans(
                    fontSize: 12,
                    color: SupportWorkColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
