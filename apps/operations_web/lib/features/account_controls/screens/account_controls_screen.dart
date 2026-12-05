import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../admin/widgets/admin_isometric_reveal.dart';
import '../../admin/widgets/admin_surface.dart';
import '../../support/widgets/support_lookup_panel.dart';
import '../../support/widgets/support_workspace_scaffold.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/account_strings.dart';
import '../controllers/account_directory_controller.dart';
import '../data/account_control_repository.dart';
import '../dialogs/account_history_dialog.dart';
import '../dialogs/customer_dossier_dialog.dart';
import '../models/staff_account.dart';
import '../widgets/account_hud.dart';
import '../widgets/account_overview_panel.dart';
import '../widgets/admin_view/admin_user_inspector.dart';
import '../widgets/admin_view/admin_users_filter_bar.dart';
import '../widgets/admin_view/admin_users_kpi_bar.dart';
import '../widgets/admin_view/admin_users_table.dart';

class AccountControlsScreen extends StatefulWidget {
  const AccountControlsScreen({
    super.key,
    this.isAdmin = false,
    this.repository,
    this.initialSearch = '',
    this.disabledOnly = false,
    this.riskReportId,
    this.ticketId,
  });
  final bool isAdmin, disabledOnly;
  final String initialSearch;
  final String? riskReportId, ticketId;
  final AccountControlRepository? repository;
  @override
  State<AccountControlsScreen> createState() => _AccountControlsScreenState();
}

class _AccountControlsScreenState extends State<AccountControlsScreen> {
  late final _repository =
      widget.repository ??
      SupabaseAccountControlRepository(Supabase.instance.client);
  late final _controller = AccountDirectoryController(
    _repository,
    search: widget.initialSearch,
    disabledOnly: widget.disabledOnly,
  );
  late final _search = TextEditingController(text: widget.initialSearch);
  StaffAccount? _selected;
  bool _adminInspectorDismissed = false;

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AccountControlsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSearch != oldWidget.initialSearch ||
        widget.disabledOnly != oldWidget.disabledOnly) {
      _search.text = widget.initialSearch;
      _selected = null;
      _controller.filter(
        query: widget.initialSearch,
        disabled: widget.disabledOnly,
      );
    }
  }

  Future<void> _open(StaffAccount account, {bool splitDesktop = false}) async {
    if (!widget.isAdmin && splitDesktop) {
      setState(() => _selected = account);
      return;
    }
    await showDialog<bool>(
      context: context,
      barrierColor: SupportLookupPanel.barrierColor,
      builder: (_) => account.role == 'customer'
          ? CustomerDossierDialog(
              account: account,
              accountRepository: _repository,
              isAdmin: widget.isAdmin,
              riskReportId: widget.riskReportId,
              ticketId: widget.ticketId,
              asPanel: !widget.isAdmin,
              darkHud: true,
            )
          : AccountHistoryDialog(
              account: account,
              repository: _repository,
              isAdmin: widget.isAdmin,
              riskReportId: widget.riskReportId,
              ticketId: widget.ticketId,
              asPanel: !widget.isAdmin,
              darkHud: true,
            ),
    );
    if (!mounted) return;
    await _controller.load();
  }

  Future<void> _reloadAndSyncSelected() async {
    await _controller.load();
    if (!mounted || _selected == null) return;
    final match = _controller.rows.where((row) => row.id == _selected!.id);
    setState(() {
      _selected = match.isNotEmpty ? match.first : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isAdmin) {
      return _buildAdminView();
    }
    return SupportWorkspaceScaffold(
      activeSection: SupportWorkspaceSection.accounts,
      body: Theme(
        data: reviewHudThemeData(Theme.of(context)),
        child: SizedBox.expand(
          child: ReviewHudBackdrop(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => _buildSupportHudBody(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSupportHudBody(BuildContext context) {
    final rows = _controller.rows;
    final customerCount = rows.where((r) => r.role == 'customer').length;
    final driverCount = rows.where((r) => r.role == 'driver').length;
    final disabledCount = rows.where((r) => r.disabled).length;

    // Giữ snapshot đang chọn đồng bộ với dữ liệu mới nhất khi reload.
    final activeSelected = _selected == null
        ? null
        : rows.where((r) => r.id == _selected!.id).firstOrNull ?? _selected;

    return LayoutBuilder(
      builder: (context, constraints) {
        final splitDesktop = constraints.maxWidth >= 960;
        final toolbar = Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: ReviewHudColors.cyan,
                          boxShadow: [
                            BoxShadow(
                              color: ReviewHudColors.cyan,
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          AccountStrings.title,
                          style: AppTextStyles.labelLarge.copyWith(
                            color: ReviewHudColors.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${rows.length} tài khoản · ${AccountStrings.page(_controller.page + 1)}',
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 10.5,
                      color: ReviewHudColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              AccountHudFilters(
                controller: _controller,
                searchController: _search,
              ),
            ],
          ),
        );

        final errorView = Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AccountStrings.error,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: ReviewHudColors.red,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _controller.loading ? null : _controller.load,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text(AccountStrings.retry),
              ),
            ],
          ),
        );

        final emptyView = Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xl3,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0x1F00E5FF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: ReviewHudColors.borderStrong),
                ),
                child: const Icon(
                  Icons.people_outline_rounded,
                  size: 26,
                  color: ReviewHudColors.cyan,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                AccountStrings.empty,
                style: AppTextStyles.headingSmall.copyWith(
                  color: ReviewHudColors.text,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                AccountStrings.supportHint,
                style: AppTextStyles.bodySmall.copyWith(
                  color: ReviewHudColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );

        final showPager = _controller.page > 0 || _controller.hasMore;
        final pager = showPager
            ? Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton(
                      onPressed: _controller.loading || _controller.page == 0
                          ? null
                          : () => _controller.move(-1),
                      child: const Text(AccountStrings.previous),
                    ),
                    Text(
                      AccountStrings.page(_controller.page + 1),
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 11.5,
                        color: ReviewHudColors.textSecondary,
                      ),
                    ),
                    OutlinedButton(
                      onPressed:
                          _controller.loading ||
                              _controller.failed ||
                              !_controller.hasMore
                          ? null
                          : () => _controller.move(1),
                      child: const Text(AccountStrings.next),
                    ),
                  ],
                ),
              )
            : const SizedBox.shrink();

        final topHeader = AccountHudTopHeader(
          totalCount: rows.length,
          customerCount: customerCount,
          driverCount: driverCount,
          disabledCount: disabledCount,
          loading: _controller.loading,
          onRefresh: _reloadAndSyncSelected,
          onResetFilters: () {
            _search.clear();
            _controller.filter(
              query: '',
              roleValue: '',
              customerTypeValue: '',
              disabled: false,
            );
          },
          onFilterRole: (role) => _controller.filter(roleValue: role),
          onFilterDisabled: () =>
              _controller.filter(disabled: !_controller.disabledOnly),
        );

        if (!splitDesktop) {
          final showBanner = constraints.maxWidth >= 600;
          return RefreshIndicator(
            onRefresh: _controller.load,
            child: CustomScrollView(
              slivers: [
                if (showBanner) SliverToBoxAdapter(child: topHeader),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    child: ReviewHudPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          toolbar,
                          if (_controller.loading)
                            const LinearProgressIndicator(
                              minHeight: 2,
                              color: ReviewHudColors.cyan,
                              backgroundColor: ReviewHudColors.surfaceSubtle,
                            ),
                          if (_controller.failed) errorView,
                          if (!_controller.loading &&
                              !_controller.failed &&
                              rows.isEmpty)
                            emptyView,
                        ],
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  sliver: SliverList.builder(
                    itemCount: rows.length,
                    itemBuilder: (context, index) => AccountHudRow(
                      account: rows[index],
                      selected: false,
                      onTap: () => _open(rows[index], splitDesktop: false),
                    ),
                  ),
                ),
                if (showPager) SliverToBoxAdapter(child: pager),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            topHeader,
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: (constraints.maxWidth * 0.43).clamp(390.0, 510.0),
                      child: ReviewHudPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            toolbar,
                            const Divider(
                              height: 1,
                              color: ReviewHudColors.border,
                            ),
                            if (_controller.loading)
                              const LinearProgressIndicator(
                                minHeight: 2,
                                color: ReviewHudColors.cyan,
                                backgroundColor: ReviewHudColors.surfaceSubtle,
                              ),
                            Expanded(
                              child: _controller.failed
                                  ? SingleChildScrollView(child: errorView)
                                  : rows.isEmpty && !_controller.loading
                                  ? Center(child: emptyView)
                                  : RefreshIndicator(
                                      onRefresh: _reloadAndSyncSelected,
                                      child: ListView.builder(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 6,
                                        ),
                                        itemCount: rows.length,
                                        itemBuilder: (context, index) {
                                          final account = rows[index];
                                          return AccountHudRow(
                                            account: account,
                                            selected:
                                                activeSelected?.id ==
                                                account.id,
                                            onTap: () => _open(
                                              account,
                                              splitDesktop: true,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                            ),
                            if (showPager) ...[
                              const Divider(
                                height: 1,
                                color: ReviewHudColors.border,
                              ),
                              pager,
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ReviewHudPanel(
                        child: activeSelected == null
                            ? AccountOverviewPanel(
                                accounts: rows,
                                activeRole: _controller.role,
                                activeCustomerType: _controller.customerType,
                                disabledOnly: _controller.disabledOnly,
                                onFilterDisabled: (value) =>
                                    _controller.filter(disabled: value),
                                onFilterRole: (value) =>
                                    _controller.filter(roleValue: value),
                                onFilterCustomerType: (value) => _controller
                                    .filter(customerTypeValue: value),
                                onOpenAccount: (account) =>
                                    setState(() => _selected = account),
                              )
                            : activeSelected.role == 'customer'
                            ? CustomerDossierDialog(
                                key: ValueKey(
                                  '${activeSelected.id}-${activeSelected.eventId ?? ''}-${activeSelected.disabled}',
                                ),
                                account: activeSelected,
                                accountRepository: _repository,
                                isAdmin: false,
                                riskReportId: widget.riskReportId,
                                ticketId: widget.ticketId,
                                embedded: true,
                                darkHud: true,
                                onClose: () => setState(() => _selected = null),
                                onChanged: _reloadAndSyncSelected,
                              )
                            : AccountHistoryDialog(
                                key: ValueKey(
                                  '${activeSelected.id}-${activeSelected.eventId ?? ''}-${activeSelected.disabled}',
                                ),
                                account: activeSelected,
                                repository: _repository,
                                isAdmin: false,
                                riskReportId: widget.riskReportId,
                                ticketId: widget.ticketId,
                                embedded: true,
                                darkHud: true,
                                onClose: () => setState(() => _selected = null),
                                onChanged: _reloadAndSyncSelected,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _resetAdminFilters() {
    _search.clear();
    _selected = null;
    _adminInspectorDismissed = false;
    _controller.filter(
      query: '',
      roleValue: '',
      customerTypeValue: '',
      disabled: false,
    );
  }

  Widget _buildAdminView() => AdminHudPage(
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final rows = _controller.rows;
        final disabledCount = rows.where((r) => r.disabled).length;
        final activeSelected = _selected != null
            ? rows.where((r) => r.id == _selected!.id).firstOrNull ??
                  (rows.isNotEmpty && !_adminInspectorDismissed
                      ? rows.first
                      : null)
            : (rows.isNotEmpty && !_adminInspectorDismissed
                  ? rows.first
                  : null);

        return LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(1);
            final splitDesktop = constraints.maxWidth >= 1020 && scale <= 1.3;

            final headerRow = Wrap(
              spacing: 10,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AccountStrings.title,
                      style: AppTextStyles.headingMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: ReviewHudColors.cyan.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: ReviewHudColors.cyan.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        _controller.loading && rows.isEmpty
                            ? '—'
                            : '${rows.length}${_controller.hasMore ? '+' : ''}',
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: ReviewHudColors.cyan,
                        ),
                      ),
                    ),
                  ],
                ),
                OutlinedButton.icon(
                  onPressed: _controller.loading
                      ? null
                      : _reloadAndSyncSelected,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ReviewHudColors.cyan,
                    backgroundColor: const Color(0xFF071428),
                    side: const BorderSide(color: ReviewHudColors.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 15),
                  label: const Text(
                    AccountStrings.refresh,
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            );

            final table = AdminUsersTable(
              accounts: rows,
              selectedId: splitDesktop ? activeSelected?.id : null,
              page: _controller.page,
              hasMore: _controller.hasMore,
              loading: _controller.loading,
              failed: _controller.failed,
              onSelect: (account) {
                if (splitDesktop) {
                  setState(() {
                    _selected = account;
                    _adminInspectorDismissed = false;
                  });
                } else {
                  _open(account);
                }
              },
              onPageMove: (delta) {
                _selected = null;
                _adminInspectorDismissed = false;
                _controller.move(delta);
              },
              onRetry: _controller.load,
            );

            return RefreshIndicator(
              onRefresh: _reloadAndSyncSelected,
              child: ListView(
                padding: EdgeInsets.all(
                  constraints.maxWidth < 600 ? AppSpacing.md : AppSpacing.lg,
                ),
                children: [
                  headerRow,
                  const SizedBox(height: 12),
                  AdminUsersKpiBar(
                    accounts: rows,
                    hasMore: _controller.hasMore,
                    loading: _controller.loading,
                    activeRole: _controller.role,
                    disabledOnly: _controller.disabledOnly,
                    onFilterRole: (role) {
                      _selected = null;
                      _adminInspectorDismissed = false;
                      _controller.filter(roleValue: role, disabled: false);
                    },
                    onToggleDisabled: () {
                      _selected = null;
                      _adminInspectorDismissed = false;
                      _controller.filter(disabled: !_controller.disabledOnly);
                    },
                    onResetAll: _resetAdminFilters,
                  ),
                  const SizedBox(height: 10),
                  AdminUsersFilterBar(
                    controller: _controller,
                    searchController: _search,
                    disabledCount: disabledCount,
                    onReset: _resetAdminFilters,
                  ),
                  const SizedBox(height: 12),
                  AdminIsometricReveal(
                    selection: (
                      _controller.role,
                      _controller.customerType,
                      _controller.disabledOnly,
                    ),
                    child: splitDesktop
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 63, child: table),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 37,
                                child: activeSelected != null
                                    ? AdminUserInspector(
                                        key: ValueKey(
                                          '${activeSelected.id}-${activeSelected.eventId ?? ''}-${activeSelected.disabled}',
                                        ),
                                        account: activeSelected,
                                        repository: _repository,
                                        riskReportId: widget.riskReportId,
                                        ticketId: widget.ticketId,
                                        onChanged: _reloadAndSyncSelected,
                                        onOpenFullDossier: () =>
                                            _open(activeSelected),
                                        onClose: () => setState(() {
                                          _selected = null;
                                          _adminInspectorDismissed = true;
                                        }),
                                      )
                                    : Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 42,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xEB071428),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: ReviewHudColors.border,
                                          ),
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.person_search_rounded,
                                              size: 28,
                                              color: ReviewHudColors.cyan,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              'Chọn tài khoản ở danh bạ',
                                              style: AppTextStyles.bodySmall
                                                  .copyWith(
                                                    color: ReviewHudColors
                                                        .textMuted,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                              ),
                            ],
                          )
                        : table,
                  ),
                ],
              ),
            );
          },
        );
      },
    ),
  );
}
