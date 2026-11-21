import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../../create_order/utils/vietnam_phone_input.dart';
import '../order_edit_strings.dart';
import 'order_edit_fields.dart';

class OrderEditContactFields extends StatelessWidget {
  const OrderEditContactFields({
    super.key,
    required this.recipient,
    required this.phone,
    required this.item,
    required this.description,
    required this.note,
  });
  final TextEditingController recipient, phone, item, description, note;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(OrderEditStrings.recipient, style: AppTextStyles.headingSmall),
      const SizedBox(height: AppSpacing.md),
      OrderEditTextField(
        label: OrderEditStrings.recipientName,
        controller: recipient,
        validator: requiredOrderEditField,
      ),
      const SizedBox(height: AppSpacing.md),
      OrderEditTextField(
        label: OrderEditStrings.recipientPhone,
        controller: phone,
        phone: true,
        maxLength: 11,
        validator: validateVietnamPhone,
      ),
      const SizedBox(height: AppSpacing.xl2),
      Text(OrderEditStrings.cargo, style: AppTextStyles.headingSmall),
      const SizedBox(height: AppSpacing.md),
      OrderEditTextField(
        label: OrderEditStrings.itemName,
        controller: item,
        validator: requiredOrderEditField,
      ),
      const SizedBox(height: AppSpacing.md),
      OrderEditTextField(
        label: OrderEditStrings.description,
        controller: description,
        multiline: true,
        maxLength: 1000,
      ),
      const SizedBox(height: AppSpacing.md),
      OrderEditTextField(
        label: OrderEditStrings.note,
        controller: note,
        multiline: true,
        maxLength: 2000,
      ),
    ],
  );
}
