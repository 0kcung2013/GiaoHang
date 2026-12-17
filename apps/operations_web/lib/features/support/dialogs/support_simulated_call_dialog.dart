import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/support_work_theme.dart';

/// Thông tin đối tượng nhận cuộc gọi giả lập từ màn Công việc / Đánh giá xấu CSKH.
class SupportCallTarget {
  const SupportCallTarget({
    required this.name,
    required this.phone,
    required this.roleLabel,
    this.isDriver = false,
    this.orderCode,
  });

  final String name;
  final String phone;
  final String roleLabel;
  final bool isDriver;
  final String? orderCode;

  bool get hasPhone => phone.trim().isNotEmpty;
  String get displayPhone => hasPhone ? phone.trim() : 'Chưa cập nhật SĐT';
}

enum _CallPhase { ringing, connected, ended }

enum _CallOutcome {
  verified('Đã liên hệ & đối chiếu', CupertinoIcons.checkmark_circle_fill),
  noAnswer('Không nghe máy', CupertinoIcons.phone_down),
  busy('Thuê bao / máy bận', CupertinoIcons.slash_circle),
  callback('Hẹn gọi lại', CupertinoIcons.clock_fill);

  const _CallOutcome(this.label, this.icon);
  final String label;
  final IconData icon;
}

const _quickCallNotes = <String>[
  'Đã xác minh thông tin đơn và hướng xử lý với người dùng.',
  'Tài xế xác nhận kiện hàng vượt kích thước, đã gửi ảnh đối chiếu.',
  'Khách hàng đồng ý hủy đơn và tạo lại đơn đúng kích thước.',
  'Đã gọi 2 lần nhưng không nghe máy, sẽ thử liên hệ lại.',
];

Future<void> showSupportSimulatedCallDialog(
  BuildContext context, {
  required SupportCallTarget target,
  bool canSaveInternalNote = false,
  Future<void> Function(String note)? onSaveInternalNote,
  List<String>? quickNotes,
  String? saveNoteHint,
  VoidCallback? onOpenChat,
  Duration ringingDuration = const Duration(milliseconds: 1600),
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  barrierColor: SupportWorkColors.modalOverlay,
  builder: (_) => SupportSimulatedCallDialog(
    target: target,
    canSaveInternalNote: canSaveInternalNote,
    onSaveInternalNote: onSaveInternalNote,
    quickNotes: quickNotes,
    saveNoteHint: saveNoteHint,
    onOpenChat: onOpenChat,
    ringingDuration: ringingDuration,
  ),
);

/// Hộp thoại giả lập cuộc gọi tổng đài CSKH:
/// Đổ chuông -> Tự bắt máy đếm thời gian + sóng âm + Tắt mic/Loa ngoài/Giữ máy/Bàn phím
/// -> Ghi kết quả vào ghi chú nội bộ.
class SupportSimulatedCallDialog extends StatefulWidget {
  const SupportSimulatedCallDialog({
    required this.target,
    this.canSaveInternalNote = false,
    this.onSaveInternalNote,
    this.quickNotes,
    this.saveNoteHint,
    this.onOpenChat,
    this.ringingDuration = const Duration(milliseconds: 1600),
    super.key,
  });

  final SupportCallTarget target;
  final bool canSaveInternalNote;
  final Future<void> Function(String note)? onSaveInternalNote;
  final List<String>? quickNotes;
  final String? saveNoteHint;
  final VoidCallback? onOpenChat;
  final Duration ringingDuration;

  @override
  State<SupportSimulatedCallDialog> createState() =>
      _SupportSimulatedCallDialogState();
}

class _SupportSimulatedCallDialogState extends State<SupportSimulatedCallDialog>
    with SingleTickerProviderStateMixin {
  _CallPhase _phase = _CallPhase.ringing;
  _CallOutcome _outcome = _CallOutcome.verified;
  bool _muted = false;
  bool _speaker = true;
  bool _onHold = false;
  bool _showKeypad = false;
  bool _copiedPhone = false;
  bool _saving = false;
  String _dtmfInput = '';
  String? _saveError;
  int _elapsedSeconds = 0;

  Timer? _ringTimer;
  Timer? _clockTimer;
  Timer? _copiedTimer;
  final _noteController = TextEditingController();
  late final AnimationController _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    _startRinging();
  }

  void _startRinging() {
    _ringTimer?.cancel();
    _clockTimer?.cancel();
    setState(() {
      _phase = _CallPhase.ringing;
      _onHold = false;
      _showKeypad = false;
      _dtmfInput = '';
      _elapsedSeconds = 0;
      _saveError = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _phase == _CallPhase.ended) return;
      if (!MediaQuery.disableAnimationsOf(context)) {
        _pulseController.repeat();
      }
    });
    _ringTimer = Timer(widget.ringingDuration, () {
      if (!mounted || _phase != _CallPhase.ringing) return;
      _connectCall();
    });
  }

  void _connectCall() {
    _ringTimer?.cancel();
    setState(() {
      _phase = _CallPhase.connected;
      _onHold = false;
      _outcome = _CallOutcome.verified;
    });
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _phase != _CallPhase.connected) return;
      setState(() => _elapsedSeconds += 1);
    });
  }

  void _endCall({_CallOutcome? forcedOutcome}) {
    _ringTimer?.cancel();
    _clockTimer?.cancel();
    _pulseController.stop();
    setState(() {
      if (forcedOutcome != null) {
        _outcome = forcedOutcome;
      } else if (_phase == _CallPhase.ringing) {
        _outcome = _CallOutcome.noAnswer;
      }
      _onHold = false;
      _showKeypad = false;
      _phase = _CallPhase.ended;
    });
  }

  void _copyPhone() {
    if (!widget.target.hasPhone) return;
    Clipboard.setData(ClipboardData(text: widget.target.phone.trim()));
    _copiedTimer?.cancel();
    setState(() => _copiedPhone = true);
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copiedPhone = false);
    });
  }

  void _pressKey(String key) {
    setState(() {
      if (_dtmfInput.length >= 16) {
        _dtmfInput = _dtmfInput.substring(1) + key;
      } else {
        _dtmfInput += key;
      }
    });
  }

  String _formatDuration(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _saveNoteAndClose() async {
    final onSave = widget.onSaveInternalNote;
    if (!widget.canSaveInternalNote || onSave == null || _saving) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    final target = widget.target;
    final detail = _noteController.text.trim();
    final lines = [
      'Nhật ký cuộc gọi đối chiếu (Giả lập)',
      '• Đối tượng: ${target.roleLabel} — ${target.name} (${target.displayPhone})',
      if (target.orderCode != null && target.orderCode!.isNotEmpty)
        '• Đơn hàng: ${target.orderCode}',
      '• Kết quả: ${_outcome.label}${_elapsedSeconds > 0 ? ' · Thời lượng ${_formatDuration(_elapsedSeconds)}' : ''}',
      if (detail.isNotEmpty) '• Nội dung đối chiếu: $detail',
    ];
    try {
      await onSave(lines.join('\n'));
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError = 'Chưa lưu được ghi chú nội bộ. Vui lòng thử lại.';
        });
      }
    }
  }

  @override
  void dispose() {
    _ringTimer?.cancel();
    _clockTimer?.cancel();
    _copiedTimer?.cancel();
    _pulseController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.target;
    final isLive = _phase != _CallPhase.ended;
    final statusBadge = switch (_phase) {
      _CallPhase.ringing => (
        label: 'Đang đổ chuông...',
        fg: SupportWorkColors.warning,
        bg: SupportWorkColors.warningSoft,
        border: SupportWorkColors.warningBorder,
      ),
      _CallPhase.connected when _onHold => (
        label: 'Đang giữ máy · ${_formatDuration(_elapsedSeconds)}',
        fg: SupportWorkColors.warning,
        bg: SupportWorkColors.warningSoft,
        border: SupportWorkColors.warningBorder,
      ),
      _CallPhase.connected => (
        label: 'Đang kết nối · ${_formatDuration(_elapsedSeconds)}',
        fg: SupportWorkColors.success,
        bg: SupportWorkColors.successSoft,
        border: SupportWorkColors.successBorder,
      ),
      _CallPhase.ended => (
        label: _elapsedSeconds > 0
            ? 'Đã kết thúc · ${_formatDuration(_elapsedSeconds)}'
            : 'Đã kết thúc cuộc gọi',
        fg: SupportWorkColors.textSecondary,
        bg: SupportWorkColors.panelElevated,
        border: SupportWorkColors.border,
      ),
    };

    return Dialog(
      key: const Key('support-simulated-call-dialog'),
      insetPadding: const EdgeInsets.all(16),
      backgroundColor: SupportWorkColors.panel,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: SupportWorkRadius.modalBorder,
        side: BorderSide(color: SupportWorkColors.borderStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                decoration: const BoxDecoration(
                  color: SupportWorkColors.bgPage,
                  border: Border(
                    bottom: BorderSide(color: SupportWorkColors.border),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.phone_fill,
                      size: 15,
                      color: SupportWorkColors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Tổng đài đối chiếu (Giả lập)',
                        style: SupportWorkText.sans(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: SupportWorkColors.text,
                        ),
                      ),
                    ),
                    if (target.orderCode != null &&
                        target.orderCode!.isNotEmpty)
                      SupportWorkTag(
                        label: target.orderCode!,
                        foreground: SupportWorkColors.text,
                        background: SupportWorkColors.panel,
                        border: SupportWorkColors.border,
                        mono: true,
                      ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Đóng',
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(),
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        CupertinoIcons.xmark,
                        size: 16,
                        color: SupportWorkColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Call identity + live status
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                child: Column(
                  children: [
                    _AnimatedCallAvatar(
                      controller: _pulseController,
                      active: isLive && !_onHold,
                      connected: _phase == _CallPhase.connected && !_onHold,
                      isDriver: target.isDriver,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      target.name,
                      textAlign: TextAlign.center,
                      style: SupportWorkText.sans(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: SupportWorkColors.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Text(
                          target.roleLabel,
                          style: SupportWorkText.sans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: SupportWorkColors.textSecondary,
                          ),
                        ),
                        const Text(
                          '·',
                          style: TextStyle(color: SupportWorkColors.textMuted),
                        ),
                        SelectableText(
                          target.displayPhone,
                          style: SupportWorkText.mono(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: target.hasPhone
                                ? SupportWorkColors.cyan
                                : SupportWorkColors.textMuted,
                          ),
                        ),
                        if (target.hasPhone)
                          InkWell(
                            key: const Key('simulated-call-copy-phone'),
                            onTap: _copyPhone,
                            borderRadius: SupportWorkRadius.pillBorder,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _copiedPhone
                                    ? SupportWorkColors.successSoft
                                    : SupportWorkColors.panelElevated,
                                borderRadius: SupportWorkRadius.pillBorder,
                                border: Border.all(
                                  color: _copiedPhone
                                      ? SupportWorkColors.successBorder
                                      : SupportWorkColors.border,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _copiedPhone
                                        ? CupertinoIcons.checkmark
                                        : CupertinoIcons.doc_on_doc,
                                    size: 11,
                                    color: _copiedPhone
                                        ? SupportWorkColors.success
                                        : SupportWorkColors.textSecondary,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    _copiedPhone ? 'Đã chép' : 'Chép',
                                    style: SupportWorkText.sans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: _copiedPhone
                                          ? SupportWorkColors.success
                                          : SupportWorkColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SupportWorkTag(
                      key: const Key('simulated-call-status'),
                      label: statusBadge.label,
                      foreground: statusBadge.fg,
                      background: statusBadge.bg,
                      border: statusBadge.border,
                      dot: isLive,
                      mono: _phase == _CallPhase.connected,
                    ),
                    if (_phase == _CallPhase.connected) ...[
                      const SizedBox(height: 12),
                      _VoiceWaveIndicator(
                        controller: _pulseController,
                        muted: _muted || _onHold,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _onHold
                            ? 'Cuộc gọi đang tạm giữ (chế độ demo)'
                            : _muted
                            ? 'Micro đang tắt'
                            : 'Đường truyền tổng đài ảo ổn định (Demo)',
                        style: SupportWorkText.sans(
                          fontSize: 11.5,
                          color: SupportWorkColors.textMuted,
                        ),
                      ),
                    ] else if (_phase == _CallPhase.ringing) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Chế độ giả lập tổng đài CSKH · Không phát sinh cước',
                        textAlign: TextAlign.center,
                        style: SupportWorkText.sans(
                          fontSize: 11.5,
                          color: SupportWorkColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Active call controls OR post-call summary form
              if (isLive)
                _buildLiveControls()
              else
                _buildPostCallLogForm(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLiveControls() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 12,
          children: [
            _CallToggleButton(
              icon: _muted
                  ? CupertinoIcons.mic_slash_fill
                  : CupertinoIcons.mic_fill,
              label: _muted ? 'Đã tắt mic' : 'Tắt mic',
              active: _muted,
              onTap: () => setState(() => _muted = !_muted),
            ),
            _CallToggleButton(
              icon: _speaker
                  ? CupertinoIcons.speaker_2_fill
                  : CupertinoIcons.speaker_1_fill,
              label: _speaker ? 'Loa ngoài' : 'Tai nghe',
              active: _speaker,
              onTap: () => setState(() => _speaker = !_speaker),
            ),
            if (_phase == _CallPhase.connected)
              _CallToggleButton(
                key: const Key('simulated-call-hold'),
                icon: _onHold
                    ? CupertinoIcons.play_fill
                    : CupertinoIcons.pause_fill,
                label: _onHold ? 'Tiếp tục' : 'Giữ máy',
                active: _onHold,
                onTap: () => setState(() => _onHold = !_onHold),
              ),
            _CallToggleButton(
              key: const Key('simulated-call-keypad-toggle'),
              icon: CupertinoIcons.circle_grid_3x3_fill,
              label: 'Bàn phím',
              active: _showKeypad,
              onTap: () => setState(() => _showKeypad = !_showKeypad),
            ),
            _CallToggleButton(
              key: const Key('simulated-call-no-answer'),
              icon: CupertinoIcons.phone_down,
              label: 'Không nghe',
              active: false,
              onTap: () => _endCall(forcedOutcome: _CallOutcome.noAnswer),
            ),
          ],
        ),
        if (_showKeypad) ...[
          const SizedBox(height: 14),
          _SimulatedDtmfKeypad(
            entered: _dtmfInput,
            onKey: _pressKey,
            onClear: () => setState(() => _dtmfInput = ''),
          ),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            if (_phase == _CallPhase.ringing) ...[
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('simulated-call-connect-now'),
                  onPressed: _connectCall,
                  icon: const Icon(
                    CupertinoIcons.phone_fill_arrow_down_left,
                    size: 15,
                    color: SupportWorkColors.success,
                  ),
                  label: const Text('Bắt máy ngay'),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: FilledButton.icon(
                key: const Key('simulated-call-hangup'),
                onPressed: _endCall,
                style: FilledButton.styleFrom(
                  backgroundColor: SupportWorkColors.error,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 42),
                ),
                icon: const Icon(
                  CupertinoIcons.phone_down_fill,
                  size: 16,
                  color: Colors.white,
                ),
                label: const Text('Kết thúc cuộc gọi'),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _buildPostCallLogForm() => Container(
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
    decoration: const BoxDecoration(
      color: SupportWorkColors.bgPage,
      border: Border(top: BorderSide(color: SupportWorkColors.border)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'KẾT QUẢ ĐỐI CHIẾU',
          style: SupportWorkText.sans(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: SupportWorkColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final item in _CallOutcome.values)
              _OutcomeChip(
                outcome: item,
                selected: _outcome == item,
                onTap: () => setState(() => _outcome = item),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Ghi chú nội dung trao đổi',
          style: SupportWorkText.sans(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: SupportWorkColors.text,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('simulated-call-note-field'),
          controller: _noteController,
          maxLines: 3,
          minLines: 2,
          style: SupportWorkText.sans(
            fontSize: 13,
            color: SupportWorkColors.text,
          ),
          decoration: const InputDecoration(
            hintText: 'Nhập kết quả xác minh với khách hàng / tài xế...',
            fillColor: SupportWorkColors.panel,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final sample in widget.quickNotes ?? _quickCallNotes)
              InkWell(
                onTap: () => setState(() => _noteController.text = sample),
                borderRadius: SupportWorkRadius.pillBorder,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: SupportWorkColors.panel,
                    borderRadius: SupportWorkRadius.pillBorder,
                    border: Border.all(color: SupportWorkColors.border),
                  ),
                  child: Text(
                    sample,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SupportWorkText.sans(
                      fontSize: 11.5,
                      color: SupportWorkColors.textSecondary,
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (!widget.canSaveInternalNote &&
            widget.saveNoteHint != null &&
            widget.saveNoteHint!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: SupportWorkColors.cyanSoft,
              borderRadius: SupportWorkRadius.controlBorder,
              border: Border.all(color: SupportWorkColors.cyanBorder),
            ),
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.info_circle_fill,
                  size: 14,
                  color: SupportWorkColors.cyan,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.saveNoteHint!,
                    style: SupportWorkText.sans(
                      fontSize: 11.5,
                      color: SupportWorkColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (_saveError != null) ...[
          const SizedBox(height: 8),
          Text(
            _saveError!,
            style: SupportWorkText.sans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: SupportWorkColors.error,
            ),
          ),
        ],
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            if (widget.onOpenChat != null)
              OutlinedButton.icon(
                key: const Key('simulated-call-open-chat'),
                onPressed: _saving
                    ? null
                    : () {
                        Navigator.of(context).pop();
                        widget.onOpenChat!();
                      },
                icon: const Icon(
                  CupertinoIcons.chat_bubble_text,
                  size: 14,
                  color: SupportWorkColors.cyan,
                ),
                label: const Text('Mở chat'),
              ),
            OutlinedButton.icon(
              onPressed: _saving ? null : _startRinging,
              icon: const Icon(
                CupertinoIcons.phone_fill,
                size: 14,
                color: SupportWorkColors.success,
              ),
              label: const Text('Gọi lại'),
            ),
            TextButton(
              onPressed: _saving ? null : () => Navigator.of(context).pop(),
              child: const Text('Đóng'),
            ),
            if (widget.canSaveInternalNote &&
                widget.onSaveInternalNote != null)
              FilledButton.icon(
                key: const Key('simulated-call-save-note'),
                onPressed: _saving ? null : _saveNoteAndClose,
                icon: const Icon(
                  CupertinoIcons.lock_fill,
                  size: 14,
                  color: Colors.white,
                ),
                label: Text(_saving ? 'Đang lưu...' : 'Lưu ghi chú nội bộ'),
              ),
          ],
        ),
      ],
    ),
  );
}

class _AnimatedCallAvatar extends StatelessWidget {
  const _AnimatedCallAvatar({
    required this.controller,
    required this.active,
    required this.connected,
    required this.isDriver,
  });

  final AnimationController controller;
  final bool active;
  final bool connected;
  final bool isDriver;

  @override
  Widget build(BuildContext context) {
    final tone = connected
        ? SupportWorkColors.success
        : active
        ? SupportWorkColors.warning
        : SupportWorkColors.cyan;
    final softBg = connected
        ? SupportWorkColors.successSoft
        : active
        ? SupportWorkColors.warningSoft
        : SupportWorkColors.cyanSoft;

    return SizedBox(
      width: 84,
      height: 84,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (active)
            AnimatedBuilder(
              animation: controller,
              builder: (_, _) {
                final v = controller.value;
                return Container(
                  width: 58 + (24 * v),
                  height: 58 + (24 * v),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: tone.withValues(alpha: (1 - v) * 0.55),
                      width: 2,
                    ),
                  ),
                );
              },
            ),
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: softBg,
              shape: BoxShape.circle,
              border: Border.all(color: tone, width: 1.8),
            ),
            child: Icon(
              isDriver
                  ? CupertinoIcons.car_detailed
                  : CupertinoIcons.person_fill,
              size: 26,
              color: tone,
            ),
          ),
        ],
      ),
    );
  }
}

class _VoiceWaveIndicator extends StatelessWidget {
  const _VoiceWaveIndicator({
    required this.controller,
    required this.muted,
  });

  final AnimationController controller;
  final bool muted;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 22,
    child: AnimatedBuilder(
      animation: controller,
      builder: (_, _) {
        final phase = controller.value * math.pi * 2;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 7; i++)
              Container(
                width: 3.5,
                height: muted
                    ? 4
                    : 6 + (math.sin(phase + i * 0.9).abs() * 14),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: muted
                      ? SupportWorkColors.textMuted
                      : SupportWorkColors.success,
                  borderRadius: SupportWorkRadius.pillBorder,
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _CallToggleButton extends StatelessWidget {
  const _CallToggleButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Material(
        color: active
            ? SupportWorkColors.cyanSoft
            : SupportWorkColors.panelElevated,
        shape: CircleBorder(
          side: BorderSide(
            color: active
                ? SupportWorkColors.cyanBorder
                : SupportWorkColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              icon,
              size: 18,
              color: active
                  ? SupportWorkColors.cyan
                  : SupportWorkColors.textSecondary,
            ),
          ),
        ),
      ),
      const SizedBox(height: 5),
      Text(
        label,
        style: SupportWorkText.sans(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: SupportWorkColors.textSecondary,
        ),
      ),
    ],
  );
}

class _OutcomeChip extends StatelessWidget {
  const _OutcomeChip({
    required this.outcome,
    required this.selected,
    required this.onTap,
  });

  final _CallOutcome outcome;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? SupportWorkColors.cyanSoft : SupportWorkColors.panel,
    borderRadius: SupportWorkRadius.pillBorder,
    child: InkWell(
      onTap: onTap,
      borderRadius: SupportWorkRadius.pillBorder,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: SupportWorkRadius.pillBorder,
          border: Border.all(
            color: selected
                ? SupportWorkColors.cyanBorder
                : SupportWorkColors.borderStrong,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              outcome.icon,
              size: 13.5,
              color: selected
                  ? SupportWorkColors.cyan
                  : SupportWorkColors.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              outcome.label,
              style: SupportWorkText.sans(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected
                    ? SupportWorkColors.cyan
                    : SupportWorkColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SimulatedDtmfKeypad extends StatelessWidget {
  const _SimulatedDtmfKeypad({
    required this.entered,
    required this.onKey,
    required this.onClear,
  });

  final String entered;
  final ValueChanged<String> onKey;
  final VoidCallback onClear;

  static const _rows = [
    [('1', ''), ('2', 'ABC'), ('3', 'DEF')],
    [('4', 'GHI'), ('5', 'JKL'), ('6', 'MNO')],
    [('7', 'PQRS'), ('8', 'TUV'), ('9', 'WXYZ')],
    [('*', ''), ('0', '+'), ('#', '')],
  ];

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('simulated-call-keypad'),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: SupportWorkColors.bgPage,
      borderRadius: SupportWorkRadius.controlBorder,
      border: Border.all(color: SupportWorkColors.border),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: SupportWorkColors.panel,
            borderRadius: SupportWorkRadius.controlBorder,
            border: Border.all(color: SupportWorkColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  entered.isEmpty ? 'Nhập phím bấm nhánh (DTMF)...' : entered,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: entered.isEmpty
                      ? SupportWorkText.sans(
                          fontSize: 11.5,
                          color: SupportWorkColors.textMuted,
                        )
                      : SupportWorkText.mono(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: SupportWorkColors.text,
                        ),
                ),
              ),
              if (entered.isNotEmpty)
                InkWell(
                  onTap: onClear,
                  borderRadius: SupportWorkRadius.pillBorder,
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      CupertinoIcons.clear_circled_solid,
                      size: 14,
                      color: SupportWorkColors.textMuted,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        for (final row in _rows) ...[
          Row(
            children: [
              for (var i = 0; i < row.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Material(
                    color: SupportWorkColors.panel,
                    borderRadius: SupportWorkRadius.controlBorder,
                    child: InkWell(
                      onTap: () => onKey(row[i].$1),
                      borderRadius: SupportWorkRadius.controlBorder,
                      child: Container(
                        height: 36,
                        decoration: BoxDecoration(
                          borderRadius: SupportWorkRadius.controlBorder,
                          border: Border.all(color: SupportWorkColors.border),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              row[i].$1,
                              style: SupportWorkText.mono(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: SupportWorkColors.text,
                              ),
                            ),
                            if (row[i].$2.isNotEmpty)
                              Text(
                                row[i].$2,
                                style: SupportWorkText.sans(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.5,
                                  color: SupportWorkColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (row != _rows.last) const SizedBox(height: 6),
        ],
      ],
    ),
  );
}
