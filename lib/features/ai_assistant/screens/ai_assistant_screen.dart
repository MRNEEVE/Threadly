import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/threadly_logo.dart';
import '../providers/ai_provider.dart';

class AIAssistantScreen extends ConsumerStatefulWidget {
  const AIAssistantScreen({super.key});

  @override
  ConsumerState<AIAssistantScreen> createState() => _AIAssistantScreenState();
}

class _AIAssistantScreenState extends ConsumerState<AIAssistantScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _insightsPanelExpanded = true;

  static const List<String> _quickPrompts = [
    "Today's sales summary",
    'Products low on stock',
    'Suggest items under PKR 5,000',
    'Top selling categories',
    'Tips to increase sales',
  ];

  static const List<({IconData icon, String title, String desc, String prompt})>
      _starterTopics = [
    (
      icon: Icons.trending_up_rounded,
      title: 'Sales & Revenue Summary',
      desc: 'View recent revenue trends and top-selling items.',
      prompt: 'Give me a brief summary of my recent sales and top selling products.',
    ),
    (
      icon: Icons.inventory_2_outlined,
      title: 'Low Stock Check',
      desc: 'Identify suits, kurtas & fabrics running low.',
      prompt: 'Which products currently have low stock and need to be reordered?',
    ),
    (
      icon: Icons.checkroom_outlined,
      title: 'Product Description',
      desc: 'Generate customer-ready apparel descriptions.',
      prompt: 'Write an attractive product description for a premium 3-piece embroidered suit.',
    ),
    (
      icon: Icons.lightbulb_outline_rounded,
      title: 'Store Advice & Expenses',
      desc: 'Tips to manage boutique expenses & grow margins.',
      prompt: 'Give me practical tips to reduce store expenses and improve profit margins.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(aiProvider.notifier).loadInsightsAndPredictions();
    });
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _inputCtrl.clear();
    await ref.read(aiProvider.notifier).sendMessage(trimmed);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(aiProvider);

    // Auto-scroll when messages update
    if (state.messages.isNotEmpty) {
      _scrollToBottom();
    }

    return Scaffold(
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).appBarTheme.backgroundColor,
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.borderDark
                      : AppColors.borderLight,
                ),
              ),
            ),
            child: Row(
              children: [
                ThreadlyLogo(
                  size: 22,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Threadly AI',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14)),
                      Text('Restock, forecast & store assistant',
                          style: TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondaryLight)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                  tooltip: 'Refresh Insights',
                  onPressed: () =>
                      ref.read(aiProvider.notifier).loadInsightsAndPredictions(),
                ),
                IconButton(
                  icon: const Icon(Icons.restart_alt_rounded, size: 20),
                  tooltip: 'Reset Chat',
                  onPressed: () => ref.read(aiProvider.notifier).resetChat(),
                ),
              ],
            ),
          ),
          // ── Insights Panel ──────────────────────────────────────────
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            child: _insightsPanelExpanded
                ? _InsightsPanel(
                    insights: state.insights,
                    isLoading: state.isLoadingInsights,
                    onCollapse: () =>
                        setState(() => _insightsPanelExpanded = false),
                  )
                : GestureDetector(
                    onTap: () =>
                        setState(() => _insightsPanelExpanded = true),
                    child: Container(
                      width: double.infinity,
                      color: AppColors.mintSoft,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.insights_rounded,
                              size: 16, color: AppColors.forestMuted),
                          const SizedBox(width: 8),
                          Text(
                            '${state.insights.length} insight(s)',
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.forestMuted,
                                fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          const Icon(Icons.expand_more_rounded,
                              size: 16, color: AppColors.forestMuted),
                        ],
                      ),
                    ),
                  ),
          ),

          // ── Quick Prompts ───────────────────────────────────────────
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _quickPrompts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ActionChip(
                label: Text(_quickPrompts[i],
                    style: const TextStyle(fontSize: 11)),
                onPressed: () => _send(_quickPrompts[i]),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),

          const Divider(height: 1),

          // ── Chat Messages + Starter Topics ──────────────────────────
          Expanded(
            child: ListView(
              controller: _scrollCtrl,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              children: [
                if (state.messages.length <= 1) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount:
                            MediaQuery.sizeOf(context).width >= 680 ? 2 : 1,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        mainAxisExtent: 86,
                      ),
                      itemCount: _starterTopics.length,
                      itemBuilder: (_, i) {
                        final t = _starterTopics[i];
                        return Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _send(t.prompt),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: AppColors.mintSoft,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(t.icon,
                                        size: 20, color: AppColors.forestDark),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(t.title,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13)),
                                        Text(
                                          t.desc,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textSecondaryLight,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.arrow_forward_ios_rounded,
                                      size: 13,
                                      color: AppColors.textSecondaryLight),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                ...state.messages.map((msg) => _ChatBubble(message: msg)),
                if (state.isTyping) const _TypingIndicator(),
              ],
            ),
          ),

          // ── Input Row ───────────────────────────────────────────────
          Container(
            padding: EdgeInsets.only(
              left: 12,
              right: 12,
              top: 8,
              bottom: MediaQuery.viewInsetsOf(context).bottom + 8,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).appBarTheme.backgroundColor,
              border: Border(
                  top: BorderSide(color: AppColors.borderLight)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputCtrl,
                    minLines: 1,
                    maxLines: 4,
                    enabled: !state.isTyping,
                    decoration: const InputDecoration(
                      hintText: 'Ask about your store...',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (v) => _send(v),
                    textInputAction: TextInputAction.send,
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 22,
                  backgroundColor: state.isTyping
                      ? AppColors.borderLight
                      : AppColors.forestDark,
                  child: IconButton(
                    icon: const Icon(Icons.send_rounded,
                        color: Colors.white, size: 18),
                    onPressed: state.isTyping
                        ? null
                        : () => _send(_inputCtrl.text),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Insights Panel ────────────────────────────────────────────────────────

class _InsightsPanel extends StatelessWidget {
  const _InsightsPanel({
    required this.insights,
    required this.isLoading,
    required this.onCollapse,
  });

  final List<AIInsightItem> insights;
  final bool isLoading;
  final VoidCallback onCollapse;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.mintSoft,
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.insights_rounded,
                  size: 15, color: AppColors.forestMuted),
              const SizedBox(width: 6),
              const Text('AI Insights',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forestMuted)),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.expand_less_rounded,
                    size: 16, color: AppColors.forestMuted),
                onPressed: onCollapse,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(
                  child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (insights.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text(
                'AI insights will appear after you add sales data.',
                style: TextStyle(
                    fontSize: 11, color: AppColors.textSecondaryLight),
              ),
            )
          else
            SizedBox(
              height: 72,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: insights.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => _InsightCard(insight: insights[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.insight});
  final AIInsightItem insight;

  Color get _borderColor {
    switch (insight.severity) {
      case 'high':
        return AppColors.danger;
      case 'medium':
        return AppColors.warning;
      default:
        return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(10),
        border: Border(left: BorderSide(color: _borderColor, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            insight.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
          ),
          Text(
            insight.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 10, color: AppColors.textSecondaryLight),
          ),
        ],
      ),
    );
  }
}

// ── Chat Bubble ───────────────────────────────────────────────────────────

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';
    final timeStr = DateFormat('HH:mm').format(message.timestamp);

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            const ThreadlyLogo(size: 22, color: AppColors.forestDark),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.75),
                  decoration: BoxDecoration(
                    color: isUser
                        ? AppColors.forestDark
                        : Theme.of(context).cardTheme.color,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 0),
                      bottomRight: Radius.circular(isUser ? 0 : 16),
                    ),
                    border: isUser
                        ? null
                        : Border.all(color: AppColors.borderLight),
                  ),
                  child: SelectableText(
                    message.content,
                    style: TextStyle(
                      color: isUser
                          ? Colors.white
                          : Theme.of(context).textTheme.bodyMedium?.color,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      timeStr,
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textSecondaryLight),
                    ),
                    if (!isUser) ...[
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          Clipboard.setData(
                              ClipboardData(text: message.content));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Copied response to clipboard'),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        },
                        child: const Icon(Icons.copy_rounded,
                            size: 13, color: AppColors.textSecondaryLight),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (isUser) const SizedBox(width: 6),
        ],
      ),
    );
  }
}

// ── Typing Indicator ──────────────────────────────────────────────────────

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const ThreadlyLogo(size: 22, color: AppColors.forestDark),
          const SizedBox(width: 6),
          Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                return AnimatedBuilder(
                  animation: _ctrl,
                  builder: (_, _) {
                    final phase = (_ctrl.value - i * 0.15).clamp(0.0, 1.0);
                    final opacity = (0.3 + 0.7 * (phase < 0.5
                        ? phase / 0.5
                        : 1 - (phase - 0.5) / 0.5));
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Opacity(
                        opacity: opacity,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.forestMuted,
                          ),
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
