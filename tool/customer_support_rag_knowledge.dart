import 'dart:math';

import '../packages/giaohang_mobile/lib/features/help_center/data/help_topics.dart';
import '../packages/giaohang_mobile/lib/features/help_center/models/help_topic.dart';

// Public guidance derived from docs/handoff/platform_fee_collection.md.
const _refund = HelpTopic(
  id: 'customer-refund',
  group: 'Phí & thanh toán',
  question: 'Hoàn tiền khi hủy đơn hoặc hết thời gian tìm tài xế',
  answer:
      'Nếu đơn đã trả trước và bị hủy trước khi tài xế lấy hàng, '
      'hoặc hết thời gian tìm tài xế trước khi lấy hàng, cước giao và phí '
      'dịch vụ đã thu được hoàn vào ví thanh toán của đơn. Nếu chọn tiền '
      'mặt và chưa thu tiền, sẽ không có khoản đã trả để hoàn. Kiểm tra lịch '
      'sử ví hoặc liên hệ CSKH nếu cần đối soát giao dịch cụ thể.',
);

const _searchTerms = {
  'customer-create': 'lên đơn tạo đơn đặt giao gửi hàng đặt ship',
  'customer-track':
      'bản đồ gps đứng yên định vị hành trình kiểm tra trạng thái',
  'customer-no-driver': 'chờ lâu chưa có ai nhận kiếm shipper hết thời hạn',
  'customer-contact': 'gọi điện nhắn shipper liên hệ tài xế',
  'customer-cancel': 'hủy bỏ đơn dừng giao hủy chuyến',
  'customer-cargo': 'kiện vỡ móp thất lạc thiếu mất hàng hỏng bằng chứng',
  'customer-payment':
      'cod thu hộ cước phí tiền mặt vnpay phương thức thanh toán',
  'customer-chat': 'nói chuyện gặp tổng đài hỗ trợ cskh hỏi nhân viên',
  'customer-refund':
      'hoàn tiền trả lại phí lấy lại tiền hoàn ví đối soát trả trước',
};

final _index = {
  for (final topic in [...customerHelpTopics, _refund])
    topic: _words('${topic.question} ${_searchTerms[topic.id] ?? ''}'),
};

final _orderCode = RegExp(r'\bGH[\s-]*\d+', caseSensitive: false);

List<HelpTopic> retrieveHelpTopics(String question) {
  if (_orderCode.hasMatch(question)) return const [];
  final words = _words(question);
  final ranked = <({HelpTopic topic, double score})>[];

  for (final entry in _index.entries) {
    final matching = words.intersection(entry.value);
    if (matching.length < 2 && !matching.contains('cod')) continue;
    final score = matching.fold(0.0, (sum, term) {
      final occurrences = _index.values.where((terms) => terms.contains(term));
      return sum + log(1 + _index.length / occurrences.length);
    });
    ranked.add((topic: entry.key, score: score));
  }

  ranked.sort((a, b) => b.score.compareTo(a.score));
  return ranked.take(3).map((match) => match.topic).toList(growable: false);
}

const _stopWords = {
  'ai',
  'ban',
  'bao',
  'bi',
  'cho',
  'co',
  'cua',
  'de',
  'den',
  'duoc',
  'gi',
  'hang',
  'hay',
  'khi',
  'khong',
  'lai',
  'minh',
  'nao',
  'nhu',
  'nay',
  'noi',
  'o',
  'phai',
  'roi',
  'sao',
  'thi',
  'toi',
  'tren',
  'tu',
  'va',
  've',
};

const _vietnameseLetters = {
  'a': 'àáạảãâầấậẩẫăằắặẳẵ',
  'e': 'èéẹẻẽêềếệểễ',
  'i': 'ìíịỉĩ',
  'o': 'òóọỏõôồốộổỗơờớợởỡ',
  'u': 'ùúụủũưừứựửữ',
  'y': 'ỳýỵỷỹ',
  'd': 'đ',
};

Set<String> _words(String text) {
  var normalized = text.toLowerCase().replaceAll(
    RegExp(r'[\u0300-\u036f]'),
    '',
  );
  for (final entry in _vietnameseLetters.entries) {
    normalized = normalized.replaceAll(RegExp('[${entry.value}]'), entry.key);
  }
  return normalized
      .split(RegExp(r'[^a-z]+'))
      .where((word) => word.length >= 2 && !_stopWords.contains(word))
      .toSet();
}
