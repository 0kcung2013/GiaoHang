import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support_reviews/twin/review_hud_theme.dart';
import 'goods_recovery_dialog.dart';
import 'goods_recovery_repository.dart';
import 'goods_recovery_strings.dart';

class AdminRecoveryNoticeBell extends StatefulWidget {
  const AdminRecoveryNoticeBell({super.key, this.repository});

  final GoodsRecoveryRepository? repository;

  @override
  State<AdminRecoveryNoticeBell> createState() =>
      _AdminRecoveryNoticeBellState();
}

class _AdminRecoveryNoticeBellState extends State<AdminRecoveryNoticeBell>
    with WidgetsBindingObserver {
  static const _visibleLimit = 20;
  GoodsRecoveryRepository? _repository;
  RealtimeChannel? _channel;
  StreamSubscription<AuthState>? _auth;
  String? _user;
  int _request = 0;
  List<RecoveryRow> _notices = const [];
  bool _loading = false;
  bool _failed = false;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    try {
      _repository =
          widget.repository ??
          GoodsRecoveryRepository(Supabase.instance.client);
    } catch (_) {
      return;
    }
    WidgetsBinding.instance.addObserver(this);
    _syncUser();
    _auth = _repository!.client.auth.onAuthStateChange.listen(
      (_) => _syncUser(),
    );
  }

  void _syncUser() {
    final repository = _repository!;
    final user = repository.userId;
    if (!mounted || user == _user) return;
    if (_channel case final channel?) {
      unawaited(repository.client.removeChannel(channel));
      _channel = null;
    }
    _request++;
    setState(() {
      _user = user;
      _notices = const [];
      _loading = user != null;
      _failed = false;
    });
    if (user == null) return;
    _channel = repository.watchNotices(user, (inserted) {
      if (!mounted || _user != user || repository.userId != user) return;
      if (inserted != null && inserted['is_read'] == false) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(inserted['title'] as String),
            action: SnackBarAction(
              label: GoodsRecoveryStrings.viewNotice,
              onPressed: () => unawaited(_open(inserted)),
            ),
          ),
        );
      }
      unawaited(_refresh());
    });
    unawaited(_refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed ||
        (kIsWeb && state == AppLifecycleState.inactive)) {
      unawaited(_refresh());
    }
  }

  Future<void> _refresh() async {
    final user = _user;
    final repository = _repository;
    if (user == null || repository == null) return;
    final request = ++_request;
    try {
      final notices = await repository.unreadNotices(
        user,
        limit: _visibleLimit + 1,
      );
      if (!mounted || request != _request || repository.userId != user) return;
      setState(() {
        _notices = notices;
        _failed = false;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Future<void> _open(RecoveryRow notice) async {
    final repository = _repository!;
    final user = _user;
    final order = notice['order_id'];
    final id = notice['id'];
    if (_opening ||
        !mounted ||
        user == null ||
        repository.userId != user ||
        order is! String ||
        id is! String) {
      return;
    }
    _opening = true;
    try {
      unawaited(_markRead(repository, user, id));
      await showGoodsRecovery(context, repository, order);
    } finally {
      _opening = false;
    }
  }

  Future<void> _markRead(
    GoodsRecoveryRepository repository,
    String user,
    String id,
  ) async {
    try {
      await repository.markNoticeRead(user, id);
    } catch (_) {
      // A failed acknowledgement remains visible in the unread inbox.
    } finally {
      if (mounted && _user == user) await _refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_auth?.cancel());
    if (_channel case final channel?) {
      unawaited(_repository!.client.removeChannel(channel));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null) return const SizedBox.shrink();
    final width = math.min(340.0, MediaQuery.sizeOf(context).width - 32);
    final count = _notices.length;
    return MenuAnchor(
      style: MenuStyle(maximumSize: WidgetStatePropertyAll(Size(width, 440))),
      menuChildren: [
        for (final notice in _notices.take(_visibleLimit))
          MenuItemButton(
            onPressed: () => unawaited(_open(notice)),
            leadingIcon: const Icon(Icons.receipt_long_outlined),
            child: SizedBox(
              width: math.max(0, width - 84),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(notice['title'] as String),
                  Text(
                    notice['body'] as String,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        if (count == 0 && !_failed)
          MenuItemButton(
            child: Text(
              _loading
                  ? GoodsRecoveryStrings.loadingNotices
                  : GoodsRecoveryStrings.noUnreadNotices,
            ),
          ),
        if (_failed)
          MenuItemButton(
            onPressed: () => unawaited(_refresh()),
            child: const Text(GoodsRecoveryStrings.retry),
          ),
      ],
      builder: (context, controller, _) => IconButton(
        tooltip: GoodsRecoveryStrings.appealNotices,
        onPressed: () {
          if (controller.isOpen) {
            controller.close();
          } else {
            unawaited(_refresh());
            controller.open();
          }
        },
        icon: Badge(
          label: Text(count > _visibleLimit ? '$_visibleLimit+' : '$count'),
          isLabelVisible: count > 0,
          child: const Icon(
            Icons.notifications_outlined,
            color: ReviewHudColors.cyan,
          ),
        ),
      ),
    );
  }
}
