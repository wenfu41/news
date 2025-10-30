import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../lib/services/news_content_manager.dart';
import '../../lib/services/scroll_manager.dart';
import '../../lib/services/bookmark_manager.dart';
import '../../lib/services/cache_manager.dart';
import '../../lib/models/database_article.dart';
import '../../lib/models/article.dart';
import '../../lib/models/source.dart';

void main() {
  group('新闻内容管理器测试', () {
    late NewsContentManager contentManager;

    setUpAll(() async {
      // 初始化Flutter绑定
      TestWidgetsFlutterBinding.ensureInitialized();
      // 初始化FFI
      sqfliteFfiInit();
      // 设置数据库工厂
      databaseFactory = databaseFactoryFfi;
    });

    setUp(() async {
      contentManager = NewsContentManager();
      await contentManager.initialize();
    });

    tearDown(() async {
      contentManager.dispose();
    });

    test('初始化状态测试', () {
      expect(contentManager.currentPosition, equals(0));
      expect(contentManager.currentArticle, isNull);
      expect(contentManager.canScrollUp, isFalse);
      expect(contentManager.canScrollDown, isFalse);
    });

    test('滑动统计信息测试', () {
      final stats = contentManager.getScrollStatistics();

      expect(stats, isA<Map<String, int>>());
      expect(stats.containsKey('currentPosition'), isTrue);
      expect(stats.containsKey('readHistoryCount'), isTrue);
      expect(stats.containsKey('newArticlesCount'), isTrue);
      expect(stats.containsKey('totalArticles'), isTrue);
    });

    test('缓存文章功能测试', () async {
      // 创建测试文章
      final testArticles = [
        Article.fromApi(
          source: const Source(name: 'Test Source', id: 'test-source'),
          title: 'Test Article 1',
          description: 'Test description 1',
          url: 'https://example.com/1',
          publishedAt: DateTime.now(),
        ),
        Article.fromApi(
          source: const Source(name: 'Test Source', id: 'test-source'),
          title: 'Test Article 2',
          description: 'Test description 2',
          url: 'https://example.com/2',
          publishedAt: DateTime.now(),
        ),
      ];

      // 缓存文章
      final cachedCount = await contentManager.cacheArticles(testArticles);
      expect(cachedCount, equals(2));

      // 获取缓存的文章
      final cachedArticles = await contentManager.getCachedArticles();
      expect(cachedArticles.length, greaterThanOrEqualTo(2));
    });

    test('收藏功能测试', () async {
      // 首先缓存一些文章
      final testArticles = [
        Article.fromApi(
          source: const Source(name: 'Test Source', id: 'test-source'),
          title: 'Test Bookmark Article',
          description: 'Test bookmark description',
          url: 'https://example.com/bookmark',
          publishedAt: DateTime.now(),
        ),
      ];

      await contentManager.cacheArticles(testArticles);

      // 获取缓存的文章以获得ID
      final cachedArticles = await contentManager.getCachedArticles(limit: 1);
      expect(cachedArticles.isNotEmpty, isTrue);

      // 测试收藏功能
      final articleId = cachedArticles.first.id!;

      // 检查初始状态
      final isInitiallyBookmarked = await contentManager.isBookmarked(articleId);
      expect(isInitiallyBookmarked, isFalse);

      // 切换收藏状态
      final isBookmarked = await contentManager.toggleBookmark(articleId);
      expect(isBookmarked, isTrue);

      // 再次检查状态
      final isNowBookmarked = await contentManager.isBookmarked(articleId);
      expect(isNowBookmarked, isTrue);

      // 获取收藏统计
      final bookmarkStats = await contentManager.getBookmarkStatistics();
      expect(bookmarkStats['total'], greaterThanOrEqualTo(1));
    });

    test('缓存统计信息测试', () async {
      final cacheStats = await contentManager.getCacheStatistics();

      expect(cacheStats, isA<Map<String, dynamic>>());
      expect(cacheStats.containsKey('total'), isTrue);
      expect(cacheStats.containsKey('today'), isTrue);
      expect(cacheStats.containsKey('maxLimit'), isTrue);
      expect(cacheStats.containsKey('usagePercentage'), isTrue);
    });

    test('缓存健康状况测试', () async {
      final cacheHealth = await contentManager.getCacheHealth();

      expect(cacheHealth, isA<Map<String, dynamic>>());
      expect(cacheHealth.containsKey('status'), isTrue);
      expect(cacheHealth.containsKey('issues'), isTrue);
      expect(cacheHealth.containsKey('statistics'), isTrue);
      expect(cacheHealth.containsKey('hitRate'), isTrue);
      expect(cacheHealth.containsKey('recommendations'), isTrue);
    });

    test('完整内容报告测试', () async {
      final report = await contentManager.getFullContentReport();

      expect(report, isA<Map<String, dynamic>>());
      expect(report.containsKey('timestamp'), isTrue);
      expect(report.containsKey('scroll'), isTrue);
      expect(report.containsKey('bookmarks'), isTrue);
      expect(report.containsKey('cache'), isTrue);
      expect(report.containsKey('summary'), isTrue);
    });

    test('用户阅读模式分析测试', () async {
      final readingPattern = await contentManager.getUserReadingPattern();

      expect(readingPattern, isA<Map<String, dynamic>>());
      expect(readingPattern.containsKey('readingStyle'), isTrue);
      expect(readingPattern.containsKey('engagementScore'), isTrue);
      expect(readingPattern.containsKey('recommendations'), isTrue);
    });

    test('智能推荐功能测试', () async {
      // 先缓存一些文章
      final testArticles = [
        Article.fromApi(
          source: const Source(name: 'Tech News', id: 'tech-news'),
          title: 'Tech Article 1',
          description: 'Tech description 1',
          url: 'https://tech.example.com/1',
          publishedAt: DateTime.now(),
        ),
        Article.fromApi(
          source: const Source(name: 'Tech News', id: 'tech-news'),
          title: 'Tech Article 2',
          description: 'Tech description 2',
          url: 'https://tech.example.com/2',
          publishedAt: DateTime.now(),
        ),
      ];

      await contentManager.cacheArticles(testArticles);

      // 获取推荐
      final recommendations = await contentManager.getRecommendations();
      expect(recommendations, isA<List<DatabaseArticle>>());
    });

    test('维护功能测试', () async {
      final maintenanceResult = await contentManager.performFullMaintenance();

      expect(maintenanceResult, isA<Map<String, int>>());
      expect(maintenanceResult.containsKey('expiredBookmarksCleaned'), isTrue);
      expect(maintenanceResult.containsKey('maintenanceCompleted'), isTrue);
    });

    test('批量操作测试', () async {
      // 缓存多篇文章
      final testArticles = List.generate(5, (index) =>
        Article.fromApi(
          source: const Source(name: 'Batch Test', id: 'batch-test'),
          title: 'Batch Article $index',
          description: 'Batch description $index',
          url: 'https://batch.example.com/$index',
          publishedAt: DateTime.now(),
        ),
      );

      await contentManager.cacheArticles(testArticles);

      // 获取文章ID进行批量操作
      final cachedArticles = await contentManager.getCachedArticles(limit: 3);
      final articleIds = cachedArticles.map((a) => a.id!).toList();

      // 批量收藏
      final bookmarkedCount = await contentManager.batchBookmark(articleIds);
      expect(bookmarkedCount, equals(3));

      // 批量取消收藏
      final unbookmarkedCount = await contentManager.batchUnbookmark(articleIds);
      expect(unbookmarkedCount, equals(3));
    });

    test('搜索收藏功能测试', () async {
      // 缓存并收藏一些文章
      final testArticles = [
        Article.fromApi(
          source: const Source(name: 'Search Test', id: 'search-test'),
          title: 'Flutter Development Guide',
          description: 'Complete guide to Flutter development',
          url: 'https://flutter.example.com/guide',
          publishedAt: DateTime.now(),
        ),
        Article.fromApi(
          source: const Source(name: 'Search Test', id: 'search-test'),
          title: 'Dart Programming Tutorial',
          description: 'Learn Dart programming language',
          url: 'https://dart.example.com/tutorial',
          publishedAt: DateTime.now(),
        ),
      ];

      await contentManager.cacheArticles(testArticles);

      final cachedArticles = await contentManager.getCachedArticles(limit: 2);
      final articleIds = cachedArticles.map((a) => a.id!).toList();
      await contentManager.batchBookmark(articleIds);

      // 搜索收藏
      final searchResults = await contentManager.searchBookmarkedArticles('Flutter');
      expect(searchResults.length, greaterThanOrEqualTo(1));
      expect(searchResults.first.title.contains('Flutter'), isTrue);

      final dartResults = await contentManager.searchBookmarkedArticles('Dart');
      expect(dartResults.length, greaterThanOrEqualTo(1));
      expect(dartResults.first.title.contains('Dart'), isTrue);
    });

    test('导出收藏列表测试', () async {
      // 缓存并收藏文章
      final testArticles = [
        Article.fromApi(
          source: const Source(name: 'Export Test', id: 'export-test'),
          title: 'Export Test Article',
          description: 'Article for testing export functionality',
          url: 'https://export.example.com/test',
          publishedAt: DateTime.now(),
        ),
      ];

      await contentManager.cacheArticles(testArticles);

      final cachedArticles = await contentManager.getCachedArticles(limit: 1);
      await contentManager.toggleBookmark(cachedArticles.first.id!);

      // 导出收藏列表
      final exportData = await contentManager.exportBookmarks();
      expect(exportData, isA<List<Map<String, dynamic>>>());
      expect(exportData.length, greaterThanOrEqualTo(1));

      final exportedArticle = exportData.first;
      expect(exportedArticle.containsKey('title'), isTrue);
      expect(exportedArticle.containsKey('url'), isTrue);
      expect(exportedArticle.containsKey('bookmarkedAt'), isTrue);
    });

    test('重置位置功能测试', () async {
      // 先缓存一些文章
      final testArticles = [
        Article.fromApi(
          source: const Source(name: 'Reset Test', id: 'reset-test'),
          title: 'Reset Test Article',
          description: 'Article for testing reset functionality',
          url: 'https://reset.example.com/test',
          publishedAt: DateTime.now(),
        ),
      ];

      await contentManager.cacheArticles(testArticles);

      // 记录初始状态
      final initialStats = contentManager.getScrollStatistics();
      final initialPosition = contentManager.currentPosition;

      // 重置所有位置
      await contentManager.resetAllPositions();

      // 检查重置后状态
      final resetStats = contentManager.getScrollStatistics();
      final resetPosition = contentManager.currentPosition;

      expect(resetPosition, equals(0));
      expect(resetStats['currentPosition'], equals(0));
    });
  });
}