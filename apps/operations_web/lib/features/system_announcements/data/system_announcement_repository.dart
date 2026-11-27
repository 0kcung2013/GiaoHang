import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/system_announcement.dart';

class SystemAnnouncementRepository {
  SystemAnnouncementRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  static const pageSize = 20;
  final SupabaseClient _client;

  Future<SystemAnnouncement> send(AnnouncementDraft draft) async {
    final response = await _client.rpc<Map<String, dynamic>>(
      'send_system_announcement',
      params: {
        'p_request_id': draft.requestId,
        'p_target_role': draft.target.name,
        'p_title': draft.title,
        'p_body': draft.body,
      },
    );
    return SystemAnnouncement.fromJson(response);
  }

  Future<List<SystemAnnouncement>> list({int? beforeSequence}) async {
    final response = await _client.rpc<List<dynamic>>(
      'list_system_announcements',
      params: {'p_before_sequence': beforeSequence},
    );
    return [
      for (final row in response)
        SystemAnnouncement.fromJson(row as Map<String, dynamic>),
    ];
  }
}
