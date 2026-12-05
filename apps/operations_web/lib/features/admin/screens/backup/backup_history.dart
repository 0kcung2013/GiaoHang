import 'package:flutter/material.dart';

import '../../widgets/admin_surface.dart';
import 'backup_details.dart';

class BackupHistory extends StatelessWidget {
  const BackupHistory({
    super.key,
    required this.data,
    required this.jobs,
    required this.onRestore,
  });

  final Map<String, dynamic> data;
  final List<Map<String, dynamic>> jobs;
  final VoidCallback onRestore;

  static const jobStates = {
    'queued': 'Chờ xử lý',
    'running': 'Đang sao lưu',
    'failed': 'Thất bại',
    'completed': 'Hoàn tất',
  };
  static const failureReasons = {
    'interrupted': 'Tác vụ bị gián đoạn',
    'archive_failed': 'Tạo hoặc kiểm tra file thất bại',
    'runner_unavailable': 'GitHub Actions chưa nhận tác vụ sau 3 lần thử',
  };

  @override
  Widget build(BuildContext context) {
    final inventory = data['inventory'] as Map?;
    final managed = (inventory?['backups'] as List? ?? [])
        .cast<Map<String, dynamic>>();
    final requests = (data['requests'] as List).cast<Map<String, dynamic>>();
    final synced = DateTime.tryParse(inventory?['synced_at']?.toString() ?? '');
    final now = DateTime.parse(data['server_now'] as String);
    final fresh =
        synced != null && now.difference(synced) < const Duration(hours: 2);
    final history =
        [
          for (final job in jobs)
            (
              copy: {
                ...job,
                'inserted_at': job['started_at'] ?? job['requested_at'],
              },
              source: 'manual',
              label: job['scheduled_for'] == null ? 'Thủ công' : 'Theo lịch',
            ),
          for (final copy in managed)
            (copy: copy, source: 'supabase', label: 'Supabase'),
        ]..sort(
          (a, b) => DateTime.parse(
            b.copy['inserted_at'] as String,
          ).compareTo(DateTime.parse(a.copy['inserted_at'] as String)),
        );

    return AdminSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lịch sử sao lưu',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (inventory != null && !fresh)
            const Text('Danh mục bản sao do Supabase quản lý đã cũ.'),
          if (history.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text('Chưa ghi nhận bản sao nào.'),
            ),
          for (final item in history)
            Builder(
              builder: (_) {
                final copy = item.copy;
                final local = item.source == 'manual';
                final status = copy['status'];
                final completed = local
                    ? status == 'completed'
                    : status == 'COMPLETED';
                final label =
                    (local ? jobStates : backupStates)[status] ??
                    status.toString();
                final reason = failureReasons[copy['failure_code']];
                final size = copy['bytes'] as num?;
                final pending = requests.any(
                  (request) =>
                      request['backup_id'] == copy['id'] &&
                      (request['source'] ?? 'supabase') == item.source &&
                      (request['status'] == 'pending' ||
                          request['status'] == 'verified'),
                );
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    completed ? Icons.inventory_2_outlined : Icons.history,
                  ),
                  title: Text(
                    '${backupTime(copy['inserted_at'])} · ${item.label}',
                  ),
                  subtitle: Text(
                    [
                      label,
                      if (copy['archive_key'] != null) 'R2',
                      if (size != null)
                        '${(size / 1048576).toStringAsFixed(2)} MiB',
                      ?reason,
                    ].join(' · '),
                  ),
                  trailing: completed ? const Icon(Icons.chevron_right) : null,
                  onTap: !completed
                      ? null
                      : () async {
                          final sent = await showDialog<bool>(
                            context: context,
                            builder: (_) => BackupDetails(
                              backup: copy,
                              canRequest: !pending && (local || fresh),
                              manual: local,
                            ),
                          );
                          if (sent == true && context.mounted) onRestore();
                        },
                );
              },
            ),
        ],
      ),
    );
  }
}

class BackupRestoreRequests extends StatelessWidget {
  const BackupRestoreRequests({super.key, required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final requests = (data['requests'] as List).cast<Map<String, dynamic>>();
    return AdminSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lịch sử yêu cầu khôi phục',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            'Lần khôi phục thử gần nhất · ${backupTime(data['last_verified'])}',
          ),
          if (requests.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text('Chưa có yêu cầu khôi phục.'),
            ),
          for (final request in requests)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                '${request['source'] == 'manual' ? 'GiaoHang' : 'Supabase'} #${request['backup_id']} · ${backupStates[request['status']]}',
              ),
              subtitle: Text(
                '${backupTime(request['requested_at'])} · ${request['reason']}${request['outcome'] == null ? '' : '\n${request['outcome']}'}',
              ),
            ),
        ],
      ),
    );
  }
}
