import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../admin/widgets/admin_isometric_reveal.dart';
import '../../admin/widgets/admin_isometric_selector.dart';
import '../../admin/widgets/admin_surface.dart';
import '../data/delivery_coupon_repository.dart';
import '../delivery_coupon_strings.dart';
import '../widgets/delivery_coupon_form.dart';
import '../widgets/delivery_coupon_list.dart';

class DeliveryCouponsScreen extends StatefulWidget {
  const DeliveryCouponsScreen({super.key, this.repository});
  final DeliveryCouponRepository? repository;

  @override
  State<DeliveryCouponsScreen> createState() => _DeliveryCouponsScreenState();
}

class _DeliveryCouponsScreenState extends State<DeliveryCouponsScreen> {
  late final _repository =
      widget.repository ?? SupabaseDeliveryCouponRepository();
  late Future<List<DeliveryCoupon>> _rows = _repository.list(_page);
  final _resultsKey = GlobalKey();
  int _page = 0;
  bool _busy = false;

  void _showResults() {
    final results = _resultsKey.currentContext;
    if (results == null) return;
    Scrollable.ensureVisible(
      results,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _load(int page) => setState(() {
    _page = page;
    _rows = _repository.list(page);
  });

  void _notify(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _openForm({DeliveryCoupon? coupon}) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          DeliveryCouponForm(repository: _repository, coupon: coupon),
    );
    if (saved != true || !mounted) return;
    _notify(
      coupon == null
          ? DeliveryCouponStrings.saved
          : DeliveryCouponStrings.updated,
    );
    _load(coupon == null ? 0 : _page);
  }

  Future<void> _mutate(
    Future<void> Function() action, {
    required String failure,
    String? success,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) {
        if (success != null) _notify(success);
        _load(_page);
      }
    } catch (error) {
      if (mounted) {
        _notify(deliveryCouponErrorMessage(error, fallback: failure));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDelete(DeliveryCoupon coupon) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${DeliveryCouponStrings.delete} ${coupon.code}?'),
        content: const Text(DeliveryCouponStrings.deleteDescription),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(DeliveryCouponStrings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(DeliveryCouponStrings.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _mutate(
      () => _repository.delete(coupon),
      failure: DeliveryCouponStrings.deleteFailed,
      success: DeliveryCouponStrings.deleted,
    );
  }

  Future<void> _onAction(DeliveryCoupon coupon, DeliveryCouponAction action) {
    return switch (action) {
      DeliveryCouponAction.edit => _openForm(coupon: coupon),
      DeliveryCouponAction.toggle => _mutate(
        () => _repository.setEnabled(coupon.id, !coupon.enabled),
        failure: DeliveryCouponStrings.saveFailed,
      ),
      DeliveryCouponAction.delete => _confirmDelete(coupon),
    };
  }

  @override
  Widget build(BuildContext context) => AdminHudPage(
    child: ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Row(
          children: [
            const Expanded(
              child: AdminHeading(title: DeliveryCouponStrings.title),
            ),
            IconButton(
              tooltip: DeliveryCouponStrings.refresh,
              onPressed: _busy ? null : () => _load(_page),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AdminIsometricSelector(
          assetFolder: 'coupons',
          options: [
            AdminIsometricOption(
              label: DeliveryCouponStrings.list,
              asset: 'list',
              icon: Icons.confirmation_number_outlined,
              accent: AdminIsometricColors.emerald,
              selected: true,
              onTap: _showResults,
            ),
            AdminIsometricOption(
              label: DeliveryCouponStrings.create,
              asset: 'create',
              icon: Icons.add_card_rounded,
              accent: AdminIsometricColors.violet,
              trailingIcon: Icons.add_rounded,
              onTap: _busy ? null : () => _openForm(),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AdminIsometricReveal(
          selection: _page,
          child: AdminSurface(
            key: _resultsKey,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: _results(),
          ),
        ),
      ],
    ),
  );

  Widget _results() => FutureBuilder<List<DeliveryCoupon>>(
    future: _rows,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const LinearProgressIndicator();
      }
      if (snapshot.hasError) {
        return Column(
          children: [
            Text(
              deliveryCouponErrorMessage(
                snapshot.error,
                fallback: DeliveryCouponStrings.loadFailed,
              ),
            ),
            TextButton(
              onPressed: () => _load(_page),
              child: const Text(DeliveryCouponStrings.retry),
            ),
          ],
        );
      }
      final coupons = snapshot.requireData;
      if (coupons.isEmpty && _page == 0) {
        return const Text(DeliveryCouponStrings.empty);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          if (coupons.isNotEmpty)
            DeliveryCouponList(
              coupons: coupons.take(DeliveryCouponRepository.pageSize).toList(),
              onAction: _onAction,
              busy: _busy,
            ),
          if (_page > 0 || coupons.length > DeliveryCouponRepository.pageSize)
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.sm,
              children: [
                TextButton(
                  onPressed: _busy || _page == 0
                      ? null
                      : () => _load(_page - 1),
                  child: const Text(DeliveryCouponStrings.previous),
                ),
                TextButton(
                  onPressed:
                      _busy ||
                          coupons.length <= DeliveryCouponRepository.pageSize
                      ? null
                      : () => _load(_page + 1),
                  child: const Text(DeliveryCouponStrings.next),
                ),
              ],
            ),
        ],
      );
    },
  );
}
