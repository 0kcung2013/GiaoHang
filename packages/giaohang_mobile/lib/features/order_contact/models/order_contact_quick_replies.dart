import 'order_contact_message.dart';

abstract final class OrderContactQuickReplies {
  static const arrivedAtPickup = 'Tôi đã đến điểm lấy hàng.';
  static const arrivedAtDelivery = 'Tôi đã đến điểm giao hàng.';
  static const ready = 'Hàng đã sẵn sàng.';
  static const wait = 'Vui lòng chờ tôi 5 phút.';
  static const canReceive = 'Người nhận có thể nhận hàng.';
  static const driverWait = 'Tôi sẽ chờ bạn.';

  static List<String> suggestions({
    required OrderContactStage stage,
    required OrderContactSenderRole role,
  }) {
    if (role == OrderContactSenderRole.customer) {
      return switch (stage) {
        OrderContactStage.pickup => const [
          ready,
          wait,
          'Bạn đang đứng ở vị trí nào?',
        ],
        OrderContactStage.delivery => const [
          canReceive,
          wait,
          'Vui lòng gọi cho người nhận.',
        ],
        OrderContactStage.general => const [
          'Tôi xuống ngay ạ.',
          'Vui lòng chờ tôi 2 phút.',
          'Bạn đang đứng ở vị trí nào?',
        ],
      };
    }
    return switch (stage) {
      OrderContactStage.pickup => const [
        arrivedAtPickup,
        'Vui lòng mang hàng ra giúp tôi.',
        'Tôi đang chờ tại cổng.',
      ],
      OrderContactStage.delivery => const [
        arrivedAtDelivery,
        'Tôi chưa liên lạc được với người nhận.',
        'Vui lòng kiểm tra giúp lịch nhận hàng.',
      ],
      OrderContactStage.general => const [
        'Tôi đã đến nơi.',
        'Vui lòng kiểm tra tin nhắn.',
        'Tôi đang chờ tại cổng.',
      ],
    };
  }

  static List<String>? responsesFor({
    required OrderContactMessage? latest,
    required String currentUserId,
    required OrderContactSenderRole role,
    required OrderContactStage stage,
  }) {
    if (latest == null ||
        latest.senderId == currentUserId ||
        latest.kind != OrderContactMessageKind.quickReply) {
      return null;
    }
    return switch ((role, stage, latest.body)) {
      (
        OrderContactSenderRole.customer,
        OrderContactStage.pickup,
        arrivedAtPickup,
      ) =>
        const [ready, wait],
      (
        OrderContactSenderRole.customer,
        OrderContactStage.delivery,
        arrivedAtDelivery,
      ) =>
        const [canReceive, wait],
      (OrderContactSenderRole.driver, _, wait) => const [
        driverWait,
        'Tôi sẽ gọi để xác nhận.',
      ],
      (OrderContactSenderRole.driver, OrderContactStage.pickup, ready) =>
        const ['Tôi sẽ đến lấy hàng ngay.', 'Tôi đang chờ tại cổng.'],
      _ => null,
    };
  }
}
