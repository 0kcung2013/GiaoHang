import 'dart:async';

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart' show SupportIssue;
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support_monitoring/constants/custody_strings.dart';
import '../../support_monitoring/models/custody_escalation.dart';
import '../../support_monitoring/models/monitoring_order_case.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../../support_orders/data/support_order_repository.dart';
import '../data/support_ticket_repository.dart';
import '../data/support_order_context_repository.dart';
import '../data/support_completion_repository.dart';
import '../models/support_completion_context.dart';
import '../models/support_ticket.dart';
import '../widgets/support_ticket_actions.dart';
import '../widgets/support_ticket_workspace.dart';
import '../widgets/support_work_case_header.dart';
import '../widgets/support_work_theme.dart';
import '../utils/support_ticket_ui.dart';
import '../widgets/support_live_conversation.dart';
import '../widgets/support_ticket_chat_sidebar.dart';
import '../widgets/support_ticket_detail_content.dart';
import '../widgets/support_work_order_lookup.dart';
import '../widgets/support_monitoring_overview.dart';
import '../widgets/support_monitoring_journey_button.dart';
import '../constants/support_monitoring_strings.dart';
import '../constants/support_ticket_strings.dart';
import 'support_simulated_call_dialog.dart';
import 'support_ticket_operation_dialogs.dart';

class SupportTicketDetailDialog extends StatefulWidget {
  const SupportTicketDetailDialog({
    required this.ticket,
    required this.currentUserId,
    required this.isAdmin,
    required this.repository,
    this.completionRepository,
    this.orderLookup,
    this.embedded = false,
    this.workQueue = false,
    this.defaultShowContext = false,
    this.desktopSplitBreakpoint = 760.0,
    this.onOpenJourneyReplay,
    this.onSelectLinkedTicket,
    this.monitoringTimeline,
    this.channelSwitcher,
    this.titleOverride,
    this.headerExtraBadges = const [],
    this.onChanged,
    this.onClose,
    super.key,
  });

  final SupportTicket ticket;
  final String currentUserId;
  final bool isAdmin;
  final SupportTicketRepository repository;
  final SupportCompletionRepository? completionRepository;
  final SupportWorkOrderSearch? orderLookup;
  final bool embedded;
  final bool workQueue;
  final bool defaultShowContext;
  final double desktopSplitBreakpoint;
  final ValueChanged<String>? onOpenJourneyReplay;
  final ValueChanged<String>? onSelectLinkedTicket;
  final Widget? monitoringTimeline;
  final Widget? channelSwitcher;
  final String? titleOverride;
  final List<Widget> headerExtraBadges;
  final VoidCallback? onChanged;
  final VoidCallback? onClose;

  @override
  State<SupportTicketDetailDialog> createState() =>
      _SupportTicketDetailDialogState();
}

class _SupportTicketDetailDialogState extends State<SupportTicketDetailDialog> {
  List<CaseMessage>? _messages;
  StreamSubscription<List<CaseMessage>>? _messageSubscription;
  bool _busy = false;
  bool _retrying = false;
  String? _error;
  late SupportTicket _ticket;
  StreamSubscription<void>? _ticketSubscription;
  int _revision = 0;
  int _messageRevision = 0;
  late bool _showDesktopContext = widget.defaultShowContext;
  bool _showCompactContext = false;
  bool _manualMonitoringHandling = false;
  final _conversationKey = GlobalKey();
  final _contextScrollController = ScrollController();
  late final _lookupRepository =
      widget.workQueue && widget.repository is SupabaseSupportTicketRepository
      ? SupabaseSupportOrderRepository(Supabase.instance.client)
      : null;
  SupportCompletionContext? _completion;
  bool _checkingCompletion = false;
  String? _completionError;
  String? _messageError;
  int _completionRevision = 0;
  late final SupportCompletionRepository? _completionRepository =
      widget.completionRepository ??
      (widget.repository is SupabaseSupportTicketRepository
          ? SupabaseSupportCompletionRepository(Supabase.instance.client)
          : null);

  bool get _assignedToMe => _ticket.assignedTo == widget.currentUserId;

  bool get _canClaimOnReply =>
      widget.workQueue &&
      _ticket.status == SupportTicketStatus.open &&
      _ticket.assignedTo == null &&
      widget.repository is SupportTicketCommandRepository &&
      widget.repository is SupportTicketConversationRepository;

  bool get _automaticMonitoring =>
      _ticket.isAutomaticMonitoringNotice &&
      !_manualMonitoringHandling &&
      !(_messages?.any((message) => !message.isSystem) ?? false);

  @override
  void initState() {
    super.initState();
    _ticket = widget.ticket;
    _subscribeToTicket();
    _subscribeToMessages();
    unawaited(_loadMessages());
    unawaited(_checkCompletion());
  }

  void _subscribeToTicket() {
    final repository = widget.repository;
    if (repository is SupportTicketDetailRepository) {
      _ticketSubscription = (repository as SupportTicketDetailRepository)
          .watchTicket(_ticket.id)
          .listen(
            (_) => unawaited(_refreshTicket()),
            onError: (_) {
              if (mounted) {
                setState(() => _error = 'Mất kết nối hồ sơ. Hãy tải lại.');
              }
            },
          );
    }
  }

  Future<void> _retry() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      await _messageSubscription?.cancel();
      await _ticketSubscription?.cancel();
      if (!mounted) return;
      _subscribeToTicket();
      _subscribeToMessages();
      await Future.wait([_refreshTicket(), _loadMessages()]);
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  Future<bool> _checkCompletion() async {
    final repository = _completionRepository;
    if (repository == null) return true;
    final revision = ++_completionRevision;
    setState(() {
      _checkingCompletion = true;
      _completionError = null;
    });
    try {
      final result = await repository.fetchCompletionContext(_ticket);
      if (!mounted || revision != _completionRevision) return false;
      setState(() => _completion = result);
      return result.blockers.isEmpty;
    } catch (_) {
      if (mounted && revision == _completionRevision) {
        setState(
          () => _completionError =
              'Chưa kiểm tra được điều kiện kết thúc. Hãy thử lại.',
        );
      }
      return false;
    } finally {
      if (mounted && revision == _completionRevision) {
        setState(() => _checkingCompletion = false);
      }
    }
  }

  @override
  void dispose() {
    _contextScrollController.dispose();
    unawaited(_messageSubscription?.cancel());
    unawaited(_ticketSubscription?.cancel());
    super.dispose();
  }

  Future<void> _refreshTicket() async {
    final revision = ++_revision;
    try {
      final repository = widget.repository;
      final ticket = repository is SupportTicketDetailRepository
          ? await (repository as SupportTicketDetailRepository).fetchTicket(
              _ticket.id,
            )
          : (await repository.fetchTickets()).firstWhere(
              (item) => item.id == _ticket.id,
            );
      if (mounted && revision == _revision) {
        setState(() {
          _ticket = ticket;
          _error = null;
        });
        await _checkCompletion();
      }
    } catch (_) {
      if (mounted && revision == _revision) {
        setState(
          () => _error =
              'Chưa đồng bộ được hồ sơ. Hãy tải lại trước khi tiếp tục.',
        );
      }
    }
  }

  void _subscribeToMessages() {
    final repository = widget.repository;
    if (repository is! SupportTicketConversationRepository) return;
    final conversations = repository as SupportTicketConversationRepository;
    _messageSubscription = conversations
        .watchMessages(widget.ticket.id)
        .listen(
          (messages) {
            ++_messageRevision;
            if (mounted) {
              setState(() {
                _messages = messages;
                _messageError = null;
              });
            }
          },
          onError: (_) {
            if (mounted) {
              setState(
                () =>
                    _messageError = 'Mất kết nối hội thoại. Vui lòng thử lại.',
              );
            }
          },
        );
  }

  Future<void> _loadMessages() async {
    final repository = widget.repository;
    if (repository is! SupportTicketConversationRepository) {
      if (mounted) setState(() => _messages = const []);
      return;
    }
    final conversations = repository as SupportTicketConversationRepository;
    final revision = ++_messageRevision;
    try {
      final messages = await conversations.fetchMessages(widget.ticket.id);
      if (mounted && revision == _messageRevision) {
        setState(() {
          _messages = messages;
        });
      }
    } catch (_) {
      if (mounted && revision == _messageRevision) {
        setState(() => _messageError = 'Không tải được lịch sử hội thoại.');
      }
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      await _refreshTicket();
      if (mounted) widget.onChanged?.call();
    } on PostgrestException catch (error) {
      if (widget.workQueue && mounted) {
        await _refreshTicket();
        if (mounted) widget.onChanged?.call();
      }
      if (mounted) {
        setState(
          () => _error = switch (error.message) {
            'Support ticket is not open' =>
              'Hồ sơ đã đổi trạng thái. Hãy kiểm tra lại thông tin.',
            'Support ticket is assigned to another staff member' =>
              'Hồ sơ đã được nhân viên khác tiếp nhận.',
            _ => error.message,
          },
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Không thể cập nhật hồ sơ.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _accept() async {
    final repository = widget.repository;
    if (repository is! SupportTicketCommandRepository) return;
    await _run(
      () => (repository as SupportTicketCommandRepository).acceptTicket(
        widget.ticket.id,
      ),
    );
  }

  Future<void> _takeOver() async {
    final repository = widget.repository;
    if (repository is! SupportTicketCommandRepository) return;
    await _run(
      () => (repository as SupportTicketCommandRepository).takeOverTicket(
        widget.ticket.id,
      ),
    );
  }

  Future<void> _transition(
    SupportTicketStatus status,
    BuildContext dialogContext,
  ) async {
    if (_ticket.status.isClosed) return;
    final repository = widget.repository;
    if (repository is! SupportTicketCommandRepository) return;
    String? resolution;
    if (status.isClosed) {
      if (_custodyVerdictMissing) {
        setState(() => _error = CustodyStrings.closeBlocked);
        return;
      }
      if (!await _checkCompletion() || !mounted) {
        if (mounted) {
          setState(() {
            _showDesktopContext = true;
            _showCompactContext = true;
          });
        }
        return;
      }
      if (!dialogContext.mounted) return;
      resolution = await showSupportResolutionDialog(dialogContext);
      if (resolution == null || !mounted || _ticket.status.isClosed) return;
    }
    await _run(
      () => (repository as SupportTicketCommandRepository).transitionTicket(
        widget.ticket.id,
        status,
        resolution: resolution,
      ),
    );
  }

  /// Kênh Tài xế của vụ mất GPS khi giữ hàng chỉ đóng khi đã có kết luận
  /// "Hàng an toàn" hoặc "Nghi chiếm giữ" trong ghi chú nội bộ.
  bool get _custodyVerdictMissing {
    final ticket = _ticket;
    if (!ticket.isMonitoring || !ticket.isDriverRequester) return false;
    if (MonitoringOrderCase.classifyTicket(ticket) !=
        MonitoringEventKind.lostGpsCustody) {
      return false;
    }
    final record = CustodyVerdictRecord.latest(_messages);
    return record == null || !record.verdict.allowsClosing;
  }

  Future<void> _sendMessage(
    String body,
    CaseMessageVisibility visibility,
  ) async {
    final repository = widget.repository;
    if (repository is! SupportTicketConversationRepository || _busy) {
      throw StateError('Reply is unavailable');
    }
    final conversations = repository as SupportTicketConversationRepository;
    final ticketId = widget.ticket.id;
    final claim =
        _canClaimOnReply && visibility == CaseMessageVisibility.public;
    if (!claim && (!_assignedToMe || _ticket.status.isClosed)) {
      throw StateError('Reply is unavailable');
    }
    if (claim) setState(() => _busy = true);
    try {
      if (claim) {
        await (repository as SupportTicketCommandRepository).acceptTicket(
          ticketId,
        );
      }
      await conversations.postMessage(ticketId, body, visibility: visibility);
      if (mounted) await _loadMessages();
    } finally {
      if (mounted) {
        // Receiving and sending are separate commands. Refresh even when
        // sending fails so a retry uses the ownership already acquired.
        if (widget.workQueue && visibility == CaseMessageVisibility.public) {
          await _refreshTicket();
        }
        if (mounted) {
          if (claim) setState(() => _busy = false);
          widget.onChanged?.call();
        }
      }
    }
  }

  List<CaseMessage>? get _chatMessages {
    final messages = _messages;
    if (!widget.workQueue ||
        messages == null ||
        messages.isNotEmpty ||
        _ticket.message.trim().isEmpty) {
      return messages;
    }
    return [
      CaseMessage(
        id: 'initial-${_ticket.id}',
        caseId: _ticket.id,
        senderId: _ticket.requesterId,
        senderRole: _ticket.requesterRole,
        senderName: _ticket.requesterName,
        visibility: CaseMessageVisibility.public,
        body: _ticket.message,
        createdAt: _ticket.createdAt,
      ),
    ];
  }

  Future<void> _convertToRisk(BuildContext dialogContext) async {
    final repository = widget.repository;
    if (repository is! SupportTicketRiskRepository) return;
    final draft = await showSupportRiskConversionDialog(
      dialogContext,
      initialTitle: widget.ticket.subject,
      initialDescription: CaseMessageContent.decode(widget.ticket.message).text,
      needsComponent: widget.ticket.orderId == null,
    );
    if (draft == null || !mounted) return;
    await _run(
      () => (repository as SupportTicketRiskRepository).convertToRisk(
        widget.ticket.id,
        category: draft.category.databaseValue,
        severity: draft.severity.name,
        title: draft.title,
        description: draft.description,
        component: draft.component,
      ),
    );
  }

  void _openSimulatedCall(SupportCallTarget target) {
    final canSave =
        _assignedToMe &&
        !_ticket.status.isClosed &&
        widget.repository is SupportTicketConversationRepository;
    unawaited(
      showSupportSimulatedCallDialog(
        context,
        target: target,
        canSaveInternalNote: canSave,
        onSaveInternalNote: canSave
            ? (note) => _sendMessage(note, CaseMessageVisibility.internal)
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ticket = _ticket;
    final automatic = _automaticMonitoring;
    final claimOnReply = _canClaimOnReply;
    final repository = widget.repository;
    final orderContextRepository = repository is SupportOrderContextRepository
        ? repository as SupportOrderContextRepository
        : null;
    void forceShowContext() {
      FocusScope.of(context).unfocus();
      setState(() {
        _showDesktopContext = true;
        _showCompactContext = true;
      });
    }

    Widget buildActions(BuildContext dialogContext) => SupportTicketActions(
      ticket: ticket,
      workQueue: widget.workQueue,
      assignedToMe: _assignedToMe,
      isAdmin: widget.isAdmin,
      busy: _busy || _checkingCompletion,
      completionBlocked:
          _completionError != null ||
          (_completion?.blockers.isNotEmpty ?? false),
      onShowContext: () {
        forceShowContext();
        if (_contextScrollController.hasClients) {
          _contextScrollController.jumpTo(0);
        }
      },
      onAccept: _accept,
      onTakeOver: _takeOver,
      onTransition: (status) => _transition(status, dialogContext),
      onConvert: widget.repository is SupportTicketRiskRepository
          ? () => _convertToRisk(dialogContext)
          : null,
      onRefresh: _busy || _retrying ? null : _retry,
      onClose:
          widget.onClose ??
          () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              context.go('/support-home');
            }
          },
    );
    final screen = MediaQuery.sizeOf(context);
    final darkHud =
        widget.workQueue || Theme.of(context).brightness == Brightness.dark;
    final content = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: widget.embedded ? double.infinity : 980,
        maxHeight: widget.embedded
            ? double.infinity
            : screen.height - AppSpacing.xl3,
      ),
      child: Material(
        color: widget.workQueue
            ? Colors.transparent
            : darkHud
            ? ReviewHudColors.bgBase
            : AppColors.bgCard,
        borderRadius: widget.embedded ? BorderRadius.zero : AppRadius.xl,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final splitDesktop =
                widget.workQueue &&
                constraints.maxWidth >= widget.desktopSplitBreakpoint * scale;
            final contextVisible = splitDesktop
                ? _showDesktopContext
                : _showCompactContext;
            void setContextVisible(bool value) {
              FocusScope.of(context).unfocus();
              setState(() {
                if (splitDesktop) {
                  _showDesktopContext = value;
                } else {
                  _showCompactContext = value;
                }
              });
            }

            return SupportTicketWorkspace(
              workQueue: widget.workQueue,
              desktopSplitBreakpoint: widget.desktopSplitBreakpoint,
              hideChatColumn: widget.workQueue && automatic,
              chatHeaderExtra: widget.workQueue && !automatic
                  ? widget.channelSwitcher
                  : null,
              header: widget.workQueue
                  ? SupportWorkCaseHeader(
                      ticket: ticket,
                      showContext: contextVisible,
                      showContextToggle: !automatic,
                      titleOverride: widget.titleOverride,
                      extraBadges: widget.headerExtraBadges,
                      onToggleContext: () => setContextVisible(!contextVisible),
                      onSimulatedCall: !automatic
                          ? () => _openSimulatedCall(
                              SupportCallTarget(
                                name:
                                    ticket.requesterName?.trim().isNotEmpty ==
                                        true
                                    ? ticket.requesterName!.trim()
                                    : SupportTicketUi.requesterRoleLabel(
                                        ticket.requesterRole,
                                      ),
                                phone:
                                    ticket.requesterPhone?.trim().isNotEmpty ==
                                        true
                                    ? ticket.requesterPhone!.trim()
                                    : 'Chưa có SĐT',
                                roleLabel: SupportTicketUi.requesterRoleLabel(
                                  ticket.requesterRole,
                                ),
                                isDriver: ticket.isDriverRequester,
                                orderCode: ticket.trackingCode,
                              ),
                            )
                          : null,
                      actions: automatic
                          ? const SizedBox.shrink()
                          : buildActions(context),
                    )
                  : SupportTicketDetailHeader(
                      ticket: ticket,
                      onRefresh: _busy || _retrying ? null : _retry,
                      onClose: widget.onClose,
                    ),
              alerts: [
                if (_retrying)
                  LinearProgressIndicator(
                    color: darkHud ? ReviewHudColors.cyan : AppColors.accent,
                  ),
                if (_error != null) _ErrorBanner(message: _error!),
                if (_messageError != null)
                  _ErrorBanner(message: _messageError!),
                if (ticket.isMonitoring && !automatic)
                  SupportMonitoringOverview(
                    ticket: ticket,
                    automatic: false,
                    messages: _messages,
                  ),
              ],
              showContext: contextVisible,
              onContextChanged: setContextVisible,
              chat: automatic
                  ? SupportAutomaticMonitoringLog(
                      ticket: ticket,
                      messages: _messages,
                    )
                  : SupportLiveConversation(
                      key: _conversationKey,
                      replyTemplate: SupportIssue.fromSubject(
                        ticket.subject,
                      ).replyTemplate(forDriver: ticket.isDriverRequester),
                      messages: _chatMessages,
                      currentUserId: widget.currentUserId,
                      workQueue: widget.workQueue,
                      monitoring: ticket.isMonitoring,
                      claimOnReply: claimOnReply,
                      busy: widget.workQueue && _busy,
                      canReply:
                          claimOnReply ||
                          (_assignedToMe && !ticket.status.isClosed),
                      recipientLabel:
                          '${SupportTicketUi.requesterRoleLabel(ticket.requesterRole)} — ${ticket.requesterName ?? SupportTicketUi.shortId(ticket.requesterId)}',
                      lockedMessage: ticket.status.isClosed
                          ? SupportTicketStrings.caseClosed
                          : widget.workQueue && ticket.assignedTo != null
                          ? SupportTicketStrings.assigned
                          : 'Nhận xử lý hồ sơ để bắt đầu phản hồi',
                      onSend: _sendMessage,
                    ),
              contextPanel: SupportTicketChatSidebar(
                ticket: ticket,
                workQueue: widget.workQueue,
                automaticMonitoring: automatic,
                scrollController: _contextScrollController,
                completion: _completion,
                completionLoading: _checkingCompletion,
                completionError: _completionError,
                onCheckCompletion: _completionRepository == null
                    ? null
                    : _checkCompletion,
                onOrderChanged: (_) => unawaited(_checkCompletion()),
                onOpenJourneyReplay: widget.onOpenJourneyReplay,
                onSelectLinkedTicket: widget.onSelectLinkedTicket,
                monitoringTimeline: widget.monitoringTimeline,
                onStartManualIntervention: () =>
                    setState(() => _manualMonitoringHandling = true),
                onSimulatedCall: _openSimulatedCall,
                canConvertToRisk:
                    widget.repository is SupportTicketRiskRepository &&
                    _assignedToMe &&
                    !ticket.status.isClosed &&
                    ticket.riskReportId == null,
                onConvertToRisk:
                    widget.repository is SupportTicketRiskRepository
                    ? () => _convertToRisk(context)
                    : null,
                showOrderContext:
                    orderContextRepository != null ||
                    repository is SupabaseSupportTicketRepository,
                orderContextRepository: orderContextRepository,
                orderLookup:
                    widget.orderLookup ?? _lookupRepository?.findByTrackingCode,
              ),
              actions: automatic
                  ? Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: darkHud
                            ? ReviewHudColors.surfaceStrong
                            : AppColors.bgCard,
                        border: Border(
                          top: BorderSide(
                            color: darkHud
                                ? ReviewHudColors.border
                                : AppColors.border,
                          ),
                        ),
                      ),
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          TextButton(
                            key: const Key('start-monitoring-intervention'),
                            style: TextButton.styleFrom(
                              foregroundColor: darkHud
                                  ? ReviewHudColors.textSecondary
                                  : AppColors.textSecondary,
                              minimumSize: const Size(48, 52),
                              textStyle: AppTextStyles.labelMedium,
                            ),
                            onPressed: () => setState(
                              () => _manualMonitoringHandling = true,
                            ),
                            child: const Text(
                              SupportMonitoringStrings.startHandling,
                            ),
                          ),
                          if (ticket.orderId != null)
                            SupportMonitoringJourneyButton(ticket: ticket),
                          if (ticket.orderId != null)
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: darkHud
                                    ? ReviewHudColors.cyan
                                    : AppColors.accent,
                                foregroundColor: darkHud
                                    ? const Color(0xFF03101E)
                                    : AppColors.textOnAccent,
                                minimumSize: const Size(48, 52),
                                textStyle: AppTextStyles.labelLarge,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: AppRadius.md,
                                ),
                              ),
                              onPressed: () {
                                forceShowContext();
                                WidgetsBinding.instance.addPostFrameCallback((
                                  _,
                                ) {
                                  if (mounted &&
                                      _contextScrollController.hasClients) {
                                    _contextScrollController.animateTo(
                                      _contextScrollController
                                          .position
                                          .maxScrollExtent,
                                      duration: AppDuration.normal,
                                      curve: AppCurve.standard,
                                    );
                                  }
                                });
                              },
                              icon: const Icon(Icons.inventory_2_outlined),
                              label: const Text(
                                SupportMonitoringStrings.openOrder,
                              ),
                            ),
                        ],
                      ),
                    )
                  : widget.workQueue
                  ? const SizedBox.shrink()
                  : buildActions(context),
            );
          },
        ),
      ),
    );
    final view = widget.embedded
        ? content
        : Dialog(
            insetPadding: const EdgeInsets.all(AppSpacing.lg),
            backgroundColor: Colors.transparent,
            child: content,
          );
    final theme = Theme.of(context);
    return widget.workQueue
        ? Theme(data: supportWorkThemeData(theme), child: view)
        : view;
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.xl,
      vertical: AppSpacing.sm,
    ),
    color: AppColors.error.withValues(alpha: 0.08),
    child: Row(
      children: [
        const Icon(
          Icons.error_outline_rounded,
          size: 17,
          color: AppColors.error,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            message,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
          ),
        ),
      ],
    ),
  );
}
