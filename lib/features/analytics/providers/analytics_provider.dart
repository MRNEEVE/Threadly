import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

class DemandPoint {
  const DemandPoint({
    required this.label,
    this.actual,
    required this.predicted,
    required this.lowerBound,
    required this.upperBound,
    required this.revenuePredicted,
    required this.isForecast,
  });

  final String label;
  final double? actual;
  final double predicted;
  final double lowerBound;
  final double upperBound;
  final double revenuePredicted;
  final bool isForecast;

  factory DemandPoint.fromJson(Map<String, dynamic> json) {
    return DemandPoint(
      label: (json['month'] ?? '').toString(),
      actual: json['actual'] != null ? (json['actual'] as num).toDouble() : null,
      predicted: (json['predicted'] as num?)?.toDouble() ?? 0.0,
      lowerBound: (json['lowerBound'] as num?)?.toDouble() ?? 0.0,
      upperBound: (json['upperBound'] as num?)?.toDouble() ?? 0.0,
      revenuePredicted: (json['revenuePredicted'] as num?)?.toDouble() ?? 0.0,
      isForecast: json['isForecast'] == true,
    );
  }
}

class CategoryTrend {
  const CategoryTrend({
    required this.name,
    required this.demand,
    required this.predictedUnits,
    required this.projectedRevenue,
    required this.growthPct,
    required this.stockCount,
    required this.productCount,
  });

  final String name;
  final double demand;
  final int predictedUnits;
  final double projectedRevenue;
  final double growthPct;
  final int stockCount;
  final int productCount;

  factory CategoryTrend.fromJson(Map<String, dynamic> json) {
    return CategoryTrend(
      name: (json['name'] ?? 'Other').toString(),
      demand: (json['demand'] as num?)?.toDouble() ?? 0.0,
      predictedUnits: (json['predictedUnits'] as num?)?.toInt() ?? 0,
      projectedRevenue: (json['projectedRevenue'] as num?)?.toDouble() ?? 0.0,
      growthPct: (json['growthPct'] as num?)?.toDouble() ?? 0.0,
      stockCount: (json['stockCount'] as num?)?.toInt() ?? 0,
      productCount: (json['productCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class StockoutRisk {
  const StockoutRisk({
    required this.id,
    required this.name,
    required this.category,
    required this.currentStock,
    required this.price,
    required this.dailyVelocity,
    required this.daysRemaining,
    required this.riskLevel,
    required this.recommendedReorder,
    required this.suggestedBudget,
  });

  final String id;
  final String name;
  final String category;
  final int currentStock;
  final double price;
  final double dailyVelocity;
  final int daysRemaining;
  final String riskLevel;
  final int recommendedReorder;
  final double suggestedBudget;

  factory StockoutRisk.fromJson(Map<String, dynamic> json) {
    return StockoutRisk(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? 'General').toString(),
      currentStock: (json['currentStock'] as num?)?.toInt() ?? 0,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      dailyVelocity: (json['dailyVelocity'] as num?)?.toDouble() ?? 0.0,
      daysRemaining: (json['daysRemaining'] as num?)?.toInt() ?? 0,
      riskLevel: (json['riskLevel'] ?? 'Low').toString(),
      recommendedReorder: (json['recommendedReorder'] as num?)?.toInt() ?? 10,
      suggestedBudget: (json['suggestedBudget'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class PredictionKpis {
  const PredictionKpis({
    this.expectedRevenue = 0,
    this.expectedRevenueFormatted = 'Rs. 0',
    this.growthRate = 0,
    this.highestDemandCategory = 'N/A',
    this.categoryGrowth = 0,
    this.confidenceScore = 0,
    this.modelAccuracy = 0,
    this.totalPredictedUnits = 0,
    this.criticalStockoutsCount = 0,
  });

  final double expectedRevenue;
  final String expectedRevenueFormatted;
  final double growthRate;
  final String highestDemandCategory;
  final double categoryGrowth;
  final double confidenceScore;
  final double modelAccuracy;
  final int totalPredictedUnits;
  final int criticalStockoutsCount;

  factory PredictionKpis.fromJson(Map<String, dynamic> json) {
    return PredictionKpis(
      expectedRevenue: (json['expectedRevenue'] as num?)?.toDouble() ?? 0.0,
      expectedRevenueFormatted:
          (json['expectedRevenueFormatted'] ?? 'Rs. 0').toString(),
      growthRate: (json['growthRate'] as num?)?.toDouble() ?? 0.0,
      highestDemandCategory:
          (json['highestDemandCategory'] ?? 'N/A').toString(),
      categoryGrowth: (json['categoryGrowth'] as num?)?.toDouble() ?? 0.0,
      confidenceScore: (json['confidenceScore'] as num?)?.toDouble() ?? 0.0,
      modelAccuracy: (json['modelAccuracy'] as num?)?.toDouble() ?? 0.0,
      totalPredictedUnits: (json['totalPredictedUnits'] as num?)?.toInt() ?? 0,
      criticalStockoutsCount:
          (json['criticalStockoutsCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class PredictionsState {
  const PredictionsState({
    this.isLoading = false,
    this.isUpdatingModel = false,
    this.isExplaining = false,
    this.horizon = 30,
    this.category = 'all',
    this.sensitivity = 'balanced',
    this.metricView = 'units', // 'units' | 'revenue'
    this.mlSource = 'node-fallback',
    this.algorithm = '',
    this.kpis = const PredictionKpis(),
    this.demandData = const [],
    this.categoryData = const [],
    this.stockoutRisks = const [],
    this.categoriesList = const ['all'],
    this.explanation = '',
    this.error,
  });

  final bool isLoading;
  final bool isUpdatingModel;
  final bool isExplaining;
  final int horizon;
  final String category;
  final String sensitivity;
  final String metricView;
  final String mlSource;
  final String algorithm;
  final PredictionKpis kpis;
  final List<DemandPoint> demandData;
  final List<CategoryTrend> categoryData;
  final List<StockoutRisk> stockoutRisks;
  final List<String> categoriesList;
  final String explanation;
  final String? error;

  PredictionsState copyWith({
    bool? isLoading,
    bool? isUpdatingModel,
    bool? isExplaining,
    int? horizon,
    String? category,
    String? sensitivity,
    String? metricView,
    String? mlSource,
    String? algorithm,
    PredictionKpis? kpis,
    List<DemandPoint>? demandData,
    List<CategoryTrend>? categoryData,
    List<StockoutRisk>? stockoutRisks,
    List<String>? categoriesList,
    String? explanation,
    String? error,
    bool clearError = false,
  }) {
    return PredictionsState(
      isLoading: isLoading ?? this.isLoading,
      isUpdatingModel: isUpdatingModel ?? this.isUpdatingModel,
      isExplaining: isExplaining ?? this.isExplaining,
      horizon: horizon ?? this.horizon,
      category: category ?? this.category,
      sensitivity: sensitivity ?? this.sensitivity,
      metricView: metricView ?? this.metricView,
      mlSource: mlSource ?? this.mlSource,
      algorithm: algorithm ?? this.algorithm,
      kpis: kpis ?? this.kpis,
      demandData: demandData ?? this.demandData,
      categoryData: categoryData ?? this.categoryData,
      stockoutRisks: stockoutRisks ?? this.stockoutRisks,
      categoriesList: categoriesList ?? this.categoriesList,
      explanation: explanation ?? this.explanation,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class PredictionsNotifier extends StateNotifier<PredictionsState> {
  PredictionsNotifier() : super(const PredictionsState());

  Future<void> loadPredictions({
    int? horizon,
    String? category,
    String? sensitivity,
  }) async {
    final nextH = horizon ?? state.horizon;
    final nextCat = category ?? state.category;
    final nextSens = sensitivity ?? state.sensitivity;

    state = state.copyWith(
      isLoading: true,
      horizon: nextH,
      category: nextCat,
      sensitivity: nextSens,
      clearError: true,
    );

    try {
      final res = await ApiClient.get(
        '/api/ai/predictions',
        queryParameters: {
          'horizon': nextH,
          'category': nextCat,
          'sensitivity': nextSens,
        },
      ) as Map<String, dynamic>;

      final kpisJson = (res['kpis'] as Map<String, dynamic>? ?? const {});
      final metaJson = (res['modelMeta'] as Map<String, dynamic>? ?? const {});
      final demandList = (res['demandData'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(DemandPoint.fromJson)
          .toList();
      final catList = (res['categoryData'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(CategoryTrend.fromJson)
          .toList();
      final risksList = (res['stockoutRisks'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(StockoutRisk.fromJson)
          .toList();
      final cats = (res['categoriesList'] as List<dynamic>? ?? ['all'])
          .map((e) => e.toString())
          .toList();

      state = state.copyWith(
        isLoading: false,
        mlSource: (res['mlSource'] ?? 'node-fallback').toString(),
        algorithm: (metaJson['algorithm'] ?? '').toString(),
        kpis: PredictionKpis.fromJson(kpisJson),
        demandData: demandList,
        categoryData: catList,
        stockoutRisks: risksList,
        categoriesList: cats.isEmpty ? const ['all'] : cats,
      );
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void setMetricView(String view) => state = state.copyWith(metricView: view);

  Future<String?> updateModel() async {
    state = state.copyWith(isUpdatingModel: true);
    try {
      await ApiClient.post('/api/ai/predictions/update-model', data: {});
      await loadPredictions();
      state = state.copyWith(isUpdatingModel: false);
      return null;
    } on ApiException catch (e) {
      state = state.copyWith(isUpdatingModel: false);
      return e.message;
    } catch (e) {
      state = state.copyWith(isUpdatingModel: false);
      return e.toString();
    }
  }

  Future<String> explainWithAI() async {
    state = state.copyWith(isExplaining: true);
    try {
      final res = await ApiClient.post(
        '/api/ai/predictions/explain',
        data: {
          'forecastData': {
            'kpis': {
              'expectedRevenue': state.kpis.expectedRevenue,
              'growthRate': state.kpis.growthRate,
              'highestDemandCategory': state.kpis.highestDemandCategory,
              'confidenceScore': state.kpis.confidenceScore,
            },
            'demandData': state.demandData
                .take(6)
                .map((d) => {
                      'month': d.label,
                      'actual': d.actual,
                      'predicted': d.predicted,
                      'revenuePredicted': d.revenuePredicted,
                    })
                .toList(),
            'categoryData': state.categoryData
                .map((c) => {
                      'name': c.name,
                      'predictedUnits': c.predictedUnits,
                      'projectedRevenue': c.projectedRevenue,
                    })
                .toList(),
            'stockoutRisks': state.stockoutRisks
                .take(5)
                .map((r) => {
                      'name': r.name,
                      'currentStock': r.currentStock,
                      'daysRemaining': r.daysRemaining,
                      'riskLevel': r.riskLevel,
                    })
                .toList(),
          },
        },
      ) as Map<String, dynamic>;

      final text = (res['explanation'] ?? 'No explanation returned.').toString();
      state = state.copyWith(isExplaining: false, explanation: text);
      return text;
    } on ApiException catch (e) {
      state = state.copyWith(isExplaining: false);
      return 'Unable to generate AI explanation: ${e.message}';
    } catch (e) {
      state = state.copyWith(isExplaining: false);
      return 'Unable to reach AI explainer.';
    }
  }

  Future<String?> quickRestock(String productId, int newStock) async {
    try {
      await ApiClient.put(
        '/api/inventory/update-stock',
        data: {'productId': productId, 'stock': newStock},
      );
      await loadPredictions();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }
}

final predictionsProvider =
    StateNotifierProvider<PredictionsNotifier, PredictionsState>((ref) {
  return PredictionsNotifier();
});
