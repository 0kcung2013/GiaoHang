import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:go_router/go_router.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_repository.dart';
import '../data/business_analytics.dart';
import '../dialogs/business_member_profile_dialog.dart';
import '../widgets/business_form_controls.dart';
import '../widgets/business_frame.dart';
import '../widgets/business_invite_dialog.dart';
import '../widgets/business_section_charts.dart';
import '../widgets/business_search_field.dart';
import '../widgets/business_member_row.dart';

enum BusinessMemberTab {
  active('Đang hoạt động'),
  pending(BusinessText.pendingInvites),
  declined('Đã từ chối'),
  revoked('Đã thu hồi');

  const BusinessMemberTab(this.label);
  final String label;
}

class BusinessMembersScreen extends StatefulWidget {
  const BusinessMembersScreen({
    super.key,
    required this.repository,
    required this.initialTab,
    this.period = BusinessPeriod.month,
    this.memberId,
  });
  final BusinessRepository repository;
  final BusinessMemberTab initialTab;
  final BusinessPeriod period;
  final String? memberId;

  @override
  State<BusinessMembersScreen> createState() => _BusinessMembersScreenState();
}

class _BusinessMembersScreenState extends State<BusinessMembersScreen> {
  late Future<BusinessWorkspace> _workspace = widget.repository.workspace();
  late BusinessMemberTab _tab = widget.initialTab;
  late BusinessPeriod _period = widget.period;
  late String? _memberId = widget.memberId;
  Future<List<BusinessOrderSample>>? _chart;
  final _membersList = GlobalKey();
  final _search = TextEditingController();
  String _query = '';
  final Set<String> _revoking = {};
  String? _error;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() => setState(() {
    _error = null;
    _workspace = widget.repository.workspace();
    _chart = null;
  });

  Future<void> _invite() async {
    final invited = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BusinessInviteDialog(send: widget.repository.invite),
    );
    if (!mounted || invited != true) return;
    setState(() {
      _tab = BusinessMemberTab.pending;
      _search.clear();
      _query = '';
      _memberId = null;
    });
    _reload();
  }

  void _showMembers(BusinessMemberTab tab, {bool reveal = false}) {
    setState(() {
      _tab = tab;
      _memberId = null;
    });
    if (reveal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _membersList.currentContext;
        if (mounted && target != null) Scrollable.ensureVisible(target);
      });
    }
  }

  void _viewOrders([String? actor]) => context.push(
    BusinessSection.orders.location({'period': _period.name, 'actor': ?actor}),
  );

  Future<List<BusinessOrderSample>> _samples() =>
      _chart ??= widget.repository.orderSamples(_period.range());

  Future<void> _profile(BusinessMembership member) => showDialog<void>(
    context: context,
    builder: (_) => BusinessMemberProfileDialog(
      member: member,
      repository: widget.repository,
      period: _period,
      samples: _samples,
      openOrders: member.memberId == null
          ? null
          : () => _viewOrders(member.memberId),
    ),
  );

  Future<void> _revoke(BusinessMembership member) async {
    final pending = member.status == 'pending';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(pending ? 'Hủy lời mời?' : 'Thu hồi quyền nhân viên?'),
        content: Text(
          pending
              ? member.email
              : '${member.email} sẽ mất quyền tạo đơn mới cho doanh nghiệp. Lịch sử đơn vẫn được lưu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(pending ? 'Hủy lời mời' : 'Thu hồi'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _revoking.contains(member.id)) return;
    setState(() {
      _revoking.add(member.id);
      _error = null;
    });
    try {
      await widget.repository.revoke(member.id);
      if (mounted) _reload();
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Không cập nhật được quyền. Hãy thử lại.');
      }
    } finally {
      if (mounted) setState(() => _revoking.remove(member.id));
    }
  }

  @override
  Widget build(BuildContext context) => BusinessPageBody(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessHeading(
          title: BusinessSection.people.label,
          actions: [
            BusinessPeriodMenu(
              period: _period,
              onSelect: (period) => setState(() {
                _period = period;
                _chart = null;
              }),
            ),
            IconButton(
              tooltip: BusinessText.refresh,
              onPressed: _reload,
              icon: const Icon(Icons.refresh),
            ),
            FilledButton.icon(
              onPressed: _invite,
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Mời nhân viên'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_error case final String error) BusinessLoadNote(message: error),
        FutureBuilder(
          future: _workspace,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError) return BusinessLoadNote(retry: _reload);
            final members = snapshot.data?.members ?? [];
            final shown = members.where(
              (member) =>
                  member.status == _tab.name &&
                  (_memberId == null || member.id == _memberId) &&
                  foldBusinessSearch(
                    '${member.memberName ?? ''} ${member.email}',
                  ).contains(_query),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BusinessSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 14,
                        runSpacing: 12,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final tab in BusinessMemberTab.values)
                                BusinessChoice(
                                  label: tab.label,
                                  count: members
                                      .where(
                                        (member) => member.status == tab.name,
                                      )
                                      .length,
                                  selected: _tab == tab,
                                  onPressed: () => _showMembers(tab),
                                ),
                            ],
                          ),
                          SizedBox(
                            width: 320,
                            child: BusinessSearchField(
                              key: const ValueKey('business-members-search'),
                              controller: _search,
                              label: 'Tìm tên hoặc email',
                              onChanged: (value) => setState(
                                () => _query = foldBusinessSearch(value),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_memberId != null)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton(
                            onPressed: () => _showMembers(_tab),
                            child: const Text(
                              'Xem tất cả thành viên trong mục này',
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                BusinessSurface(
                  key: _membersList,
                  child: shown.isEmpty
                      ? BusinessLoadNote(
                          message: _query.isEmpty
                              ? 'Chưa có thành viên trong mục này.'
                              : 'Không tìm thấy nhân sự trong mục này.',
                        )
                      : Column(
                          children: [
                            for (final member in shown)
                              BusinessMemberRow(
                                member: member,
                                openProfile: () => _profile(member),
                                busy: _revoking.contains(member.id),
                                openOrders: member.memberId == null
                                    ? null
                                    : () => _viewOrders(member.memberId),
                                revoke:
                                    _tab == BusinessMemberTab.active ||
                                        _tab == BusinessMemberTab.pending
                                    ? () => _revoke(member)
                                    : null,
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 14),
                BusinessChartLoad(
                  future: _samples(),
                  retry: () => setState(() => _chart = null),
                  render: (rows) => BusinessMembersCharts(
                    members: members,
                    ownerId: snapshot.data?.ownerId,
                    rows: rows,
                    viewMembers: (pending) => _showMembers(
                      pending
                          ? BusinessMemberTab.pending
                          : BusinessMemberTab.active,
                      reveal: true,
                    ),
                    viewOrders: _viewOrders,
                    viewCreator: _viewOrders,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    ),
  );
}
