import 'dart:async';

import 'package:flutter/material.dart';
import '../../goods_recovery/goods_recovery_entries.dart';
import 'package:go_router/go_router.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart' show ReturnApprovalDraft;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/risk_report_strings.dart';
import '../data/risk_report_repository.dart';
import '../../returns/data/support_order_return_repository.dart';
import '../../support/widgets/support_work_theme.dart';
import '../models/risk_message_evidence.dart';
import '../models/risk_report.dart';
import '../models/risk_report_policy.dart';
import '../widgets/risk_report_actions.dart';
import '../widgets/risk_report_detail_body.dart';
import '../widgets/risk_report_detail_content.dart';

class RiskReportDetailDialog extends StatefulWidget {
  const RiskReportDetailDialog({
    required this.report,
    required this.currentUserId,
    required this.isAdmin,
    required this.repository,
    this.embedded = false,
    this.compactWorkspace = false,
    this.sample = false,
    this.onClose,
    this.onChanged,
    super.key,
  });

  final RiskReport report;
  final String currentUserId;
  final bool isAdmin;
  final RiskReportRepository repository;
  final bool embedded;
  final bool compactWorkspace;
  final bool sample;
  final VoidCallback? onClose;
  final VoidCallback? onChanged;

  @override
  State<RiskReportDetailDialog> createState() => _RiskReportDetailDialogState();
}

class _RiskReportDetailDialogState extends State<RiskReportDetailDialog> {
  List<RiskReportEvent>? _events;
  List<RiskOrderMessage>? _orderMessages;
  List<RiskMessageEvidence>? _messageEvidence;
  List<RiskReportAttachmentView>? _attachments;
  List<CaseMessage>? _caseMessages;
  RiskIntervention? _intervention;
  List<RiskReportNote> _notes = const [];
  String? _error;
  bool _submitting = false;
  bool _attachingEvidence = false;
  bool _acceptedInline = false;
  late RiskReport _report;
  StreamSubscription<void>? _reportSubscription;
  StreamSubscription<List<CaseMessage>>? _conversationSubscription;
  int _revision = 0;
  int _messageRevision = 0;

  bool get _canClaimOnReply =>
      !widget.isAdmin &&
      !_report.isSystemIncident &&
      _report.assignedTo == null &&
      _report.status == RiskStatus.open &&
      (_report.reporterRole == RiskReporterRole.driver ||
          _report.reporterRole == RiskReporterRole.customer) &&
      widget.repository is RiskCaseConversationRepository;

  @override
  void initState() {
    super.initState();
    _report = widget.report;
    final repository = widget.repository;
    if (repository is RiskReportDetailRepository) {
      final details = repository as RiskReportDetailRepository;
      _reportSubscription = details
          .watchReport(_report.id)
          .listen(
            (_) => unawaited(_refreshReport()),
            onError: (_) {
              if (mounted) {
                setState(() => _error = 'Mất kết nối hồ sơ. Hãy tải lại.');
              }
            },
          );
      _conversationSubscription = details
          .watchCaseMessages(_report.id)
          .listen(
            (messages) {
              if (mounted) {
                _messageRevision++;
                setState(() => _caseMessages = messages);
              }
            },
            onError: (_) {
              if (mounted) {
                setState(() => _error = 'Mất kết nối hội thoại. Hãy tải lại.');
              }
            },
          );
    }
    _loadEvents();
    _loadMessageEvidence();
    _loadAttachments();
    _loadIntervention();
    _loadNotes();
    _loadCaseMessages();
  }

  @override
  void dispose() {
    unawaited(_reportSubscription?.cancel());
    unawaited(_conversationSubscription?.cancel());
    super.dispose();
  }

  Future<void> _refreshReport() async {
    final revision = ++_revision;
    try {
      final repository = widget.repository;
      final report = repository is RiskReportDetailRepository
          ? await (repository as RiskReportDetailRepository).fetchReport(
              _report.id,
            )
          : (await repository.fetchReports()).firstWhere(
              (item) => item.id == _report.id,
            );
      if (!mounted || revision != _revision) return;
      setState(() {
        _report = report;
        _error = null;
      });
      await _loadIntervention();
      await _loadEvents();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Chưa đồng bộ được hồ sơ. Hãy tải lại.');
      }
    }
  }

  Future<void> _loadCaseMessages() async {
    final revision = ++_messageRevision;
    final repository = widget.repository;
    if (repository is! RiskCaseConversationRepository) {
      if (mounted) setState(() => _caseMessages = const []);
      return;
    }
    final conversations = repository as RiskCaseConversationRepository;
    try {
      final messages = await conversations.fetchCaseMessages(widget.report.id);
      if (mounted && revision == _messageRevision) {
        setState(() => _caseMessages = messages);
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Không tải được trao đổi hồ sơ.');
    }
  }

  Future<void> _loadNotes() async {
    if (!widget.isAdmin) return;
    final repository = widget.repository;
    if (repository is! RiskInterventionCommandRepository) return;
    final commands = repository as RiskInterventionCommandRepository;
    try {
      final notes = await commands.fetchNotes(widget.report.id);
      if (mounted) setState(() => _notes = notes);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không tải được ghi chú nội bộ.');
    }
  }

  Future<void> _loadIntervention() async {
    final repository = widget.repository;
    if (repository is! RiskInterventionCommandRepository) return;
    final commands = repository as RiskInterventionCommandRepository;
    try {
      final intervention = await commands.fetchIntervention(widget.report.id);
      if (mounted) setState(() => _intervention = intervention);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không tải được trạng thái can thiệp.');
      }
    }
  }

  Future<void> _loadAttachments() async {
    final repository = widget.repository;
    if (repository is! RiskReportAttachmentRepository) {
      setState(() => _attachments = const []);
      return;
    }
    try {
      final attachmentRepository = repository as RiskReportAttachmentRepository;
      final attachments = await attachmentRepository.fetchAttachments(
        widget.report.id,
      );
      if (mounted) setState(() => _attachments = attachments);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không tải được ảnh và vị trí bằng chứng.');
      }
    }
  }

  Future<void> _loadEvents() async {
    try {
      final events = await widget.repository.fetchEvents(widget.report.id);
      if (mounted) setState(() => _events = events);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không tải được lịch sử xử lý.');
    }
  }

  Future<void> _loadMessageEvidence() async {
    try {
      final results = await Future.wait([
        widget.report.isSystemIncident
            ? Future.value(<RiskOrderMessage>[])
            : widget.repository.fetchOrderMessages(widget.report.orderId),
        widget.repository.fetchMessageEvidence(widget.report.id),
      ]);
      if (!mounted) return;
      setState(() {
        _orderMessages = results[0] as List<RiskOrderMessage>;
        _messageEvidence = results[1] as List<RiskMessageEvidence>;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không tải được tin nhắn bằng chứng.');
      }
    }
  }

  Future<void> _attachMessageEvidence(List<String> messageIds) async {
    setState(() => _attachingEvidence = true);
    try {
      final evidence = await widget.repository.attachMessageEvidence(
        widget.report.id,
        messageIds,
      );
      if (mounted) setState(() => _messageEvidence = evidence);
    } on PostgrestException catch (error) {
      await _loadIntervention();
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không thể gắn tin nhắn.');
    } finally {
      if (mounted) setState(() => _attachingEvidence = false);
    }
  }

  Future<void> _takeOver() async {
    final repository = widget.repository;
    if (repository is! RiskOwnershipCommandRepository) return;
    final ownership = repository as RiskOwnershipCommandRepository;
    setState(() => _submitting = true);
    try {
      await ownership.takeOverReport(widget.report.id);
      await _refreshReport();
      if (mounted) widget.onChanged?.call();
    } on PostgrestException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _sendCaseMessage(
    String body,
    CaseMessageVisibility visibility,
  ) async {
    final repository = widget.repository;
    final claim =
        _canClaimOnReply && visibility == CaseMessageVisibility.public;
    if (repository is! RiskCaseConversationRepository ||
        _submitting ||
        (!claim &&
            (_report.assignedTo != widget.currentUserId ||
                _report.status.isClosed))) {
      throw StateError('Reply is unavailable');
    }
    final conversations = repository as RiskCaseConversationRepository;
    setState(() => _submitting = true);
    try {
      if (claim) await _acceptReportIfNeeded();
      await conversations.postCaseMessage(
        widget.report.id,
        body,
        visibility: visibility,
      );
      if (mounted) {
        await _loadCaseMessages();
        if (!claim) await _loadEvents();
      }
    } finally {
      if (mounted && claim) {
        // The claim succeeds independently of posting the reply.
        await _refreshReport();
        if (mounted) widget.onChanged?.call();
      }
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _changeStatus(
    RiskStatus status, {
    bool acceptIfNeeded = false,
  }) async {
    String? resolution;
    if (RiskReportPolicy.requiresResolution(status)) {
      resolution = await showRiskResolutionDialog(context, status);
      if (resolution == null || !mounted) return;
    }

    setState(() => _submitting = true);
    try {
      if (acceptIfNeeded) await _acceptReportIfNeeded();
      if (!(acceptIfNeeded && status == RiskStatus.investigating)) {
        await widget.repository.changeStatus(
          widget.report.id,
          status,
          resolution: resolution,
        );
      }
      await _refreshReport();
      if (mounted) widget.onChanged?.call();
    } on PostgrestException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không thể cập nhật trạng thái.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _runIntervention(
    Future<void> Function(RiskInterventionCommandRepository commands) action, {
    bool closeAfter = true,
    bool acceptIfNeeded = false,
  }) async {
    final repository = widget.repository;
    if (repository is! RiskInterventionCommandRepository) return;
    final commands = repository as RiskInterventionCommandRepository;
    setState(() => _submitting = true);
    try {
      if (acceptIfNeeded) await _acceptReportIfNeeded();
      await action(commands);
      if (!mounted) return;
      if (closeAfter) {
        await _refreshReport();
        if (mounted) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            const SnackBar(content: Text(RiskReportStrings.orderActionSaved)),
          );
        }
      } else {
        await _loadIntervention();
      }
      if (mounted) widget.onChanged?.call();
    } on PostgrestException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không thể cập nhật can thiệp đơn.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _acceptReportIfNeeded() async {
    final report = _report;
    if (_acceptedInline ||
        report.assignedTo != null ||
        report.status != RiskStatus.open) {
      return;
    }
    final repository = widget.repository;
    if (repository is RiskInterventionCommandRepository) {
      final commands = repository as RiskInterventionCommandRepository;
      await commands.acceptReport(report.id);
    } else {
      await repository.assignToMe(report.id);
    }
    _acceptedInline = true;
  }

  Future<void> _approveReturn(ReturnApprovalDraft draft) async {
    setState(() => _submitting = true);
    try {
      await _acceptReportIfNeeded();
      await SupportOrderReturnRepository(
        Supabase.instance.client,
      ).approve(draft);
      if (!mounted) return;
      await _refreshReport();
      if (mounted) widget.onChanged?.call();
    } on PostgrestException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Không thể phê duyệt hoàn đơn.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    final transitions = RiskReportPolicy.allowedTransitions(
      status: report.status,
      severity: report.severity,
      isAdmin: widget.isAdmin,
      interventionState: _intervention?.state,
    );
    final statusLocked =
        _intervention?.state == RiskInterventionState.returnRequired ||
        _intervention?.state == RiskInterventionState.handoffRequired;
    final unassignedOpen =
        report.assignedTo == null && report.status == RiskStatus.open;
    final actsAsOwner = report.assignedTo == widget.currentUserId;
    final claimOnReply = _canClaimOnReply;
    final canReply =
        widget.repository is RiskCaseConversationRepository &&
        (claimOnReply || (actsAsOwner && !report.status.isClosed));
    final hasPublicConversation =
        report.reporterRole == RiskReporterRole.customer ||
        report.reporterRole == RiskReporterRole.driver;
    final guideToBody =
        !widget.isAdmin &&
        ((canReply && hasPublicConversation) ||
            ((unassignedOpen || actsAsOwner) &&
                RiskReportPolicy.hasPendingOrderWork(
                  report,
                  _intervention?.state,
                )));
    final screen = MediaQuery.sizeOf(context);
    final isDark = isSupportWorkSurface(context);

    final content = Material(
      color: isDark
          ? SupportWorkColors.bgPage
          : widget.compactWorkspace
          ? SoftMinimalismColors.background
          : widget.isAdmin
          ? AppColors.bgWarm
          : AppColors.bgLight,
      borderRadius: widget.embedded ? BorderRadius.zero : AppRadius.xl,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          RiskReportDetailHeader(
            report: report,
            onRefresh: () async {
              await _refreshReport();
              await _loadCaseMessages();
            },
            onClose: widget.sample
                ? null
                : widget.onClose ??
                      () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.pop(context);
                        } else {
                          context.go('/support-risk');
                        }
                      },
          ),
          if (!widget.sample &&
              report.orderId.isNotEmpty &&
              !report.isSystemIncident &&
              widget.repository is SupabaseRiskReportRepository)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.xs,
                AppSpacing.xl,
                AppSpacing.xs,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: GoodsRecoveryEntry(
                  key: ValueKey(report.orderId),
                  orderId: report.orderId,
                ),
              ),
            ),
          if (_error != null)
            Semantics(
              liveRegion: true,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.sm,
                ),
                color: isDark
                    ? SupportWorkColors.errorSoft
                    : AppColors.error.withValues(alpha: 0.1),
                child: Text(
                  _error!,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark ? SupportWorkColors.error : AppColors.error,
                  ),
                ),
              ),
            ),
          Expanded(
            child: RiskReportDetailBody(
              report: report,
              currentUserId: widget.currentUserId,
              intervention: _intervention,
              notes: _notes,
              attachments: _attachments,
              messageEvidence: _messageEvidence,
              availableMessages: availableRiskOrderMessages(
                messages: _orderMessages ?? const [],
                evidence: _messageEvidence ?? const [],
              ),
              evidenceLoading:
                  _messageEvidence == null || _orderMessages == null,
              attachingEvidence: _attachingEvidence,
              onAttachEvidence: _attachMessageEvidence,
              showOrderJourney: !widget.sample,
              caseMessages: _caseMessages,
              canReply: canReply,
              claimOnReply: claimOnReply,
              submitting: _submitting,
              onSendMessage: _sendCaseMessage,
              events: _events,
              onHoldBeforePickup: () => _runIntervention(
                (commands) => commands.holdBeforePickup(
                  report.id,
                  instruction:
                      'CSKH đã hủy đơn cho tài xế trước khi nhận hàng.',
                ),
                acceptIfNeeded: true,
              ),
              onDecision: (decision, instruction) => _runIntervention(
                (commands) => commands.decideOperation(
                  report.id,
                  decision,
                  instruction: instruction,
                ),
                acceptIfNeeded: true,
              ),
              onApproveReturn: widget.sample ? null : _approveReturn,
              onConfirmCustody: () => _runIntervention(
                (commands) => commands.confirmCustodyResolved(report.id),
              ),
              onResumeOrder: () => _runIntervention(
                (commands) => commands.resumeHeldOrder(report.id),
              ),
              onAddNote: (body) => _runIntervention((commands) async {
                await commands.addInternalNote(report.id, body);
                await _loadNotes();
              }, closeAfter: false),
              showOrderContext:
                  widget.repository is SupabaseRiskReportRepository,
              workbenchLayout: widget.compactWorkspace,
            ),
          ),
          RiskReportActionBar(
            status: report.status,
            assignedToMe: actsAsOwner,
            unassigned: unassignedOpen,
            submitting: _submitting,
            transitions: transitions,
            statusLocked: statusLocked,
            secondary: guideToBody,
            onAssign: () =>
                _changeStatus(RiskStatus.investigating, acceptIfNeeded: true),
            canTakeOver:
                widget.isAdmin && report.assignedTo != widget.currentUserId,
            onTakeOver: _takeOver,
            onTransition: (status) =>
                _changeStatus(status, acceptIfNeeded: unassignedOpen),
          ),
        ],
      ),
    );
    if (widget.embedded) return content;
    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 1120,
          maxHeight: screen.height - AppSpacing.xl3,
        ),
        child: content,
      ),
    );
  }
}
