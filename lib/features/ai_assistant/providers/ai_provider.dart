import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

class ChatMessage {
  const ChatMessage({
    required this.role,
    required this.content,
    required this.timestamp,
  });

  final String role; // 'user' | 'assistant'
  final String content;
  final DateTime timestamp;
}

class AIInsightItem {
  const AIInsightItem({
    required this.title,
    required this.description,
    required this.type,
    required this.severity,
    required this.action,
  });

  final String title;
  final String description;
  final String type;
  final String severity;
  final String action;

  factory AIInsightItem.fromJson(Map<String, dynamic> json) {
    return AIInsightItem(
      title: (json['title'] ?? 'Store Insight').toString(),
      description: (json['description'] ?? '').toString(),
      type: (json['type'] ?? 'info').toString(),
      severity: (json['severity'] ?? 'medium').toString(),
      action: (json['action'] ?? '').toString(),
    );
  }
}

class AIState {
  const AIState({
    this.messages = const [],
    this.isTyping = false,
    this.isLoadingInsights = false,
    this.insights = const [],
    this.predictions,
    this.error,
  });

  final List<ChatMessage> messages;
  final bool isTyping;
  final bool isLoadingInsights;
  final List<AIInsightItem> insights;
  final Map<String, dynamic>? predictions;
  final String? error;

  AIState copyWith({
    List<ChatMessage>? messages,
    bool? isTyping,
    bool? isLoadingInsights,
    List<AIInsightItem>? insights,
    Map<String, dynamic>? predictions,
    String? error,
    bool clearError = false,
  }) {
    return AIState(
      messages: messages ?? this.messages,
      isTyping: isTyping ?? this.isTyping,
      isLoadingInsights: isLoadingInsights ?? this.isLoadingInsights,
      insights: insights ?? this.insights,
      predictions: predictions ?? this.predictions,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AINotifier extends StateNotifier<AIState> {
  AINotifier()
      : super(
          AIState(
            messages: [
              ChatMessage(
                role: 'assistant',
                content:
                    "Assalam-o-Alaikum! I'm your Threadly AI Store Assistant. Ask me about restock recommendations, demand forecasting, today's sales, or product copywriting.",
                timestamp: DateTime.now(),
              ),
            ],
          ),
        );

  Future<void> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || state.isTyping) return;

    final userMsg = ChatMessage(
      role: 'user',
      content: trimmed,
      timestamp: DateTime.now(),
    );

    final historyPayload = state.messages
        .skip(1)
        .toList()
        .reversed
        .take(6)
        .toList()
        .reversed
        .map((m) => {'role': m.role, 'content': m.content})
        .toList();

    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isTyping: true,
      clearError: true,
    );

    try {
      final data = await ApiClient.post(
        '/api/ai/chat',
        data: {
          'message': trimmed,
          'history': historyPayload,
        },
      ) as Map<String, dynamic>;

      final reply =
          (data['reply'] ?? 'Unable to generate a response right now.').toString();
      state = state.copyWith(
        isTyping: false,
        messages: [
          ...state.messages,
          ChatMessage(
            role: 'assistant',
            content: reply,
            timestamp: DateTime.now(),
          ),
        ],
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        isTyping: false,
        messages: [
          ...state.messages,
          ChatMessage(
            role: 'assistant',
            content: 'Sorry, I encountered an error: ${e.message}',
            timestamp: DateTime.now(),
          ),
        ],
      );
    }
  }

  void resetChat() {
    state = state.copyWith(
      messages: [
        ChatMessage(
          role: 'assistant',
          content:
              "Assalam-o-Alaikum! I'm your Threadly AI Store Assistant. Ask me about restock recommendations, demand forecasting, today's sales, or product copywriting.",
          timestamp: DateTime.now(),
        ),
      ],
      isTyping: false,
      clearError: true,
    );
  }

  Future<void> loadInsightsAndPredictions() async {
    state = state.copyWith(isLoadingInsights: true, clearError: true);
    try {
      final results = await Future.wait([
        ApiClient.get('/api/ai/insights').catchError((_) => <String, dynamic>{}),
        ApiClient.get('/api/ai/predictions', queryParameters: {'horizon': 30})
            .catchError((_) => <String, dynamic>{}),
      ]);

      final insightsRes = results[0] as Map<String, dynamic>;
      final predictionsRes = results[1] as Map<String, dynamic>;

      final rawInsights = (insightsRes['insights'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AIInsightItem.fromJson)
          .toList();

      state = state.copyWith(
        isLoadingInsights: false,
        insights: rawInsights,
        predictions: predictionsRes.isEmpty ? null : predictionsRes,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingInsights: false,
        error: e.toString(),
      );
    }
  }
}

final aiProvider = StateNotifierProvider<AINotifier, AIState>((ref) {
  return AINotifier();
});
