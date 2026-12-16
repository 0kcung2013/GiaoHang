import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

enum OrderHelpChannel { support, risk }

class OrderHelpOption {
  const OrderHelpOption({
    required this.category,
    required this.channel,
    required this.label,
    required this.description,
    required this.icon,
    this.shortLabel,
    this.priority = SupportTicketPriority.normal,
  });

  final RiskCategory category;
  final OrderHelpChannel channel;
  final String label;

  /// Display only. Existing tickets are matched by the full [label].
  final String? shortLabel;
  final String description;
  final IconData icon;
  final SupportTicketPriority priority;
}

final customerMissingDeliveryOption = OrderHelpOption(
  category: RiskCategory.cargoIssue,
  channel: OrderHelpChannel.support,
  label: SupportIssue.recipientDidNotReceive.subject,
  shortLabel: 'Chưa nhận hàng',
  description: 'Đơn hiển thị đã giao nhưng người nhận chưa có hàng.',
  icon: Icons.inventory_2_outlined,
  priority: SupportTicketPriority.high,
);

const customerOrderHelpOptions = [
  OrderHelpOption(
    category: RiskCategory.deliveryDelay,
    channel: OrderHelpChannel.support,
    label: 'Giao hàng chậm',
    description: 'Đơn chưa di chuyển hoặc lâu hơn thời gian dự kiến.',
    icon: Icons.schedule_rounded,
  ),
  OrderHelpOption(
    category: RiskCategory.contactIssue,
    channel: OrderHelpChannel.support,
    label: 'Không thể liên lạc',
    description: 'Không gọi hoặc nhắn tin được cho tài xế.',
    icon: Icons.phone_disabled_rounded,
  ),
  OrderHelpOption(
    category: RiskCategory.cargoIssue,
    channel: OrderHelpChannel.support,
    label: 'Hàng hóa có vấn đề',
    shortLabel: 'Sự cố hàng hóa',
    description: 'Hàng sai, thiếu, rách hoặc hư hỏng.',
    icon: Icons.inventory_2_outlined,
    priority: SupportTicketPriority.high,
  ),
  OrderHelpOption(
    category: RiskCategory.payment,
    channel: OrderHelpChannel.support,
    label: 'Thanh toán hoặc phí',
    shortLabel: 'Thanh toán và phí',
    description: 'Khoản thu, phí hoặc phương thức thanh toán chưa đúng.',
    icon: Icons.payments_outlined,
  ),
  OrderHelpOption(
    category: RiskCategory.safety,
    channel: OrderHelpChannel.risk,
    label: 'An toàn hoặc đáng ngờ',
    description: 'Có nguy cơ ảnh hưởng đến người, hàng hóa hoặc tài sản.',
    icon: Icons.health_and_safety_outlined,
    priority: SupportTicketPriority.high,
  ),
  OrderHelpOption(
    category: RiskCategory.other,
    channel: OrderHelpChannel.support,
    label: 'Vấn đề khác',
    description: 'Nội dung chưa phù hợp với các lựa chọn trên.',
    icon: Icons.more_horiz_rounded,
  ),
];

const driverOrderSupportOption = OrderHelpOption(
  category: RiskCategory.other,
  channel: OrderHelpChannel.support,
  label: 'Trao đổi với CSKH',
  description: 'Hỏi về lấy hàng, giao hàng, thanh toán hoặc ứng dụng.',
  icon: Icons.support_agent_rounded,
);

const driverOrderHelpOptions = [
  OrderHelpOption(
    category: RiskCategory.contactIssue,
    channel: OrderHelpChannel.support,
    label: 'Không liên hệ được người nhận',
    description: 'Đã thử liên hệ nhưng chưa thống nhất được việc giao hàng.',
    icon: Icons.phone_disabled_rounded,
    priority: SupportTicketPriority.high,
  ),
  OrderHelpOption(
    category: RiskCategory.deliveryDelay,
    channel: OrderHelpChannel.support,
    label: 'Giao hàng chậm',
    description: 'Cần hỗ trợ khi chuyến giao bị chậm.',
    icon: Icons.schedule_rounded,
  ),
  OrderHelpOption(
    category: RiskCategory.cargoIssue,
    channel: OrderHelpChannel.support,
    label: 'Hàng hóa có vấn đề',
    description: 'Hàng thiếu hoặc hư hỏng cần xác minh.',
    icon: Icons.inventory_2_outlined,
    priority: SupportTicketPriority.high,
  ),
  OrderHelpOption(
    category: RiskCategory.payment,
    channel: OrderHelpChannel.support,
    label: 'Thanh toán hoặc phí',
    description: 'Khoản thu hoặc phí cần kiểm tra.',
    icon: Icons.payments_outlined,
  ),
  driverOrderSupportOption,
];
