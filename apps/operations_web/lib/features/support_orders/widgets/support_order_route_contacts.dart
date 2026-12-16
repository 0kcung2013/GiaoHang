import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support/widgets/support_work_theme.dart';
import '../utils/support_order_information_strings.dart';
import 'support_order_lookup_style.dart';
import 'support_order_information_components.dart';

class SupportOrderRouteContacts extends StatelessWidget {
  const SupportOrderRouteContacts({
    required this.order,
    this.onContactCustomer,
    this.onContactDriver,
    this.collapsible = false,
    super.key,
  });
  final RiskOrderSummary order;
  final VoidCallback? onContactCustomer;
  final VoidCallback? onContactDriver;
  final bool collapsible;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lookup = OrderLookupStyle.of(context);
    final dividerColor = isDark ? SupportWorkColors.border : AppColors.border;
    return SupportOrderInfoSection(
      collapsible: collapsible,
      initiallyExpanded: false,
      title: SupportOrderInformationStrings.route,
      icon: isDark ? CupertinoIcons.map : Icons.route_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Stop(
            label: SupportOrderInformationStrings.pickup,
            address: order.pickupAddress,
            lat: order.pickupLat,
            lng: order.pickupLng,
            color: lookup
                ? OrderLookupStyle.green
                : isDark
                ? SupportWorkColors.cyan
                : AppColors.markerPickup,
            contact: _Contact(
              label: SupportOrderInformationStrings.sender,
              contact: order.customer,
              onContact: onContactCustomer,
              contactLabel: SupportOrderInformationStrings.contactCustomer,
            ),
          ),
          Divider(height: AppSpacing.xl3, color: dividerColor),
          _Stop(
            label: SupportOrderInformationStrings.delivery,
            address: order.deliveryAddress,
            lat: order.deliveryLat,
            lng: order.deliveryLng,
            color: lookup
                ? OrderLookupStyle.red
                : isDark
                ? SupportWorkColors.cyan
                : AppColors.markerDrop,
            contact: _Contact(
              label: SupportOrderInformationStrings.recipient,
              contact: RiskContact(
                name: order.recipientName,
                phone: order.recipientPhone,
              ),
            ),
          ),
          Divider(height: AppSpacing.xl3, color: dividerColor),
          _Contact(
            label: SupportOrderInformationStrings.driver,
            contact: order.driver,
            emptyLabel: order.driverId == null
                ? SupportOrderInformationStrings.noDriver
                : SupportOrderInformationStrings.noContact,
            onContact: onContactDriver,
            contactLabel: SupportOrderInformationStrings.contactDriver,
          ),
        ],
      ),
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({
    required this.label,
    required this.address,
    required this.color,
    required this.contact,
    this.lat,
    this.lng,
  });
  final String label;
  final String address;
  final Color color;
  final Widget contact;
  final double? lat;
  final double? lng;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lookup = OrderLookupStyle.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isDark
                  ? CupertinoIcons.location_solid
                  : Icons.location_on_rounded,
              color: color,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: SupportOrderInfoFact(label: label, value: address),
            ),
          ],
        ),
        if (lat != null && lng != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: EdgeInsets.only(left: lookup ? 28 : 0),
            child: SelectableText(
              '${SupportOrderInformationStrings.coordinate}: ${lat!.toStringAsFixed(6)}, ${lng!.toStringAsFixed(6)}',
              style: isDark || lookup
                  ? SupportWorkText.mono(
                      fontSize: 12,
                      color: SupportWorkColors.textSecondary,
                    )
                  : AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
            ),
          ),
        ],
        SizedBox(height: lookup ? 10 : AppSpacing.lg),
        Padding(
          padding: EdgeInsets.only(left: lookup ? 28 : 0),
          child: contact,
        ),
      ],
    );
  }
}

class _Contact extends StatelessWidget {
  const _Contact({
    required this.label,
    this.contact,
    this.onContact,
    this.contactLabel,
    this.emptyLabel = SupportOrderInformationStrings.noContact,
  });
  final String label;
  final RiskContact? contact;
  final VoidCallback? onContact;
  final String? contactLabel;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasPhone = contact?.phone?.trim().isNotEmpty == true;
    final copyButton = IconButton(
      tooltip: '${SupportOrderInformationStrings.copyPhone} · $label',
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      color: isDark ? SupportWorkColors.cyan : null,
      onPressed: () async {
        await Clipboard.setData(ClipboardData(text: contact!.phone!));
      },
      icon: Icon(
        isDark ? CupertinoIcons.doc_on_doc : Icons.copy_rounded,
        size: 16,
      ),
    );
    if (OrderLookupStyle.of(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                label,
                style: SupportWorkText.sans(
                  fontSize: 12,
                  color: SupportWorkColors.textSecondary,
                ),
              ),
              SelectableText(
                contact?.name?.trim().isNotEmpty == true
                    ? contact!.name!
                    : emptyLabel,
                style: SupportWorkText.sans(fontWeight: FontWeight.w600),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: SelectableText(
                      hasPhone
                          ? contact!.phone!
                          : SupportOrderInformationStrings.noPhone,
                      style: OrderLookupStyle.number(
                        size: 13,
                        color: hasPhone
                            ? OrderLookupStyle.blue
                            : SupportWorkColors.textSecondary,
                      ),
                    ),
                  ),
                  if (hasPhone) copyButton,
                ],
              ),
            ],
          ),
          if (contact?.email?.trim().isNotEmpty == true)
            SelectableText(
              contact!.email!,
              style: SupportWorkText.sans(
                fontSize: 12.5,
                color: SupportWorkColors.textSecondary,
              ),
            ),
        ],
      );
    }
    final secondaryColor = isDark
        ? SupportWorkColors.textSecondary
        : AppColors.textSecondary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: isDark
              ? SupportWorkText.sans(fontSize: 11.5, color: secondaryColor)
              : AppTextStyles.labelSmall.copyWith(color: secondaryColor),
        ),
        const SizedBox(height: AppSpacing.xs),
        SelectableText(
          contact?.name?.trim().isNotEmpty == true
              ? contact!.name!
              : emptyLabel,
          style: isDark
              ? SupportWorkText.sans(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: SupportWorkColors.text,
                )
              : AppTextStyles.labelLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: SelectableText(
                contact?.phone?.trim().isNotEmpty == true
                    ? contact!.phone!
                    : SupportOrderInformationStrings.noPhone,
                style: isDark
                    ? SupportWorkText.mono(
                        fontSize: 13.5,
                        color: SupportWorkColors.text,
                      )
                    : AppTextStyles.bodyMedium,
              ),
            ),
            if (hasPhone) copyButton,
          ],
        ),
        if (contact?.email?.trim().isNotEmpty == true)
          SelectableText(
            contact!.email!,
            style: isDark
                ? SupportWorkText.sans(fontSize: 12.5, color: secondaryColor)
                : AppTextStyles.bodySmall.copyWith(color: secondaryColor),
          ),
        if (onContact != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onContact,
              style: TextButton.styleFrom(
                foregroundColor: isDark
                    ? SupportWorkColors.cyan
                    : AppColors.primary,
                minimumSize: const Size(40, 40),
                textStyle: AppTextStyles.labelMedium,
              ),
              icon: Icon(
                isDark ? CupertinoIcons.chat_bubble_2 : Icons.forum_rounded,
                size: 16,
              ),
              label: Text(contactLabel!),
            ),
          ),
      ],
    );
  }
}
