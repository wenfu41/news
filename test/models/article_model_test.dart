import 'package:flutter_test/flutter_test.dart';
import '../../lib/models/article.dart';
import '../../lib/models/source.dart';

void main() {
  group('Article模型测试', () {
    test('Article.fromApi 创建测试', () {
      final source = Source(name: 'TechCrunch', id: 'techcrunch');
      final article = Article.fromApi(
        source: source,
        title: 'AI技术突破',
        description: '最新的人工智能技术取得了重大突破',
        url: 'https://techcrunch.com/ai-breakthrough',
        urlToImage: 'https://techcrunch.com/images/ai.jpg',
        publishedAt: DateTime.now().subtract(const Duration(hours: 2)),
        content: '详细内容...',
        author: 'John Doe',
      );

      expect(article.title, equals('AI技术突破'));
      expect(article.source.name, equals('TechCrunch'));
      expect(article.source.id, equals('techcrunch'));
      expect(article.author, equals('John Doe'));
      expect(article.description, equals('最新的人工智能技术取得了重大突破'));
      expect(article.url, equals('https://techcrunch.com/ai-breakthrough'));
      expect(article.urlToImage, equals('https://techcrunch.com/images/ai.jpg'));
      expect(article.content, equals('详细内容...'));

      // 检查默认值
      expect(article.readOrder, equals(-1)); // 新文章默认为负序号
      expect(article.readStatus, equals(ReadStatus.unread));
      expect(article.retentionPolicy, equals(DataRetentionPolicy.cached));
      expect(article.isBookmarked, isFalse);
      expect(article.readAt, isNull);
      expect(article.bookmarkedAt, isNull);
      expect(article.expiresAt, isNull);
      expect(article.createdAt, isNotNull);
      expect(article.updatedAt, isNotNull);
    });

    test('Article状态转换测试', () {
      final source = Source(name: 'Wired', id: 'wired');
      final article = Article.fromApi(
        source: source,
        title: '量子计算新进展',
        url: 'https://wired.com/quantum',
        publishedAt: DateTime.now(),
      );

      // 测试标记为当前阅读
      final currentArticle = article.markAsCurrent();
      expect(currentArticle.readStatus, equals(ReadStatus.current));
      expect(currentArticle.readOrder, equals(0));
      expect(currentArticle.isRead, isTrue);
      expect(currentArticle.readAt, isNotNull);

      // 测试标记为已读
      final readArticle = currentArticle.markAsRead(order: 1);
      expect(readArticle.readStatus, equals(ReadStatus.read));
      expect(readArticle.readOrder, equals(1));
      expect(readArticle.retentionPolicy, equals(DataRetentionPolicy.temporary));
      expect(readArticle.readAt, isNotNull);

      // 测试收藏功能
      final bookmarkedArticle = readArticle.toggleBookmark();
      expect(bookmarkedArticle.isBookmarked, isTrue);
      expect(bookmarkedArticle.retentionPolicy, equals(DataRetentionPolicy.bookmarked));
      expect(bookmarkedArticle.bookmarkedAt, isNotNull);
      expect(bookmarkedArticle.expiresAt, isNull);

      // 测试取消收藏
      final unbookmarkedArticle = bookmarkedArticle.toggleBookmark();
      expect(unbookmarkedArticle.isBookmarked, isFalse);
      expect(unbookmarkedArticle.retentionPolicy, equals(DataRetentionPolicy.expired));
      expect(unbookmarkedArticle.expiresAt, isNotNull);
      expect(unbookmarkedArticle.bookmarkedAt, isNull);
    });

    test('Article计算属性测试', () {
      final source = Source(name: 'The Verge', id: 'theverge');

      // 测试收藏但未读的文章
      final bookmarkedArticle = Article.fromApi(
        source: source,
        title: '苹果Vision Pro发布',
        url: 'https://theverge.com/vision-pro',
        publishedAt: DateTime.now(),
      ).toggleBookmark();

      expect(bookmarkedArticle.isRead, isFalse); // 未读但收藏
      expect(bookmarkedArticle.isCurrent, isFalse);
      expect(bookmarkedArticle.shouldKeep, isTrue); // 收藏的文章应该保留

      // 测试已读过期的临时文章
      final expiredArticle = Article.fromApi(
        source: source,
        title: '过期文章',
        url: 'https://theverge.com/expired',
        publishedAt: DateTime.now().subtract(const Duration(days: 40)),
      ).copyWith(
        readStatus: ReadStatus.read,
        retentionPolicy: DataRetentionPolicy.temporary,
        readAt: DateTime.now().subtract(const Duration(days: 20)),
      );

      expect(expiredArticle.isExpired, isFalse); // 临时文章没有设置expiresAt，所以不算过期
      expect(expiredArticle.shouldKeep, isFalse); // 但超过15天的临时文章不应该保留

      // 测试缓存范围内的文章
      final cachedArticle = Article.fromApi(
        source: source,
        title: '缓存文章',
        url: 'https://theverge.com/cached',
        publishedAt: DateTime.now(),
      ).copyWith(
        readStatus: ReadStatus.read,
        retentionPolicy: DataRetentionPolicy.cached,
        readOrder: 10, // 在-20到100范围内
      );

      expect(cachedArticle.shouldKeep, isTrue); // 缓存范围内应该保留

      // 测试超出缓存范围的文章
      final outOfRangeArticle = Article.fromApi(
        source: source,
        title: '超出范围文章',
        url: 'https://theverge.com/out-of-range',
        publishedAt: DateTime.now(),
      ).copyWith(
        readStatus: ReadStatus.read,
        retentionPolicy: DataRetentionPolicy.cached,
        readOrder: 150, // 超出100范围
      );

      expect(outOfRangeArticle.shouldKeep, isFalse); // 超出范围不应该保留
    });

    test('Article copyWith 测试', () {
      final now = DateTime.now();
      final originalArticle = Article.fromApi(
        source: Source(name: 'Test Source', id: 'test'),
        title: '原始文章',
        description: '原始描述',
        url: 'https://test.example.com/original',
        publishedAt: now,
      );

      // 测试部分字段复制
      final copiedArticle = originalArticle.copyWith(
        title: '复制后的文章',
        readOrder: 5,
        isBookmarked: true,
      );

      expect(copiedArticle.title, equals('复制后的文章'));
      expect(copiedArticle.readOrder, equals(5));
      expect(copiedArticle.isBookmarked, isTrue);

      // 未复制的字段保持原值
      expect(copiedArticle.description, equals(originalArticle.description));
      expect(copiedArticle.url, equals(originalArticle.url));
      expect(copiedArticle.source.name, equals(originalArticle.source.name));
    });

    test('Article markAsNew 测试', () {
      final source = Source(name: 'Test Source', id: 'test');
      final readArticle = Article.fromApi(
        source: source,
        title: '已读文章',
        url: 'https://test.example.com/read',
        publishedAt: DateTime.now(),
      ).copyWith(
        readStatus: ReadStatus.read,
        readOrder: 2,
        retentionPolicy: DataRetentionPolicy.temporary,
      );

      // 测试标记为新文章
      final newArticle = readArticle.markAsNew(order: -5);
      expect(newArticle.readStatus, equals(ReadStatus.unread));
      expect(newArticle.readOrder, equals(-5));
      expect(newArticle.retentionPolicy, equals(DataRetentionPolicy.cached));
      expect(newArticle.createdAt, isNotNull);
      expect(newArticle.updatedAt, isNotNull);
    });

    test('ReadStatus枚举测试', () {
      expect(ReadStatus.unread.toString(), equals('ReadStatus.unread'));
      expect(ReadStatus.current.toString(), equals('ReadStatus.current'));
      expect(ReadStatus.read.toString(), equals('ReadStatus.read'));
      expect(ReadStatus.archived.toString(), equals('ReadStatus.archived'));
    });

    test('DataRetentionPolicy枚举测试', () {
      expect(DataRetentionPolicy.temporary.toString(), equals('DataRetentionPolicy.temporary'));
      expect(DataRetentionPolicy.cached.toString(), equals('DataRetentionPolicy.cached'));
      expect(DataRetentionPolicy.bookmarked.toString(), equals('DataRetentionPolicy.bookmarked'));
      expect(DataRetentionPolicy.expired.toString(), equals('DataRetentionPolicy.expired'));
    });

    test('Article边界条件测试', () {
      final source = Source(name: 'Edge Test', id: 'edge-test');

      // 测试空内容
      final emptyArticle = Article.fromApi(
        source: source,
        title: '',
        description: '',
        url: '',
        publishedAt: DateTime.now(),
      );

      expect(emptyArticle.title, equals(''));
      expect(emptyArticle.description, equals(''));
      expect(emptyArticle.url, equals(''));

      // 测试长内容
      final longTitle = 'A' * 1000;
      final longDescription = 'B' * 5000;

      final longArticle = Article.fromApi(
        source: source,
        title: longTitle,
        description: longDescription,
        url: 'https://test.example.com/long',
        publishedAt: DateTime.now(),
      );

      expect(longArticle.title?.length, equals(1000));
      expect(longArticle.description?.length, equals(5000));
    });

    test('Article相等性测试', () {
      final source = Source(name: 'Test', id: 'test');

      final article1 = Article.fromApi(
        source: source,
        title: '测试文章',
        url: 'https://test.example.com/1',
        publishedAt: DateTime.now(),
      );

      final article2 = Article.fromApi(
        source: source,
        title: '测试文章',
        url: 'https://test.example.com/1',
        publishedAt: DateTime.now(),
      );

      final article3 = Article.fromApi(
        source: source,
        title: '不同文章',
        url: 'https://test.example.com/2',
        publishedAt: DateTime.now(),
      );

      // 注意：由于createdAt不同，即使其他字段相同，文章也不会相等
      expect(article1 == article2, isFalse); // 因为createdAt不同
      expect(article1 == article3, isFalse); // 因为标题和URL不同
      expect(article2 == article3, isFalse);
    });

    test('Article.toString 测试', () {
      final source = Source(name: 'ToString Test', id: 'tostring-test');
      final article = Article.fromApi(
        source: source,
        title: 'toString测试文章',
        url: 'https://test.example.com/tostring',
        publishedAt: DateTime.now(),
      );

      final articleString = article.toString();
      expect(articleString, contains('toString测试文章'));
      expect(articleString, contains('ToString Test'));
      expect(articleString, contains('https://test.example.com/tostring'));
    });
  });
}