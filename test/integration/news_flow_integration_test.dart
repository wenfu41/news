import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../lib/services/news_content_manager.dart';
import '../../lib/services/news_api_service.dart';
import '../../lib/models/article.dart';
import '../../lib/models/source.dart';

void main() {
  group('新闻应用集成测试', () {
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

    test('完整新闻阅读流程测试', () async {
      // 1. 创建测试文章数据
      final testArticles = [
        Article.fromApi(
          source: const Source(name: 'TechCrunch', id: 'techcrunch'),
          title: 'AI技术突破：新型语言模型发布',
          description: '最新的人工智能技术取得了重大突破，新的语言模型在多项指标上超越了现有技术。',
          url: 'https://techcrunch.com/ai-breakthrough',
          urlToImage: 'https://techcrunch.com/images/ai-breakthrough.jpg',
          publishedAt: DateTime.now().subtract(const Duration(hours: 2)),
          content: '详细内容...',
          author: 'John Doe',
        ),
        Article.fromApi(
          source: const Source(name: 'Wired', id: 'wired'),
          title: '量子计算新进展：IBM发布100量子比特处理器',
          description: 'IBM公司发布了最新的量子计算处理器，拥有100个量子比特，为量子计算的实际应用迈出了重要一步。',
          url: 'https://wired.com/quantum-computing',
          urlToImage: 'https://wired.com/images/quantum.jpg',
          publishedAt: DateTime.now().subtract(const Duration(hours: 4)),
          content: '详细内容...',
          author: 'Jane Smith',
        ),
        Article.fromApi(
          source: const Source(name: 'The Verge', id: 'theverge'),
          title: '苹果Vision Pro 2.0发布：更轻更强大的混合现实设备',
          description: '苹果公司发布了第二代Vision Pro头戴设备，重量减轻了40%，并配备了更强大的处理器。',
          url: 'https://theverge.com/apple-vision-pro-2',
          urlToImage: 'https://theverge.com/images/vision-pro.jpg',
          publishedAt: DateTime.now().subtract(const Duration(hours: 6)),
          content: '详细内容...',
          author: 'Mike Johnson',
        ),
      ];

      // 2. 缓存文章
      final cachedCount = await contentManager.cacheArticles(testArticles);
      expect(cachedCount, equals(3));

      // 3. 验证缓存状态
      final cacheStats = await contentManager.getCacheStatistics();
      expect(cacheStats['total'], greaterThanOrEqualTo(3));
      expect(cacheStats['today'], greaterThanOrEqualTo(3));

      // 4. 验证可以滑动
      expect(contentManager.canScrollDown, isTrue);
      expect(contentManager.canScrollUp, isFalse);

      // 5. 向下滑动加载新文章
      final firstArticle = await contentManager.scrollDown();
      expect(firstArticle, isNotNull);
      expect(firstArticle!.title.contains('AI技术突破'), isTrue);
      expect(contentManager.currentPosition, equals(-1));

      // 6. 收藏当前文章
      final articleId = firstArticle.id!;
      final isBookmarked = await contentManager.toggleBookmark(articleId);
      expect(isBookmarked, isTrue);

      // 7. 验证收藏统计
      final bookmarkStats = await contentManager.getBookmarkStatistics();
      expect(bookmarkStats['total'], equals(1));
      expect(bookmarkStats['today'], equals(1));

      // 8. 继续向下滑动
      final secondArticle = await contentManager.scrollDown();
      expect(secondArticle, isNotNull);
      expect(contentManager.currentPosition, equals(-2));

      // 9. 向上滑动回到之前收藏的文章
      final backToFirst = await contentManager.scrollUp();
      expect(backToFirst, isNotNull);
      expect(backToFirst!.id, equals(firstArticle.id));
      expect(contentManager.currentPosition, equals(-1));

      // 10. 再次向上滑动
      final thirdArticle = await contentManager.scrollUp();
      expect(thirdArticle, isNotNull);
      expect(contentManager.currentPosition, equals(0));

      // 11. 验证滑动统计
      final scrollStats = contentManager.getScrollStatistics();
      expect(scrollStats['currentPosition'], equals(0));
      expect(scrollStats['readHistoryCount'], greaterThan(0));
      expect(scrollStats['newArticlesCount'], greaterThan(0));

      // 12. 验证用户阅读模式分析
      final readingPattern = await contentManager.getUserReadingPattern();
      expect(readingPattern, isA<Map<String, dynamic>>());
      expect(readingPattern.containsKey('readingStyle'), isTrue);
      expect(readingPattern.containsKey('engagementScore'), isTrue);

      // 13. 测试搜索收藏功能
      final searchResults = await contentManager.searchBookmarkedArticles('AI');
      expect(searchResults.length, equals(1));
      expect(searchResults.first.title.contains('AI'), isTrue);

      // 14. 测试批量操作
      final cachedArticles = await contentManager.getCachedArticles(limit: 2);
      final additionalIds = cachedArticles
          .where((a) => a.id != articleId)
          .map((a) => a.id!)
          .take(1)
          .toList();

      if (additionalIds.isNotEmpty) {
        final batchBookmarkedCount = await contentManager.batchBookmark(additionalIds);
        expect(batchBookmarkedCount, equals(1));

        // 验证批量收藏后的统计
        final updatedBookmarkStats = await contentManager.getBookmarkStatistics();
        expect(updatedBookmarkStats['total'], equals(2));
      }

      // 15. 测试推荐功能
      final recommendations = await contentManager.getRecommendations();
      expect(recommendations, isA<List>());

      // 16. 测试导出功能
      final exportData = await contentManager.exportBookmarks();
      expect(exportData, isA<List>());
      expect(exportData.length, greaterThanOrEqualTo(1));

      // 17. 执行维护操作
      final maintenanceResult = await contentManager.performFullMaintenance();
      expect(maintenanceResult, isA<Map<String, int>>());

      // 18. 生成完整报告
      final fullReport = await contentManager.getFullContentReport();
      expect(fullReport, isA<Map<String, dynamic>>());
      expect(fullReport.containsKey('scroll'), isTrue);
      expect(fullReport.containsKey('bookmarks'), isTrue);
      expect(fullReport.containsKey('cache'), isTrue);
      expect(fullReport.containsKey('summary'), isTrue);

      print('集成测试完成！');
      print('缓存文章数: ${cacheStats['total']}');
      print('收藏文章数: ${bookmarkStats['total']}');
      print('滑动位置: ${scrollStats['currentPosition']}');
      print('用户参与度分数: ${readingPattern['engagementScore']}');
    });

    test('缓存管理和清理流程测试', () async {
      // 创建大量测试文章
      final largeArticleSet = List.generate(25, (index) =>
        Article.fromApi(
          source: Source(name: 'Test Source $index', id: 'test-$index'),
          title: 'Test Article $index',
          description: 'Description for test article $index',
          url: 'https://example.com/article/$index',
          publishedAt: DateTime.now().subtract(Duration(hours: index)),
        ),
      );

      // 缓存文章
      await contentManager.cacheArticles(largeArticleSet);

      // 检查缓存统计
      final cacheStats = await contentManager.getCacheStatistics();
      expect(cacheStats['total'], greaterThanOrEqualTo(20)); // 应该只保留最新的20篇

      // 检查缓存健康状况
      final cacheHealth = await contentManager.getCacheHealth();
      expect(cacheHealth['status'], isA<String>());
      expect(cacheHealth['recommendations'], isA<List<String>>());

      // 清空缓存
      final clearedCount = await contentManager.clearCache();
      expect(clearedCount, greaterThan(0));

      // 验证缓存已清空
      final emptyCacheStats = await contentManager.getCacheStatistics();
      expect(emptyCacheStats['total'], equals(0));
    });

    test('收藏管理完整流程测试', () async {
      // 创建不同来源的文章
      final articles = [
        Article.fromApi(
          source: const Source(name: 'TechCrunch', id: 'techcrunch'),
          title: 'TechCrunch Article 1',
          description: 'First TechCrunch article',
          url: 'https://techcrunch.com/1',
          publishedAt: DateTime.now(),
        ),
        Article.fromApi(
          source: const Source(name: 'TechCrunch', id: 'techcrunch'),
          title: 'TechCrunch Article 2',
          description: 'Second TechCrunch article',
          url: 'https://techcrunch.com/2',
          publishedAt: DateTime.now(),
        ),
        Article.fromApi(
          source: const Source(name: 'Wired', id: 'wired'),
          title: 'Wired Article 1',
          description: 'First Wired article',
          url: 'https://wired.com/1',
          publishedAt: DateTime.now(),
        ),
      ];

      await contentManager.cacheArticles(articles);

      // 获取文章ID
      final cachedArticles = await contentManager.getCachedArticles(limit: 3);
      final articleIds = cachedArticles.map((a) => a.id!).toList();

      // 批量收藏
      final bookmarkedCount = await contentManager.batchBookmark(articleIds);
      expect(bookmarkedCount, equals(3));

      // 按来源分组检查收藏
      final groupedBookmarks = await contentManager.getBookmarkedArticlesBySource();
      expect(groupedBookmarks.containsKey('TechCrunch'), isTrue);
      expect(groupedBookmarks.containsKey('Wired'), isTrue);
      expect(groupedBookmarks['TechCrunch']!.length, equals(2));
      expect(groupedBookmarks['Wired']!.length, equals(1));

      // 获取热门收藏来源
      final topSources = await contentManager.getTopBookmarkedSources(2);
      expect(topSources.length, equals(2));
      expect(topSources.first['source_name'], equals('TechCrunch'));
      expect(topSources.first['count'], equals(2));

      // 批量取消收藏
      final unbookmarkedCount = await contentManager.batchUnbookmark(articleIds);
      expect(unbookmarkedCount, equals(3));

      // 验证收藏已清空
      final emptyBookmarkStats = await contentManager.getBookmarkStatistics();
      expect(emptyBookmarkStats['total'], equals(0));
    });

    test('性能和压力测试', () async {
      // 创建大量文章进行性能测试
      final performanceTestArticles = List.generate(100, (index) =>
        Article.fromApi(
          source: Source(name: 'Performance Test', id: 'perf-test'),
          title: 'Performance Test Article $index',
          description: 'This is article number $index for performance testing',
          url: 'https://perf.example.com/$index',
          publishedAt: DateTime.now().subtract(Duration(minutes: index)),
        ),
      );

      final startTime = DateTime.now();

      // 缓存大量文章
      final cachedCount = await contentManager.cacheArticles(performanceTestArticles);

      final cacheTime = DateTime.now().difference(startTime);
      print('缓存${cachedCount}篇文章耗时: ${cacheTime.inMilliseconds}ms');

      // 批量收藏操作
      final bookmarkStartTime = DateTime.now();
      final cachedArticles = await contentManager.getCachedArticles(limit: 20);
      final articleIds = cachedArticles.map((a) => a.id!).toList();

      await contentManager.batchBookmark(articleIds);
      final bookmarkTime = DateTime.now().difference(bookmarkStartTime);
      print('批量收藏${articleIds.length}篇文章耗时: ${bookmarkTime.inMilliseconds}ms');

      // 搜索操作性能
      final searchStartTime = DateTime.now();
      final searchResults = await contentManager.searchBookmarkedArticles('Performance');
      final searchTime = DateTime.now().difference(searchStartTime);
      print('搜索${searchResults.length}个结果耗时: ${searchTime.inMilliseconds}ms');

      // 生成报告性能
      final reportStartTime = DateTime.now();
      final report = await contentManager.getFullContentReport();
      final reportTime = DateTime.now().difference(reportStartTime);
      print('生成完整报告耗时: ${reportTime.inMilliseconds}ms');

      // 验证性能指标
      expect(cacheTime.inMilliseconds, lessThan(5000)); // 缓存应在5秒内完成
      expect(bookmarkTime.inMilliseconds, lessThan(1000)); // 批量收藏应在1秒内完成
      expect(searchTime.inMilliseconds, lessThan(500)); // 搜索应在500ms内完成
      expect(reportTime.inMilliseconds, lessThan(1000)); // 报告生成应在1秒内完成

      expect(cachedCount, equals(20)); // 应只保留最新的20篇
      expect(searchResults.length, greaterThan(0));
      expect(report, isA<Map<String, dynamic>>());
    });

    test('边界条件和错误处理测试', () async {
      // 测试空搜索
      final emptySearchResults = await contentManager.searchBookmarkedArticles('nonexistent');
      expect(emptySearchResults, isEmpty);

      // 测试超出范围的批量操作
      final emptyBatchResult = await contentManager.batchBookmark([]);
      expect(emptyBatchResult, equals(0));

      // 测试无效ID的收藏操作
      final invalidBookmarkResult = await contentManager.toggleBookmark(99999);
      expect(invalidBookmarkResult, isFalse);

      // 测试获取不存在的收藏状态
      final invalidBookmarkCheck = await contentManager.isBookmarked(99999);
      expect(invalidBookmarkCheck, isFalse);

      // 测试极端滑动操作
      expect(contentManager.canScrollUp, isFalse); // 初始状态不能向上滑动

      // 尝试多次向上滑动
      for (int i = 0; i < 5; i++) {
        final result = await contentManager.scrollUp();
        if (result == null) break;
      }

      // 验证最终状态
      final finalStats = contentManager.getScrollStatistics();
      expect(finalStats, isA<Map<String, int>>());
    });
  });
}