import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../support/widgets/support_lookup_rows.dart';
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
        color: isDark ? const Color(0xEB071428) : AppColors.bgCard,
        borderRadius: AppRadius.lg,
        border: Border.all(
          color: isDark ? ReviewHudColors.border : AppColors.border,
        ),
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
                      : AppColors.border,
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
        style: AppTextStyles.labelMedium,
      ),
      Text(AccountStrings.role(account.role), style: AppTextStyles.bodySmall),
      Text(
        account.phone ?? account.email ?? AccountStrings.missing,
        style: AppTextStyles.bodySmall,
        overflow: TextOverflow.ellipsis,
      ),
      Text(
        account.disabled ? AccountStrings.disabledOnly : AccountStrings.enabled,
        style: AppTextStyles.labelSmall,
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
        ? (isDark ? ReviewHudColors.red : AppColors.error)
        : (isDark ? ReviewHudColors.emerald : AppColors.success);
    final primaryText = isDark ? ReviewHudColors.text : AppColors.textPrimary;
    final secondaryText = isDark
        ? ReviewHudColors.textSecondary
        : AppColors.textSecondary;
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
                style: AppTextStyles.labelMedium.copyWith(color: primaryText),
              ),
            ),
          ],
        ),
        if (account.disabled)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              AccountUi.until(account.disabledUntil),
              style: AppTextStyles.bodySmall.copyWith(color: secondaryText),
            ),
          ),
        if (account.disabled && account.reason != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            account.reason!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(color: primaryText),
          ),
          if (account.actorName != null)
            Text(
              account.actorName!,
              style: AppTextStyles.bodySmall.copyWith(color: secondaryText),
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
    final primaryText = isDark ? ReviewHudColors.text : AppColors.textPrimary;
    final secondaryText = isDark
        ? ReviewHudColors.textSecondary
        : AppColors.textSecondary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: isDark ? ReviewHudColors.cyan.withValues(alpha: 0.06) : null,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final identity = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    account.name.isEmpty ? AccountStrings.missing : account.name,
                    style: AppTextStyles.headingSmall.copyWith(
                      color: primaryText,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    AccountStrings.role(account.role),
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 11,
                      color: isDark ? ReviewHudColors.cyan : secondaryText,
                    ),
                  ),
                  if (account.role == 'customer') ...[
                    Text(
                      AccountStrings.customerKindLabel(account.customerType),
                      style: AppTextStyles.labelMedium.copyWith(
                        color: primaryText,
                      ),
                    ),
                    if (account.businessName != null)
                      Text(
                        account.businessName!,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: primaryText,
                        ),
                      ),
                    if (account.businessTaxCode != null)
                      Text(
                        '${AccountStrings.businessTaxCode}: ${account.businessTaxCode}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: secondaryText,
                        ),
                      ),
                  ],
                  if (account.email?.isNotEmpty == true)
                    Text(
                      account.email!,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: secondaryText,
                      ),
                    ),
                  if (account.phone?.isNotEmpty == true)
                    Text(
                      account.phone!,
                      style: AppTextStyles.bodySmall.copyWith(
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
