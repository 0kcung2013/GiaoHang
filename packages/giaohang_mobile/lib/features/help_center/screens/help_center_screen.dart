import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/mobile_app_role.dart';
import '../../assistant/screens/assistant_chat_screen.dart';
import '../../assistant/widgets/assistant_brand_icon.dart';
import '../data/help_topics.dart';
import '../help_center_strings.dart';
import '../widgets/help_chat_card.dart';
import '../widgets/business_contact_card.dart';
import '../widgets/help_topic_tile.dart';
import 'support_order_picker_screen.dart';
import 'general_support_chat_screen.dart';
import 'support_rag_screen.dart';

class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({
    required this.role,
    this.onChat,
    this.sourceScreen,
    super.key,
  });

  final MobileAppRole role;
  final VoidCallback? onChat;
  final String? sourceScreen;

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  bool get _showAssistant =>
      kIsWeb &&
      const bool.fromEnvironment('GIAOHANG_LOCAL_RAG') &&
      widget.role == MobileAppRole.customer &&
      const {'localhost', '127.0.0.1'}.contains(Uri.base.host);

  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _chat() {
    if (widget.onChat != null) {
      widget.onChat!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GeneralSupportChatScreen(role: widget.role),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topics = helpTopicsFor(
      widget.role,
    ).where((topic) => topic.matches(_query)).toList();
    return Scaffold(
      backgroundColor: MobileUiStyle.of(context).bgLight,
      appBar: AppBar(
        title: Text(
          HelpCenterStrings.title,
          style: AppTextStyles.headingMedium,
        ),
        backgroundColor: MobileUiStyle.of(context).bgCard,
        surfaceTintColor: MobileUiStyle.of(context).bgCard,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              key: const PageStorageKey('help-center-scroll'),
              padding: const EdgeInsets.all(AppSpacing.screenH),
              children: [
                if (_showAssistant) ...[
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => SupportRagScreen(onSupport: _chat),
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.auto_awesome_outlined),
                    label: const Text(HelpCenterStrings.assistant),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                HelpChatCard(onChat: _chat),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Material(
                        color: MobileUiStyle.of(context).bgCard,
                        shape: RoundedRectangleBorder(
                          borderRadius: MobileUiStyle.of(context).radius.lg,
                          side: BorderSide(
                            color: MobileUiStyle.of(context).accentLight,
                          ),
                        ),
                        child: InkWell(
                          key: const Key('help-center-ai-assistant'),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => AssistantChatScreen(
                                role: widget.role,
                                screenContext:
                                    widget.sourceScreen ?? 'help_center',
                              ),
                            ),
                          ),
                          borderRadius: MobileUiStyle.of(context).radius.lg,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.md,
                            ),
                            child: Row(
                              children: [
                                const AssistantBrandIcon(
                                  size: 36,
                                  elevated: true,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    HelpCenterStrings.assistant,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.labelMedium.copyWith(
                                      color: MobileUiStyle.of(context).primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Material(
                        color: MobileUiStyle.of(context).bgCard,
                        shape: RoundedRectangleBorder(
                          borderRadius: MobileUiStyle.of(context).radius.lg,
                          side: BorderSide(
                            color: MobileUiStyle.of(context).border,
                          ),
                        ),
                        child: InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  SupportOrderPickerScreen(role: widget.role),
                            ),
                          ),
                          borderRadius: MobileUiStyle.of(context).radius.lg,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.md,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: MobileUiStyle.of(context).bgLight,
                                    borderRadius: BorderRadius.circular(11),
                                    border: Border.all(
                                      color: MobileUiStyle.of(context).border,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.inventory_2_outlined,
                                    size: 19,
                                    color: MobileUiStyle.of(context).primary,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    HelpCenterStrings.orderSupport,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.labelMedium.copyWith(
                                      color: MobileUiStyle.of(context).primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl2),
                Text(
                  HelpCenterStrings.questions,
                  style: AppTextStyles.headingMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  key: const Key('help-center-search'),
                  controller: _search,
                  onChanged: (value) => setState(() => _query = value),
                  style: AppTextStyles.bodyMedium,
                  decoration: InputDecoration(
                    labelText: HelpCenterStrings.search,
                    labelStyle: AppTextStyles.bodyMedium.copyWith(
                      color: MobileUiStyle.of(context).textSecondary,
                    ),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: HelpCenterStrings.clearSearch,
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                    filled: true,
                    fillColor: MobileUiStyle.of(context).bgCard,
                    border: OutlineInputBorder(
                      borderRadius: MobileUiStyle.of(context).radius.md,
                      borderSide: BorderSide(
                        color: MobileUiStyle.of(context).border,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: MobileUiStyle.of(context).radius.md,
                      borderSide: BorderSide(
                        color: MobileUiStyle.of(context).border,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: MobileUiStyle.of(context).radius.md,
                      borderSide: BorderSide(
                        color: MobileUiStyle.of(context).borderFocus,
                      ),
                    ),
                  ),
                ),
                if (topics.isEmpty) ...[
                  const SizedBox(height: AppSpacing.xl2),
                  Icon(
                    Icons.search_off_rounded,
                    color: MobileUiStyle.of(context).textSecondary,
                    size: 32,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    HelpCenterStrings.noResults,
                    style: AppTextStyles.headingSmall,
                  ),
                  Text(
                    HelpCenterStrings.noResultsHint,
                    style: AppTextStyles.bodyMedium,
                  ),
                ],
                for (var i = 0; i < topics.length; i++) ...[
                  if (i == 0 || topics[i].group != topics[i - 1].group) ...[
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      topics[i].group,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: MobileUiStyle.of(context).textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  HelpTopicTile(topic: topics[i], onChat: _chat),
                ],
                const BusinessContactCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
