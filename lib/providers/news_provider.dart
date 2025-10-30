import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import '../data/article_repository.dart';
import '../data/mock_data.dart';
import '../models/database_article.dart';
import '../services/news_api_service.dart';
import '../utils/api_exception.dart';
import '../services/env_service.dart';

// 状态类
class NewsState {
  final List<DatabaseArticle> articles;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final bool hasMore;
  final int currentPage;
  final bool isRefreshing;

  const NewsState({
    this.articles = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.hasMore = true,
    this.currentPage = 1,
    this.isRefreshing = false,
  });

  NewsState copyWith({
    List<DatabaseArticle>? articles,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    bool? hasMore,
    int? currentPage,
    bool? isRefreshing,
  }) {
    return NewsState(
      articles: articles ?? this.articles,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error ?? this.error,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NewsState &&
          runtimeType == other.runtimeType &&
          articles == other.articles &&
          isLoading == other.isLoading &&
          isLoadingMore == other.isLoadingMore &&
          error == other.error &&
          hasMore == other.hasMore &&
          currentPage == other.currentPage &&
          isRefreshing == other.isRefreshing;

  @override
  int get hashCode =>
      articles.hashCode ^
      isLoading.hashCode ^
      isLoadingMore.hashCode ^
      error.hashCode ^
      hasMore.hashCode ^
      currentPage.hashCode ^
      isRefreshing.hashCode;
}

// 状态控制器类
class NewsController extends StateNotifier<NewsState> {
  final ArticleRepository _repository;
  final NewsApiService _apiService;

  NewsController(this._repository, this._apiService) : super(const NewsState());

  // 初始化加载新闻
  Future<void> loadNews({bool forceRefresh = false}) async {
    if (state.isLoading || (state.isRefreshing && !forceRefresh)) return;

    try {
      state = state.copyWith(
        isLoading: !forceRefresh,
        isRefreshing: forceRefresh,
        error: null,
      );

      debugPrint('🔄 开始加载新闻，强制刷新: $forceRefresh');

      if (forceRefresh) {
        // 强制刷新时优先调用API
        debugPrint('🌐 强制刷新：优先调用API获取最新数据');
        await _fetchNewsFromApi(refresh: forceRefresh);
      } else {
        // 普通加载时先加载本地数据
        final localArticles = await _repository.getArticles(limit: 30);
        debugPrint('📱 加载本地数据: ${localArticles.length} 条');

        state = state.copyWith(
          articles: localArticles,
          isLoading: false,
        );

        // 然后尝试从API获取最新数据
        await _fetchNewsFromApi(refresh: forceRefresh);
      }

    } catch (e) {
      debugPrint('❌ 加载新闻失败: $e');

      // 如果本地数据为空且API失败，加载假数据
      if (state.articles.isEmpty) {
        debugPrint('🎭 本地数据为空，加载假数据');
        await _loadMockData();
      }

      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        error: e is ApiException ? e.message : '加载新闻失败',
      );
    }
  }

  // 加载更多新闻
  Future<void> loadMoreNews() async {
    if (state.isLoadingMore || !state.hasMore || state.isLoading) return;

    try {
      state = state.copyWith(isLoadingMore: true);

      final nextPage = state.currentPage + 1;
      final newsResponse = await _apiService.getTechnologyNews(
        pageSize: 30,
        page: nextPage,
      );

      if (newsResponse.isSuccess && newsResponse.articles.isNotEmpty) {
        await _repository.saveArticles(newsResponse.articles);

        final newArticles = await _repository.getArticles(
          limit: (nextPage * 30) + 30,
        );

        state = state.copyWith(
          articles: newArticles,
          isLoadingMore: false,
          currentPage: nextPage,
          hasMore: newsResponse.articles.length == 30,
        );
      } else {
        state = state.copyWith(
          isLoadingMore: false,
          hasMore: false,
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoadingMore: false,
        error: e is ApiException ? e.message : '加载更多新闻失败',
      );
    }
  }

  // 刷新新闻
  Future<void> refreshNews() async {
    await loadNews(forceRefresh: true);
  }

  // 切换收藏状态
  Future<void> toggleBookmark(int articleId) async {
    try {
      await _repository.toggleBookmark(articleId);

      final updatedArticles = state.articles.map((article) {
        if (article.id == articleId) {
          return article.copyWith(isBookmarked: !article.isBookmarked);
        }
        return article;
      }).toList();

      state = state.copyWith(articles: updatedArticles);
    } catch (e) {
      state = state.copyWith(error: '操作失败');
    }
  }

  // 标记为已读
  Future<void> markAsRead(int articleId) async {
    try {
      await _repository.markAsRead(articleId);

      final updatedArticles = state.articles.map((article) {
        if (article.id == articleId) {
          return article.copyWith(isRead: true);
        }
        return article;
      }).toList();

      state = state.copyWith(articles: updatedArticles);
    } catch (e) {
      // 静默处理错误，不影响用户体验
    }
  }

  // 搜索新闻
  Future<void> searchNews(String query) async {
    if (query.trim().isEmpty) {
      await loadNews();
      return;
    }

    try {
      state = state.copyWith(isLoading: true, error: null);

      final searchResults = await _repository.searchArticles(query);

      state = state.copyWith(
        articles: searchResults,
        isLoading: false,
        hasMore: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e is ApiException ? e.message : '搜索失败',
      );
    }
  }

  // 获取收藏的新闻
  Future<void> getBookmarkedNews() async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      final bookmarkedArticles = await _repository.getBookmarkedArticles();

      state = state.copyWith(
        articles: bookmarkedArticles,
        isLoading: false,
        hasMore: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e is ApiException ? e.message : '获取收藏新闻失败',
      );
    }
  }

  // 清除错误
  void clearError() {
    state = state.copyWith(error: null);
  }

  // 私有方法：从API获取新闻
  Future<void> _fetchNewsFromApi({bool refresh = false}) async {
    debugPrint('🌐 开始从API获取新闻，刷新模式: $refresh');

    try {
      final newsResponse = await _apiService.getTechnologyNews(
        pageSize: 30,
        page: 1,
      );

      debugPrint('📡 API响应状态: ${newsResponse.isSuccess}');
      debugPrint('📰 API返回文章数量: ${newsResponse.articles.length}');

      if (newsResponse.isSuccess && newsResponse.articles.isNotEmpty) {
        await _repository.syncArticles(newsResponse.articles);
        debugPrint('💾 API数据已同步到本地数据库');

        final updatedArticles = await _repository.getArticles(limit: 30);
        debugPrint('📱 更新后本地文章数量: ${updatedArticles.length}');

        state = state.copyWith(
          articles: updatedArticles,
          isRefreshing: false,
          hasMore: newsResponse.articles.length == 30,
        );

        debugPrint('✅ API数据加载完成');
      } else {
        debugPrint('⚠️ API返回空数据或失败');
      }
    } catch (e) {
      debugPrint('💥 API获取新闻失败: $e');

      // 如果已经有本地数据，不显示API错误
      if (state.articles.isEmpty) {
        debugPrint('📭 本地无数据，重新抛出异常');
        rethrow;
      } else {
        debugPrint('📱 本地有数据，静默处理API错误');
      }
    }
  }

  // 私有方法：加载假数据
  Future<void> _loadMockData() async {
    try {
      final mockArticles = MockData.getMockArticles();
      await _repository.saveArticles(mockArticles);

      final localArticles = await _repository.getArticles(limit: 30);

      state = state.copyWith(
        articles: localArticles,
        error: '使用演示数据，请检查网络连接',
      );
    } catch (e) {
      state = state.copyWith(
        error: '无法加载演示数据',
      );
    }
  }
}

// 提供者定义
final articleRepositoryProvider = Provider<ArticleRepository>((ref) {
  return ArticleRepository();
});

final newsApiServiceProvider = Provider<NewsApiService>((ref) {
  return NewsApiService();
});

final newsControllerProvider = StateNotifierProvider<NewsController, NewsState>((ref) {
  final repository = ref.watch(articleRepositoryProvider);
  final apiService = ref.watch(newsApiServiceProvider);
  return NewsController(repository, apiService);
});

// 便捷提供者
final newsProvider = Provider<List<DatabaseArticle>>((ref) {
  return ref.watch(newsControllerProvider).articles;
});

final isLoadingProvider = Provider<bool>((ref) {
  return ref.watch(newsControllerProvider).isLoading;
});

final errorProvider = Provider<String?>((ref) {
  return ref.watch(newsControllerProvider).error;
});

final hasMoreProvider = Provider<bool>((ref) {
  return ref.watch(newsControllerProvider).hasMore;
});