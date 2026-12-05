import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../constants/admin_strings.dart';
import '../../widgets/admin_isometric_reveal.dart';
import '../../widgets/admin_isometric_selector.dart';
import '../../widgets/admin_surface.dart';
import 'backup_details.dart';
import 'backup_history.dart';
import 'backup_schedule_dialog.dart';

enum _BackupSection {
  schedule(
    'Lịch tự động',
    'schedule',
    Icons.event_repeat_rounded,
    AdminIsometricColors.amber,
  ),
  history(
    'Bản sao lưu',
    'history',
    Icons.storage_rounded,
    AdminIsometricColors.emerald,
  ),
  restore(
    'Yêu cầu khôi phục',
    'restore',
    Icons.restore_rounded,
    AdminIsometricColors.violet,
  );

  const _BackupSection(this.label, this.asset, this.icon, this.accent);
  final String label, asset;
  final IconData icon;
  final Color accent;
}

class AdminBackupScreen extends StatefulWidget {
  const AdminBackupScreen({super.key});
  static const title = 'Sao lưu & khôi phục';

  @override
  State<AdminBackupScreen> createState() => _AdminBackupScreenState();
}

class _AdminBackupScreenState extends State<AdminBackupScreen> {
  Map<String, dynamic>? data;
  Timer? timer;
  bool loading = false;
  bool failed = false;
  bool enqueuing = false;
  bool reloadPending = false;
  _BackupSection _section = _BackupSection.schedule;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> refresh() async {
    if (loading) {
      reloadPending = true;
      return;
    }
    timer?.cancel();
    setState(() => loading = true);
    try {
      final result = await Supabase.instance.client.rpc(
        'admin_backup_workspace',
      );
      if (mounted) {
        setState(() {
          data = Map<String, dynamic>.from(result as Map);
          failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) {
        setState(() => loading = false);
        if (reloadPending) {
          reloadPending = false;
          unawaited(refresh());
        } else {
          timer = Timer(Duration(seconds: activeJob ? 5 : 30), refresh);
        }
      }
    }
  }

  List<Map<String, dynamic>> get jobs =>
      (data?['jobs'] as List? ?? []).cast<Map<String, dynamic>>();

  bool get activeJob => jobs.any(
    (job) => job['status'] == 'queued' || job['status'] == 'running',
  );

  Future<void> enqueue() async {
    if (enqueuing || activeJob) return;
    setState(() => enqueuing = true);
    try {
      await Supabase.instance.client.rpc('enqueue_manual_backup');
    } catch (_) {
      if (mounted) {
        notify('Chưa xác nhận được yêu cầu sao lưu. Hãy kiểm tra lịch sử.');
      }
    } finally {
      if (mounted) {
        setState(() => enqueuing = false);
        await refresh();
      }
    }
  }

  void notify(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> editSchedule(Map<String, dynamic> schedule) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => BackupScheduleDialog(schedule: schedule),
    );
    if (!mounted || saved == null) return;
    notify(
      saved
          ? 'Đã lưu lịch sao lưu.'
          : 'Lịch vừa thay đổi. Hãy mở lại để chỉnh sửa.',
    );
    await refresh();
  }

  @override
  Widget build(BuildContext context) => AdminHudPage(
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            const Expanded(
              child: AdminHeading(
                title: AdminBackupScreen.title,
                subtitle:
                    'Lập lịch sao lưu PostgreSQL và theo dõi yêu cầu khôi phục.',
              ),
            ),
            IconButton(
              tooltip: AdminStrings.refresh,
              onPressed: loading ? null : refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AdminIsometricSelector(
          assetFolder: 'backups',
          options: [
            for (final section in _BackupSection.values)
              AdminIsometricOption(
                label: section.label,
                asset: section.asset,
                accent: section.accent,
                icon: section.icon,
                selected: _section == section,
                onTap: () => setState(() => _section = section),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (data == null)
          if (failed)
            AdminFailure(
              onRetry: refresh,
              message: 'Không tải được trạng thái sao lưu.',
            )
          else
            const Center(child: CircularProgressIndicator()),
        if (data case final snapshot?) ...[
          if (failed)
            const Text('Mất kết nối. Đang hiển thị dữ liệu đã tải gần nhất.'),
          AdminIsometricReveal(
            selection: _section,
            child: switch (_section) {
              _BackupSection.schedule => _schedule(snapshot),
              _BackupSection.history => BackupHistory(
                data: snapshot,
                jobs: jobs,
                onRestore: refresh,
              ),
              _BackupSection.restore => BackupRestoreRequests(data: snapshot),
            },
          ),
        ],
      ],
    ),
  );

  Widget _schedule(Map<String, dynamic> data) {
    final schedule = (data['schedule'] as Map).cast<String, dynamic>();
    final now = DateTime.parse(data['server_now'] as String);
    final next = DateTime.tryParse(schedule['next_run_at']?.toString() ?? '');
    final worker = DateTime.tryParse(
      schedule['worker_seen_at']?.toString() ?? '',
    );
    final online =
        worker != null && now.difference(worker) < const Duration(minutes: 2);
    final githubState = data['github_state'];
    final useGithub = githubState != null;
    final runnerStatus = switch (githubState) {
      'missing_token' => 'Chờ cấu hình khóa kích hoạt',
      'dispatch_error' => 'Lỗi kích hoạt',
      'accepted' => 'Đã tiếp nhận yêu cầu',
      'configured' => 'Đã cấu hình',
      _ => online ? 'Đang kết nối' : 'Chưa kết nối',
    };
    final runnerReady = useGithub ? githubState == 'accepted' : online;
    final enabled = schedule['enabled'] == true;
    final lateThreshold = now.subtract(const Duration(minutes: 2));
    final overdue =
        enabled &&
        ((next?.isBefore(lateThreshold) ?? false) ||
            jobs.any((job) {
              if (job['status'] != 'queued' || job['scheduled_for'] == null) {
                return false;
              }
              return DateTime.parse(
                job['scheduled_for'] as String,
              ).isBefore(lateThreshold);
            }));
    final frequency = schedule['frequency'];
    final day = schedule['calendar_day'];
    final calendar = switch (frequency) {
      'weekly' => ' · ${backupWeekdays[day]}',
      'monthly' => day == 31 ? ' · Ngày cuối tháng' : ' · Ngày $day',
      _ => '',
    };

    return AdminSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Lịch sao lưu tự động',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Chip(
                label: Text(
                  overdue
                      ? 'Trễ lịch'
                      : !enabled
                      ? 'Đang tắt'
                      : runnerReady
                      ? 'Đang hoạt động'
                      : 'Chờ máy chủ sao lưu',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${backupFrequencies[frequency]}$calendar · ${backupClock(schedule['minute_of_day'] as int)} giờ Việt Nam',
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 36,
            runSpacing: 16,
            children: [
              metric(
                'Bản sao GiaoHang gần nhất',
                backupTime(data['last_completed']),
              ),
              metric(
                'Lịch kế tiếp',
                enabled ? backupTime(next?.toIso8601String()) : 'Đang tắt',
              ),
              metric(
                useGithub ? 'GitHub Actions' : 'Máy chủ sao lưu',
                runnerStatus,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: failed ? null : () => editSchedule(schedule),
                icon: const Icon(Icons.edit_calendar_outlined),
                label: const Text('Chỉnh lịch'),
              ),
              OutlinedButton.icon(
                onPressed: failed || enqueuing || activeJob ? null : enqueue,
                icon: const Icon(Icons.backup_outlined),
                label: Text(enqueuing ? 'Đang gửi…' : 'Sao lưu ngay'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget metric(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label),
      Text(value, style: Theme.of(context).textTheme.titleMedium),
    ],
  );
}
