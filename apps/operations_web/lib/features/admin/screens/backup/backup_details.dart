import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

String backupTime(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '');
  if (date == null) return 'Chưa ghi nhận';
  final time = date.toUtc().add(const Duration(hours: 7));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(time.day)}/${two(time.month)}/${time.year} ${two(time.hour)}:${two(time.minute)}';
}

const backupStates = {
  'COMPLETED': 'Hoàn tất',
  'FAILED': 'Thất bại',
  'PENDING': 'Đang xử lý',
  'REMOVED': 'Đã xóa',
  'ARCHIVED': 'Đã lưu trữ',
  'CANCELLED': 'Đã hủy',
  'pending': 'Chờ vận hành',
  'verified': 'Đã khôi phục thử',
  'completed': 'Đã xử lý',
  'declined': 'Đã từ chối',
};

class BackupDetails extends StatefulWidget {
  const BackupDetails({
    super.key,
    required this.backup,
    required this.canRequest,
    this.manual = false,
  });
  final Map backup;
  final bool canRequest;
  final bool manual;
  @override
  State<BackupDetails> createState() => _BackupDetailsState();
}

class _BackupDetailsState extends State<BackupDetails> {
  String reason = '';
  String? error;
  bool busy = false;

  Future<void> submit() async {
    if (busy || reason.trim().isEmpty) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await Supabase.instance.client.rpc(
        widget.manual
            ? 'request_source_backup_restore'
            : 'request_backup_restore',
        params: {
          'p_id': widget.backup['id'],
          'p_reason': reason.trim(),
          if (widget.manual) 'p_source': 'manual',
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          error =
              'Chưa gửi được yêu cầu. Hãy làm mới danh sách và kiểm tra lại bản sao.';
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Bản sao #${widget.backup['id']}'),
    scrollable: true,
    content: SizedBox(
      width: 460,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${widget.manual ? 'Bắt đầu xuất' : 'Thời điểm Supabase ghi nhận'}: ${backupTime(widget.backup['inserted_at'])} (GMT+7)',
          ),
          if (widget.manual) ...[
            const SizedBox(height: 8),
            Text(
              widget.backup['archive_key'] == null
                  ? 'Nơi lưu · Máy sao lưu'
                  : 'Nơi lưu · Cloudflare R2 riêng tư',
            ),
            SelectableText(
              '${widget.backup['archive_key'] ?? "backup-${widget.backup['id']}.dump"}'
              ' · ${widget.backup['bytes']} byte'
              '\nSHA-256: ${widget.backup['sha256']}',
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'Phạm vi: cơ sở dữ liệu PostgreSQL. Ảnh, hồ sơ KYC và lịch sử GPS nằm trong kho tệp riêng.',
          ),
          if (widget.canRequest) ...[
            const SizedBox(height: 12),
            const Text(
              'Vận hành sẽ kiểm tra đơn đang giao và giao dịch ví phát sinh sau mốc này trước khi khôi phục.',
            ),
            TextField(
              maxLength: 500,
              enabled: !busy,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Lý do yêu cầu'),
              onChanged: (value) => setState(() => reason = value),
            ),
          ],
          if (error != null) Text(error!),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: busy ? null : () => Navigator.pop(context),
        child: const Text('Đóng'),
      ),
      if (widget.canRequest)
        FilledButton(
          onPressed: busy || reason.trim().isEmpty ? null : submit,
          child: Text(busy ? 'Đang gửi…' : 'Yêu cầu khôi phục'),
        ),
    ],
  );
}
