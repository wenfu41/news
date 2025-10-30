import 'dart:async';
import 'scroll_manager.dart';
import 'bookmark_manager.dart';
import 'cache_manager.dart';
import '../models/database_article.dart';
import '../models/article.dart';
import '../models/source.dart';
import '../data/database_helper.dart';

/// 新闻内容管理器 - 整合滑动历史、收藏管理和缓存功能
class NewsContentManager {
  static final NewsContentManager _instance = NewsContentManager._internal();
  factory NewsContentManager() => _instance;
  NewsContentManager._internal();

  final ScrollManager _scrollManager = ScrollManager();
  final BookmarkManager _bookmarkManager = BookmarkManager();
  final CacheManager _cacheManager = CacheManager();
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  bool _isInitialized = false;

  /// 初始化所有管理器
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _scrollManager.initialize();
      _cacheManager.initialize();
      _isInitialized = true;
      print('新闻内容管理器初始化完成');
    } catch (e) {
      print('新闻内容管理器初始化失败: $e');
      rethrow;
    }
  }

  /// 确保已初始化
  void _ensureInitialized() {
    if (!_isInitialized) {
      throw StateError('新闻内容管理器未初始化，请先调用 initialize()');
    }
  }

  // =============== 滑动管理功能 ===============

  /// 向上滑动（查看历史）
  Future<DatabaseArticle?> scrollUp() async {
    _ensureInitialized();
    return await _scrollManager.scrollUp();
  }

  /// 向下滑动（加载新文章）
  Future<DatabaseArticle?> scrollDown() async {
    _ensureInitialized();
    return await _scrollManager.scrollDown();
  }

  /// 获取当前文章
  DatabaseArticle? get currentArticle => _scrollManager.currentArticle;

  /// 获取当前位置
  int get currentPosition => _scrollManager.currentPosition;

  /// 检查是否可以向上滑动
  bool get canScrollUp => _scrollManager.canScrollUp;

  /// 检查是否可以向下滑动
  bool get canScrollDown => _scrollManager.canScrollDown;

  /// 重置所有阅读位置
  Future<void> resetAllPositions() async {
    _ensureInitialized();
    await _scrollManager.resetAllPositions();
  }

  /// 获取滑动统计信息
  Map<String, int> getScrollStatistics() {
    _ensureInitialized();
    return _scrollManager.getScrollStatistics();
  }

  // =============== 收藏管理功能 ===============

  /// 切换文章收藏状态
  Future<bool> toggleBookmark(int articleId) async {
    _ensureInitialized();
    return await _bookmarkManager.toggleBookmark(articleId);
  }

  /// 获取所有收藏的文章
  Future<List<DatabaseArticle>> getBookmarkedArticles({
    int? limit,
    int? offset,
  }) async {
    _ensureInitialized();
    return await _bookmarkManager.getBookmarkedArticles(limit: limit, offset: offset);
  }

  /// 搜索收藏的文章
  Future<List<DatabaseArticle>> searchBookmarkedArticles(
    String query, {
    int? limit,
    int? offset,
  }) async {
    _ensureInitialized();
    return await _bookmarkManager.searchBookmarkedArticles(query, limit: limit, offset: offset);
  }

  /// 获取收藏统计信息
  Future<Map<String, dynamic>> getBookmarkStatistics() async {
    _ensureInitialized();
    return await _bookmarkManager.getBookmarkStatistics();
  }

  /// 按来源分组获取收藏
  Future<Map<String, List<DatabaseArticle>>> getBookmarkedArticlesBySource() async {
    _ensureInitialized();
    return await _bookmarkManager.getBookmarkedArticlesBySource();
  }

  /// 获取热门收藏来源
  Future<List<Map<String, dynamic>>> getTopBookmarkedSources(int limit) async {
    _ensureInitialized();
    return await _bookmarkManager.getTopBookmarkedSources(limit);
  }

  /// 批量取消收藏
  Future<int> batchUnbookmark(List<int> articleIds) async {
    _ensureInitialized();
    return await _bookmarkManager.batchUnbookmark(articleIds);
  }

  /// 批量收藏
  Future<int> batchBookmark(List<int> articleIds) async {
    _ensureInitialized();
    return await _bookmarkManager.batchBookmark(articleIds);
  }

  /// 导出收藏列表
  Future<List<Map<String, dynamic>>> exportBookmarks() async {
    _ensureInitialized();
    return await _bookmarkManager.exportBookmarks();
  }

  /// 检查文章是否收藏
  Future<bool> isBookmarked(int articleId) async {
    _ensureInitialized();
    return await _bookmarkManager.isBookmarked(articleId);
  }

  // =============== 缓存管理功能 ===============

  /// 添加新文章到缓存
  Future<int> cacheArticles(List<Article> articles) async {
    _ensureInitialized();

    // 转换Article为DatabaseArticle
    final databaseArticles = articles.map((article) {
      return DatabaseArticle(
        apiId: article.url, // 使用URL作为API ID
        title: article.title,
        description: article.description,
        content: article.content,
        author: article.author,
        sourceName: article.source.name,
        sourceId: article.source.id,
        url: article.url,
        imageUrl: article.urlToImage,
        publishedAt: article.publishedAt,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }).toList();

    return await _cacheManager.cacheArticles(databaseArticles);
  }

  /// 获取缓存的文章
  Future<List<DatabaseArticle>> getCachedArticles({int limit = 20}) async {
    _ensureInitialized();
    return await _cacheManager.getCachedArticles(limit: limit);
  }

  /// 获取缓存统计信息
  Future<Map<String, dynamic>> getCacheStatistics() async {
    _ensureInitialized();
    return await _cacheManager.getCacheStatistics();
  }

  /// 清空缓存
  Future<int> clearCache() async {
    _ensureInitialized();
    return await _cacheManager.clearCache();
  }

  /// 获取缓存健康状况
  Future<Map<String, dynamic>> getCacheHealth() async {
    _ensureInitialized();
    return await _cacheManager.getCacheHealth();
  }

  // =============== 综合功能 ===============

  /// 获取完整的内容统计报告
  Future<Map<String, dynamic>> getFullContentReport() async {
    _ensureInitialized();

    final scrollStats = getScrollStatistics();
    final bookmarkStats = await getBookmarkStatistics();
    final cacheStats = await getCacheStatistics();
    final cacheHealth = await getCacheHealth();

    return {
      'timestamp': DateTime.now().toIso8601String(),
      'scroll': scrollStats,
      'bookmarks': bookmarkStats,
      'cache': cacheStats,
      'cacheHealth': cacheHealth,
      'summary': {
        'totalArticles': scrollStats['totalArticles'],
        'totalBookmarks': bookmarkStats['total'],
        'cachedArticles': cacheStats['total'],
        'currentPosition': scrollStats['currentPosition'],
      },
    };
  }

  /// 执行全面的维护操作
  Future<Map<String, int>> performFullMaintenance() async {
    _ensureInitialized();

    await _scrollManager.performMaintenance();
    final expiredBookmarks = await _bookmarkManager.cleanupExpiredCancelledBookmarks();
    await _cacheManager.performMaintenance();

    return {
      'expiredBookmarksCleaned': expiredBookmarks,
      'maintenanceCompleted': DateTime.now().millisecondsSinceEpoch,
    };
  }

  /// 智能内容推荐（基于滑动历史和收藏）
  Future<List<DatabaseArticle>> getRecommendations({int limit = 10}) async {
    _ensureInitialized();

    // 获取用户偏好的来源（基于收藏最多的来源）
    final topSources = await _bookmarkManager.getTopBookmarkedSources(5);
    final preferredSources = topSources.map((s) => s['source_name'] as String).toList();

    if (preferredSources.isEmpty) {
      // 如果没有收藏记录，返回最新的缓存文章
      return await getCachedArticles(limit: limit);
    }

    // 根据偏好来源获取文章
    final db = await _dbHelper.database;
    final placeholders = List.filled(preferredSources.length, '?').join(',');

    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT * FROM articles
      WHERE source_name IN ($placeholders) AND is_bookmarked = 0
      ORDER BY published_at DESC, read_order ASC
      LIMIT ?
    ''', [...preferredSources, limit]);

    return List.generate(maps.length, (i) {
      return DatabaseArticle.fromMap(maps[i]);
    });
  }

  /// 导入外部文章（从其他来源）
  Future<int> importArticles(List<Map<String, dynamic>> articleData) async {
    _ensureInitialized();

    final articles = articleData.map((data) {
      return Article.fromApi(
        source: Source(name: data['source'] ?? 'Unknown', id: data['sourceId']),
        title: data['title'] ?? '',
        description: data['description'],
        url: data['url'] ?? '',
        urlToImage: data['imageUrl'],
        publishedAt: DateTime.tryParse(data['publishedAt'] ?? '') ?? DateTime.now(),
        content: data['content'],
        author: data['author'],
      );
    }).toList();

    return await cacheArticles(articles);
  }

  /// 添加内容变更监听器
  void addContentChangeListener(Function() listener) {
    _scrollManager.addListener(listener);
    _bookmarkManager.addListener(listener);
    _cacheManager.addListener(listener);
  }

  /// 移除内容变更监听器
  void removeContentChangeListener(Function() listener) {
    _scrollManager.removeListener(listener);
    _bookmarkManager.removeListener(listener);
    _cacheManager.removeListener(listener);
  }

  /// 获取用户阅读模式
  Future<Map<String, dynamic>> getUserReadingPattern() async {
    _ensureInitialized();

    final scrollStats = getScrollStatistics();
    final bookmarkStats = await getBookmarkStatistics();

    // 分析用户阅读习惯
    final readHistoryCount = scrollStats['readHistoryCount'] ?? 0;
    final newArticlesCount = scrollStats['newArticlesCount'] ?? 0;
    final totalBookmarks = bookmarkStats['total'] ?? 0;

    String readingStyle = 'balanced';
    if (readHistoryCount > newArticlesCount * 2) {
      readingStyle = 'history_focused'; // 偏好历史内容
    } else if (newArticlesCount > readHistoryCount * 2) {
      readingStyle = 'news_focused'; // 偏好新内容
    }

    return {
      'readingStyle': readingStyle,
      'historyArticles': readHistoryCount,
      'newArticles': newArticlesCount,
      'bookmarkedArticles': totalBookmarks,
      'engagementScore': _calculateEngagementScore(readHistoryCount, newArticlesCount, totalBookmarks),
      'recommendations': _getReadingRecommendations(readingStyle),
    };
  }

  /// 计算用户参与度分数
  double _calculateEngagementScore(int history, int news, int bookmarks) {
    final total = history + news + bookmarks;
    if (total == 0) return 0.0;

    // 收藏权重最高，历史次之，新文章再次之
    final weightedScore = (bookmarks * 3.0 + history * 2.0 + news * 1.0) / total;
    return weightedScore.clamp(0.0, 1.0);
  }

  /// 获取阅读建议
  List<String> _getReadingRecommendations(String readingStyle) {
    switch (readingStyle) {
      case 'history_focused':
        return [
          '您喜欢回顾历史内容，建议定期清理旧文章',
          '可以尝试更多探索新内容以获得更广的视野',
        ];
      case 'news_focused':
        return [
          '您偏好最新内容，建议收藏重要文章以便后续回顾',
          '考虑设置定期提醒回顾之前收藏的内容',
        ];
      default:
        return [
          '您的阅读习惯很均衡，继续保持',
          '可以尝试使用搜索功能发现更多感兴趣的内容',
        ];
    }
  }

  /// 销毁管理器
  void dispose() {
    _cacheManager.dispose();
    _isInitialized = false;
  }
}