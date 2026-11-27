import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/widgets/admin_workspace_scope.dart';
import '../../support/widgets/support_ops_style.dart';
import '../data/system_announcement_repository.dart';
import '../models/system_announcement.dart';
import '../system_announcement_strings.dart';
import '../widgets/system_announcement_composer.dart';
import '../widgets/system_announcement_history.dart';

class SystemAnnouncementsScreen extends StatefulWidget {
  const SystemAnnouncementsScreen({super.key, this.repository});

  final SystemAnnouncementRepository? repository;

  @override
  State<SystemAnnouncementsScreen> createState() =>
      _SystemAnnouncementsScreenState();
}

class _SystemAnnouncementsScreenState extends State<SystemAnnouncementsScreen> {
  late final _repository = widget.repository ?? SystemAnnouncementRepository();
  List<SystemAnnouncement> _items = [];
  bool _loading = false;
  bool _failed = false;
  bool _hasMore = false;
  int _loadVersion = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool more = false}) async {
    if (more && (_loading || !_hasMore || _items.isEmpty)) return;
    final version = ++_loadVersion;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final page = await _repository.list(
        beforeSequence: more ? _items.last.sequence : null,
      );
      if (!mounted || version != _loadVersion) return;
      const pageSize = SystemAnnouncementRepository.pageSize;
      setState(() {
        _hasMore = page.length > pageSize;
        _items = [if (more) ..._items, ...page.take(pageSize)];
      });
    } catch (_) {
      if (mounted && version == _loadVersion) setState(() => _failed = true);
    } finally {
      if (mounted && version == _loadVersion) setState(() => _loading = false);
    }
  }

  void _onSent(SystemAnnouncement receipt) {
    // The receipt is authoritative even if the follow-up history request fails.
    setState(() {
      _items = [
        receipt,
        ..._items.where((item) => item.sequence != receipt.sequence),
      ]..sort((a, b) => b.sequence.compareTo(a.sequence));
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(SystemAnnouncementStrings.sent(receipt.recipientCount)),
      ),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: SupportOpsColors.workspaceBg,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          final composer = SystemAnnouncementComposer(
            repository: _repository,
            onSent: _onSent,
          );
          final history = SystemAnnouncementHistory(
            items: _items,
            loading: _loading,
            failed: _failed,
            hasMore: _hasMore,
            onRefresh: _load,
            onLoadMore: () => _load(more: true),
          );
          // A single Flex keeps the draft mounted when the viewport changes.
          return SingleChildScrollView(
            padding: EdgeInsets.all(wide ? AppSpacing.xl3 : AppSpacing.lg),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1240),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!AdminWorkspaceScope.contains(context)) ...[
                      Semantics(
                        header: true,
                        child: Text(
                          SystemAnnouncementStrings.title,
                          style: AppTextStyles.headingLarge,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl2),
                    ],
                    Flex(
                      direction: wide ? Axis.horizontal : Axis.vertical,
                      crossAxisAlignment: wide
                          ? CrossAxisAlignment.start
                          : CrossAxisAlignment.stretch,
                      children: [
                        Flexible(flex: wide ? 10 : 0, child: composer),
                        const SizedBox(
                          width: AppSpacing.xl2,
                          height: AppSpacing.xl2,
                        ),
                        Flexible(flex: wide ? 11 : 0, child: history),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
