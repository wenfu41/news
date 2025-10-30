import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../lib/models/database_article.dart';
import '../../lib/models/source.dart';
import '../../lib/data/database_helper.dart';

// 别名导入以解决命名冲突
import '../../lib/models/article.dart' as article_model;

void main() {
  group('数据库模型测试', () {
    late DatabaseHelper dbHelper;

    setUpAll(() async {
      // 初始化Flutter绑定
      TestWidgetsFlutterBinding.ensureInitialized();
      // 初始化FFI
      sqfliteFfiInit();
      // 设置数据库工厂为内存数据库
      databaseFactory = databaseFactoryFfi;
    });

    setUp(() async {
      dbHelper = DatabaseHelper.instance;
      // 确保每次测试都有干净的数据库
      final db = await dbHelper.database;
      await db.delete('articles');
    });

    test('DatabaseArticle模型测试', () {
      final article = DatabaseArticle(
        id: 1,
        apiId: 'test-api-id-1',
        title: '测试文章',
        description: '测试描述',
        content: '测试内容',
        author: '测试作者',
        sourceName: '测试来源',
        sourceId: 'test-source',
        url: 'https://example.com/test',
        imageUrl: 'https://example.com/image.jpg',
        publishedAt: DateTime.now(),
        readOrder: 0,
        readStatus: article_model.ReadStatus.current,
        retentionPolicy: article_model.DataRetentionPolicy.cached,
        isBookmarked: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      expect(article.title, equals('测试文章'));
      expect(article.readOrder, equals(0));
      expect(article.readStatus, equals(article_model.ReadStatus.current));
      expect(article.isBookmarked, isFalse);
    });

    test('Article模型测试', () {
      final source = Source(name: 'TechCrunch', id: 'techcrunch');
      final article = article_model.Article.fromApi(
        source: source,
        title: 'AI技术突破',
        description: '最新的人工智能技术',
        url: 'https://techcrunch.com/ai-breakthrough',
        publishedAt: DateTime.now(),
        author: 'John Doe',
      );

      expect(article.title, equals('AI技术突破'));
      expect(article.source.name, equals('TechCrunch'));
      expect(article.readOrder, equals(-1)); // 新文章默认为负序号
      expect(article.readStatus, equals(article_model.ReadStatus.unread));
      expect(article.isBookmarked, isFalse);
    });

    test('Article状态转换测试', () {
      final source = Source(name: 'Wired', id: 'wired');
      final article = article_model.Article.fromApi(
        source: source,
        title: '量子计算新进展',
        url: 'https://wired.com/quantum',
        publishedAt: DateTime.now(),
      );

      // 测试标记为当前阅读
      final currentArticle = article.markAsCurrent();
      expect(currentArticle.readStatus, equals(article_model.ReadStatus.current));
      expect(currentArticle.readOrder, equals(0));
      expect(currentArticle.isRead, isTrue);

      // 测试标记为已读
      final readArticle = currentArticle.markAsRead(order: 1);
      expect(readArticle.readStatus, equals(article_model.ReadStatus.read));
      expect(readArticle.readOrder, equals(1));
      expect(readArticle.retentionPolicy, equals(article_model.DataRetentionPolicy.temporary));

      // 测试收藏功能
      final bookmarkedArticle = readArticle.toggleBookmark();
      expect(bookmarkedArticle.isBookmarked, isTrue);
      expect(bookmarkedArticle.retentionPolicy, equals(article_model.DataRetentionPolicy.bookmarked));
      expect(bookmarkedArticle.bookmarkedAt, isNotNull);

      // 测试取消收藏
      final unbookmarkedArticle = bookmarkedArticle.toggleBookmark();
      expect(unbookmarkedArticle.isBookmarked, isFalse);
      expect(unbookmarkedArticle.retentionPolicy, equals(article_model.DataRetentionPolicy.expired));
      expect(unbookmarkedArticle.expiresAt, isNotNull);
    });

    test('Article计算属性测试', () {
      final source = Source(name: 'The Verge', id: 'theverge');
      final bookmarkedArticle = article_model.Article.fromApi(
        source: source,
        title: '苹果Vision Pro发布',
        url: 'https://theverge.com/vision-pro',
        publishedAt: DateTime.now(),
      ).toggleBookmark();

      expect(bookmarkedArticle.isRead, isFalse); // 未读但收藏
      expect(bookmarkedArticle.shouldKeep, isTrue); // 收藏的文章应该保留

      final expiredArticle = article_model.Article.fromApi(
        source: source,
        title: '过期文章',
        url: 'https://theverge.com/expired',
        publishedAt: DateTime.now().subtract(const Duration(days: 40)),
      ).copyWith(
        readStatus: article_model.ReadStatus.read,
        retentionPolicy: article_model.DataRetentionPolicy.temporary,
        readAt: DateTime.now().subtract(const Duration(days: 20)),
      );

      expect(expiredArticle.isExpired, isTrue); // 临时文章超过15天算过期
      expect(expiredArticle.shouldKeep, isFalse); // 过期的临时文章不应该保留
    });

    test('DatabaseArticle数据库操作测试', () async {
      final db = await dbHelper.database;

      // 插入测试文章
      final article = DatabaseArticle(
        apiId: 'test-api-id-db',
        title: '数据库测试文章',
        description: '用于测试数据库操作的文章',
        sourceName: '测试来源',
        sourceId: 'test-db-source',
        url: 'https://test.example.com/db',
        publishedAt: DateTime.now(),
        readOrder: -1,
        readStatus: article_model.ReadStatus.unread,
        retentionPolicy: article_model.DataRetentionPolicy.cached,
        isBookmarked: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final id = await db.insert('articles', article.toMap());
      expect(id, isA<int>());
      expect(id, greaterThan(0));

      // 读取文章
      final maps = await db.query(
        'articles',
        where: 'id = ?',
        whereArgs: [id],
      );

      expect(maps.length, equals(1));
      final retrievedArticle = DatabaseArticle.fromMap(maps.first);
      expect(retrievedArticle.title, equals('数据库测试文章'));
      expect(retrievedArticle.readOrder, equals(-1));

      // 更新文章
      final updatedArticle = retrievedArticle.copyWith(
        readStatus: article_model.ReadStatus.current,
        readOrder: 0,
        isBookmarked: true,
        updatedAt: DateTime.now(),
      );

      await db.update(
        'articles',
        updatedArticle.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );

      // 验证更新
      final updatedMaps = await db.query(
        'articles',
        where: 'id = ?',
        whereArgs: [id],
      );

      final finalArticle = DatabaseArticle.fromMap(updatedMaps.first);
      expect(finalArticle.readStatus, equals('current'));
      expect(finalArticle.readOrder, equals(0));
      expect(finalArticle.isBookmarked, isTrue);

      // 删除文章
      final deleteCount = await db.delete(
        'articles',
        where: 'id = ?',
        whereArgs: [id],
      );

      expect(deleteCount, equals(1));

      // 验证删除
      final deletedMaps = await db.query(
        'articles',
        where: 'id = ?',
        whereArgs: [id],
      );

      expect(deletedMaps, isEmpty);
    });

    test('批量数据库操作测试', () async {
      final db = await dbHelper.database;

      // 创建多个测试文章
      final articles = List.generate(5, (index) => DatabaseArticle(
        apiId: 'batch-test-api-$index',
        title: '批量测试文章 $index',
        description: '第${index}篇测试文章',
        sourceName: '批量测试来源',
        sourceId: 'batch-test',
        url: 'https://batch.example.com/$index',
        publishedAt: DateTime.now().subtract(Duration(hours: index)),
        readOrder: index - 3, // -2, -1, 0, 1, 2
        readStatus: index == 2 ? article_model.ReadStatus.current : (index < 2 ? article_model.ReadStatus.unread : article_model.ReadStatus.read),
        retentionPolicy: article_model.DataRetentionPolicy.cached,
        isBookmarked: index.isEven, // 0, 2, 4 收藏
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));

      // 批量插入
      final batch = db.batch();
      for (final article in articles) {
        batch.insert('articles', article.toMap());
      }
      final results = await batch.commit();
      expect(results.length, equals(5));

      // 查询所有文章
      final allMaps = await db.query('articles', orderBy: 'read_order ASC');
      expect(allMaps.length, equals(5));

      final allArticles = allMaps.map((map) => DatabaseArticle.fromMap(map)).toList();

      // 验证排序
      for (int i = 0; i < allArticles.length - 1; i++) {
        expect(allArticles[i].readOrder, lessThanOrEqualTo(allArticles[i + 1].readOrder));
      }

      // 查询收藏的文章
      final bookmarkedMaps = await db.query(
        'articles',
        where: 'is_bookmarked = ?',
        whereArgs: [1],
        orderBy: 'created_at DESC',
      );

      expect(bookmarkedMaps.length, equals(3)); // 索引 0, 2, 4 的文章

      // 批量更新收藏状态
      final updateBatch = db.batch();
      for (final map in bookmarkedMaps) {
        final article = DatabaseArticle.fromMap(map);
        updateBatch.update(
          'articles',
          article.copyWith(
            retentionPolicy: article_model.DataRetentionPolicy.bookmarked,
            bookmarkedAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ).toMap(),
          where: 'id = ?',
          whereArgs: [article.id],
        );
      }
      await updateBatch.commit();

      // 验证更新
      final finalMaps = await db.query(
        'articles',
        where: 'is_bookmarked = ? AND retention_policy = ?',
        whereArgs: [1, 'bookmarked'],
      );

      expect(finalMaps.length, equals(3));
    });

    tearDownAll(() async {
      // 清理测试数据库
      final db = await dbHelper.database;
      await db.close();
    });
  });
}