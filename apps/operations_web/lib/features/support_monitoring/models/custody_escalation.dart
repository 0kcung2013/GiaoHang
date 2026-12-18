import '../../support/models/support_ticket.dart';
import '../constants/custody_strings.dart';

/// Kết luận xác minh CSKH ghi cho vụ việc mất GPS khi tài xế đang giữ hàng.
///
/// Lưu bằng ghi chú nội bộ (`case_messages`, visibility internal) trên kênh
/// Tài xế, không cần cột hoặc bảng mới.
enum CustodyVerdict {
  safe,
  unreachable,
  suspected;

  String get label => switch (this) {
    CustodyVerdict.safe => CustodyStrings.verdictSafe,
    CustodyVerdict.unreachable => CustodyStrings.verdictUnreachable,
    CustodyVerdict.suspected => CustodyStrings.verdictSuspected,
  };

  String get hint => switch (this) {
    CustodyVerdict.safe => CustodyStrings.verdictSafeHint,
    CustodyVerdict.unreachable => CustodyStrings.verdictUnreachableHint,
    CustodyVerdict.suspected => CustodyStrings.verdictSuspectedHint,
  };

  /// Kết thúc vụ việc chỉ khi hàng đã an toàn hoặc đã chuyển sang truy thu.
  bool get allowsClosing => this != CustodyVerdict.unreachable;

  static CustodyVerdict? fromLabel(String value) {
    for (final verdict in values) {
      if (verdict.label == value) return verdict;
    }
    return null;
  }
}

/// Một kết luận đã ghi, đọc lại từ ghi chú nội bộ.
class CustodyVerdictRecord {
  const CustodyVerdictRecord({
    required this.verdict,
    required this.note,
    required this.recordedAt,
  });

  final CustodyVerdict verdict;
  final String note;
  final DateTime recordedAt;

  static String encode(CustodyVerdict verdict, String note) {
    final detail = note.trim();
    final head = '${CustodyStrings.verdictMarker} ${verdict.label}';
    return detail.isEmpty ? head : '$head — $detail';
  }

  static CustodyVerdictRecord? tryParse(CaseMessage message) {
    if (!message.isInternal) return null;
    final body = message.body.trim();
    if (!body.startsWith(CustodyStrings.verdictMarker)) return null;
    final rest = body.substring(CustodyStrings.verdictMarker.length).trim();
    final split = rest.indexOf(' — ');
    final label = split < 0 ? rest : rest.substring(0, split);
    final verdict = CustodyVerdict.fromLabel(label.trim());
    if (verdict == null) return null;
    return CustodyVerdictRecord(
      verdict: verdict,
      note: split < 0 ? '' : rest.substring(split + 3).trim(),
      recordedAt: message.createdAt,
    );
  }

  /// Kết luận mới nhất trong hội thoại, hoặc null nếu chưa có.
  static CustodyVerdictRecord? latest(Iterable<CaseMessage>? messages) {
    CustodyVerdictRecord? found;
    for (final message in messages ?? const <CaseMessage>[]) {
      final record = tryParse(message);
      if (record == null) continue;
      if (found == null || !record.recordedAt.isBefore(found.recordedAt)) {
        found = record;
      }
    }
    return found;
  }
}

enum CustodyStepKind { detected, callDriver, notifyParties, recovery }

enum CustodyStepState { done, current, overdue, upcoming, skipped }

class CustodyStep {
  const CustodyStep({
    required this.kind,
    required this.minute,
    required this.dueAt,
    required this.state,
    this.result,
    this.remindedAt,
  });

  final CustodyStepKind kind;
  final int minute;
  final DateTime dueAt;
  final CustodyStepState state;
  final String? result;

  /// Lúc server (cron `remind-custody-escalation`) đã nhắc CSKH/Admin cho bước này.
  final DateTime? remindedAt;

  bool get isActive =>
      state == CustodyStepState.current || state == CustodyStepState.overdue;
}

/// Tiến độ leo thang tính hoàn toàn từ dữ liệu sẵn có của vụ việc.
///
/// Mốc được người dùng duyệt ngày 2026-12-18: phút 10 gọi tài xế xác minh,
/// phút 30 báo khách và Admin, phút 60 gợi ý lập truy thu. Mốc tính từ lúc
/// hệ thống tạo hồ sơ giám sát (giờ server của ticket). Nhắc phút 30/60 do
/// cron server `remind-custody-escalation` gửi; giao diện chỉ hiển thị và ghi
/// lại việc CSKH đã làm.
class CustodyEscalation {
  const CustodyEscalation({
    required this.detectedAt,
    required this.steps,
    required this.verdict,
    required this.customerNotifiedAt,
    required this.adminNotifiedAt,
    required this.driverContactedAt,
  });

  static const callDriverMinute = 10;
  static const notifyPartiesMinute = 30;
  static const recoveryMinute = 60;

  final DateTime detectedAt;
  final List<CustodyStep> steps;
  final CustodyVerdictRecord? verdict;
  final DateTime? customerNotifiedAt;
  final DateTime? adminNotifiedAt;
  final DateTime? driverContactedAt;

  CustodyStep? get activeStep {
    for (final step in steps) {
      if (step.isActive) return step;
    }
    return null;
  }

  bool get resolvedSafe => verdict?.verdict == CustodyVerdict.safe;

  static CustodyEscalation build({
    required SupportTicket driverTicket,
    required DateTime detectedAt,
    required DateTime now,
    SupportTicket? customerTicket,
    List<CaseMessage>? driverMessages,
  }) {
    final messages = driverMessages ?? const <CaseMessage>[];
    final verdict = CustodyVerdictRecord.latest(messages);

    DateTime? driverContactedAt = driverTicket.firstResponseAt;
    DateTime? adminNotifiedAt;
    DateTime? reminded30;
    DateTime? reminded60;
    for (final message in messages) {
      if (message.isSystem && message.isInternal) {
        final body = message.body.trim();
        if (body.startsWith(CustodyStrings.reminder30Marker)) {
          reminded30 ??= message.createdAt;
        } else if (body.startsWith(CustodyStrings.reminder60Marker)) {
          reminded60 ??= message.createdAt;
        }
      }
      final staff =
          message.senderRole == 'support' || message.senderRole == 'admin';
      if (!staff || message.isSystem) continue;
      final body = message.body.trim();
      if (body.startsWith(CustodyStrings.adminMarker)) {
        adminNotifiedAt ??= message.createdAt;
        continue;
      }
      if (body.startsWith(CustodyStrings.verdictMarker)) continue;
      if (driverContactedAt == null ||
          message.createdAt.isBefore(driverContactedAt)) {
        driverContactedAt = message.createdAt;
      }
    }
    final customerNotifiedAt = customerTicket?.firstResponseAt;

    final callDone = driverContactedAt != null;
    final notifyDone = customerNotifiedAt != null && adminNotifiedAt != null;
    final recoveryDone =
        verdict != null && verdict.verdict != CustodyVerdict.unreachable;
    final stopped = verdict?.verdict == CustodyVerdict.safe;

    DateTime due(int minute) => detectedAt.add(Duration(minutes: minute));
    var activeAssigned = false;
    CustodyStepState stateFor(bool done, DateTime dueAt) {
      if (done) return CustodyStepState.done;
      if (stopped) return CustodyStepState.skipped;
      if (activeAssigned) return CustodyStepState.upcoming;
      activeAssigned = true;
      return now.isAfter(dueAt)
          ? CustodyStepState.overdue
          : CustodyStepState.current;
    }

    final callDue = due(callDriverMinute);
    final notifyDue = due(notifyPartiesMinute);
    final recoveryDue = due(recoveryMinute);
    final steps = <CustodyStep>[
      CustodyStep(
        kind: CustodyStepKind.detected,
        minute: 0,
        dueAt: detectedAt,
        state: CustodyStepState.done,
        result: CustodyStrings.detectedResult,
      ),
      CustodyStep(
        kind: CustodyStepKind.callDriver,
        minute: callDriverMinute,
        dueAt: callDue,
        state: stateFor(callDone, callDue),
        result: driverContactedAt == null
            ? null
            : CustodyStrings.contactedAt(driverContactedAt),
      ),
      CustodyStep(
        kind: CustodyStepKind.notifyParties,
        minute: notifyPartiesMinute,
        dueAt: notifyDue,
        state: stateFor(notifyDone, notifyDue),
        remindedAt: reminded30,
        result: notifyDone
            ? CustodyStrings.notifiedBoth
            : customerNotifiedAt != null
            ? CustodyStrings.customerOnly
            : adminNotifiedAt != null
            ? CustodyStrings.adminOnly
            : null,
      ),
      CustodyStep(
        kind: CustodyStepKind.recovery,
        minute: recoveryMinute,
        dueAt: recoveryDue,
        state: stateFor(recoveryDone, recoveryDue),
        remindedAt: reminded60,
        result: recoveryDone ? verdict.verdict.label : null,
      ),
    ];

    return CustodyEscalation(
      detectedAt: detectedAt,
      steps: List.unmodifiable(steps),
      verdict: verdict,
      customerNotifiedAt: customerNotifiedAt,
      adminNotifiedAt: adminNotifiedAt,
      driverContactedAt: driverContactedAt,
    );
  }
}
