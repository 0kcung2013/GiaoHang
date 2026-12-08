import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../core/models/customer_wallet.dart';
import 'business_repository.dart';
import 'models/business_overview.dart';

/// Số liệu tổng quan cho màn chủ doanh nghiệp (đơn tháng này, 7 ngày, theo
/// nhân viên). Một truy vấn nhẹ, tổng hợp phía client.
final businessOverviewProvider = FutureProvider.autoDispose
    .family<BusinessOverview, String>((ref, ownerId) async {
      final now = VietnamTime.now();
      final today = VietnamTime.dateOnly(now);
      final rows = await ref
          .watch(businessRepositoryProvider)
          .recentOrders(
            ownerId: ownerId,
            start: businessReportBoundary(BusinessOverview.windowStart(today)),
            limit: BusinessOverview.rowLimit,
          );
      return BusinessOverview.fromRows(rows, now);
    });

/// Số dư ví chính của chủ doanh nghiệp, đi qua [BusinessRepository] để tránh
/// phụ thuộc trực tiếp vào singleton Supabase trong kiểm thử.
final businessWalletSummaryProvider =
    FutureProvider.autoDispose<CustomerWalletSummary>(
      (ref) => ref.watch(businessRepositoryProvider).walletSummary(),
    );
