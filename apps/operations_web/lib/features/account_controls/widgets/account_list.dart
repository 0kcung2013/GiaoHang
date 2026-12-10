import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_lookup_rows.dart';
import '../../support/widgets/support_work_theme.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/account_strings.dart';
import '../constants/customer_dossier_strings.dart';
import '../models/staff_account.dart';
import '../utils/account_ui.dart';

class AccountList extends StatelessWidget {
  const AccountList({
    super.key,
    required this.accounts,
    required this.onOpen,
    this.compact = false,
  });
  final List<StaffAccount> accounts;
  final ValueChanged<StaffAccount> onOpen;
  final bool compact;
  static const _columns = [
    SupportLookupColumn('Tên', flex: 3),
    SupportLookupColumn('Vai trò', flex: 2),
    SupportLookupColumn('Liên hệ', flex: 4),
    SupportLookupColumn('Trạng thái', flex: 2),
  ];
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xEB071428) : SupportWorkColors.panel,
        borderRadius: isDark ? AppRadius.lg : SupportWorkRadius.modalBorder,
        border: Border.all(
          color: isDark ? ReviewHudColors.border : SupportWorkColors.border,
        ),
        boxShadow: isDark ? null : SupportWorkColors.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (compact) const SupportLookupHeader(columns: _columns),
          for (var index = 0; index < accounts.length; index++) ...[
            if (compact)
              _compactRow(accounts[index])
            else ...[
              if (index > 0)
                Divider(
                  height: 1,
                  color: isDark
                      ? ReviewHudColors.borderSubtle
                      : SupportWorkColors.border,
                ),
              _AccountRow(
                account: accounts[index],
                onTap: () => onOpen(accounts[index]),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _compactRow(StaffAccount account) => SupportLookupRow(
    columns: _columns,
    onOpen: () => onOpen(account),
    cells: [
      Text(
        account.name.isEmpty ? AccountStrings.missing : account.name,
        style: SupportWorkText.sans(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: SupportWorkColors.text,
        ),
      ),
      Text(
        AccountStrings.role(account.role),
        style: SupportWorkText.sans(
          fontSize: 12.5,
          color: SupportWorkColors.textSecondary,
        ),
      ),
      Text(
        account.phone ?? account.email ?? AccountStrings.missing,
        style: SupportWorkText.mono(
          fontSize: 12,
          color: SupportWorkColors.textSecondary,
        ),
        overflow: TextOverflow.ellipsis,
      ),
      Text(
        account.disabled ? AccountStrings.disabledOnly : AccountStrings.enabled,
        style: SupportWorkText.sans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: account.disabled
              ? SupportWorkColors.error
              : SupportWorkColors.success,
        ),
      ),
    ],
  );
}

class AccountStatus extends StatelessWidget {
  const AccountStatus({super.key, required this.account});
  final StaffAccount account;
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = account.disabled
        ? (isDark ? ReviewHudColors.red : SupportWorkColors.error)
        : (isDark ? ReviewHudColors.emerald : SupportWorkColors.success);
    final primaryText = isDark ? ReviewHudColors.text : SupportWorkColors.text;
    final secondaryText = isDark
        ? ReviewHudColors.textSecondary
        : SupportWorkColors.textSecondary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              account.disabled
                  ? Icons.lock_rounded
                  : Icons.check_circle_outline_rounded,
              color: color,
              size: 18,
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                account.disabled
                    ? AccountStrings.disabledOnly
                    : AccountStrings.enabled,
                style: isDark
                    ? AppTextStyles.labelMedium.copyWith(color: primaryText)
                    : SupportWorkText.sans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
              ),
            ),
          ],
        ),
        if (account.disabled)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              AccountUi.until(account.disabledUntil),
              style: isDark
                  ? AppTextStyles.bodySmall.copyWith(color: secondaryText)
                  : SupportWorkText.mono(fontSize: 11.5, color: secondaryText),
            ),
          ),
        if (account.disabled && account.reason != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            account.reason!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: isDark
                ? AppTextStyles.bodySmall.copyWith(color: primaryText)
                : SupportWorkText.sans(fontSize: 12.5, color: primaryText),
          ),
          if (account.actorName != null)
            Text(
              account.actorName!,
              style: isDark
                  ? AppTextStyles.bodySmall.copyWith(color: secondaryText)
                  : SupportWorkText.sans(fontSize: 12, color: secondaryText),
            ),
        ],
      ],
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({required this.account, required this.onTap});
  final StaffAccount account;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? ReviewHudColors.text : SupportWorkColors.text;
    final secondaryText = isDark
        ? ReviewHudColors.textSecondary
        : SupportWorkColors.textSecondary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: isDark
            ? ReviewHudColors.cyan.withValues(alpha: 0.06)
            : SupportWorkColors.selectedRow,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final identity = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    account.name.isEmpty ? AccountStrings.missing : account.name,
                    style: isDark
                        ? AppTextStyles.headingSmall.copyWith(
                            color: primaryText,
                          )
                        : SupportWorkText.sans(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: primaryText,
                          ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    AccountStrings.role(account.role),
                    style: isDark
                        ? AppTextStyles.mono.copyWith(
                            fontSize: 11,
                            color: ReviewHudColors.cyan,
                          )
                        : SupportWorkText.mono(
                            fontSize: 11.5,
                            color: SupportWorkColors.cyan,
                          ),
                  ),
                  if (account.role == 'customer') ...[
                    Text(
                      AccountStrings.customerKindLabel(account.customerType),
                      style: isDark
                          ? AppTextStyles.labelMedium.copyWith(
                              color: primaryText,
                            )
                          : SupportWorkText.sans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: primaryText,
                            ),
                    ),
                    if (account.businessName != null)
                      Text(
                        account.businessName!,
                        style: isDark
                            ? AppTextStyles.bodyMedium.copyWith(
                                color: primaryText,
                              )
                            : SupportWorkText.sans(
                                fontSize: 13,
                                color: primaryText,
                              ),
                      ),
                    if (account.businessTaxCode != null)
                      Text(
                        '${AccountStrings.businessTaxCode}: ${account.businessTaxCode}',
                        style: isDark
                            ? AppTextStyles.bodySmall.copyWith(
                                color: secondaryText,
                              )
                            : SupportWorkText.sans(
                                fontSize: 12,
                                color: secondaryText,
                              ),
                      ),
                  ],
                  if (account.email?.isNotEmpty == true)
                    Text(
                      account.email!,
                      style: isDark
                          ? AppTextStyles.bodySmall.copyWith(
                              color: secondaryText,
                            )
                          : SupportWorkText.sans(
                              fontSize: 12.5,
                              color: secondaryText,
                            ),
                    ),
                  if (account.phone?.isNotEmpty == true)
                    Text(
                      account.phone!,
                      style: isDark
                          ? AppTextStyles.bodySmall.copyWith(
                              color: secondaryText,
                            )
                          : SupportWorkText.mono(
                              fontSize: 12,
                              color: secondaryText,
                            ),
                    ),
                ],
              );
              final open = TextButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.arrow_outward_rounded, size: 18),
                label: Text(
                  account.role == 'customer'
                      ? CustomerDossierStrings.title
                      : AccountStrings.history,
                ),
              );
              if (constraints.maxWidth < 700 ||
                  MediaQuery.textScalerOf(context).scale(1) > 1.3) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    identity,
                    const SizedBox(height: AppSpacing.md),
                    AccountStatus(account: account),
                    const SizedBox(height: AppSpacing.sm),
                    open,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(flex: 4, child: identity),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(flex: 3, child: AccountStatus(account: account)),
                  const SizedBox(width: AppSpacing.lg),
                  open,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
