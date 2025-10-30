import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../lib/models/database_article.dart';
import '../../lib/models/source.dart';
import '../../lib/data/database_helper.dart';

void main() {
  group('DatabaseArticle模型测试', () {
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

    test('DatabaseArticle模型创建测试', () {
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
        readStatus: ReadStatus.current,
        retentionPolicy: DataRetentionPolicy.cached,
        isBookmarked: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      expect(article.title, equals('测试文章'));
      expect(article.readOrder, equals(0));
      expect(article.readStatus, equals(ReadStatus.current));
      expect(article.isBookmarked, isFalse);
      expect(article.apiId, equals('test-api-id-1'));
    });

    test('DatabaseArticle copyWith 测试', () {
      final originalArticle = DatabaseArticle(
        id: 1,
        apiId: 'test-api-id-1',
        title: '原始文章',
        description: '原始描述',
        sourceName: '测试来源',
        sourceId: 'test-source',
        url: 'https://example.com/original',
        publishedAt: DateTime.now(),
        readOrder: -1,
        readStatus: ReadStatus.unread,
        retentionPolicy: DataRetentionPolicy.cached,
        isBookmarked: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // 测试复制并修改
      final updatedArticle = originalArticle.copyWith(
        title: '更新后的文章',
        readOrder: 0,
        readStatus: ReadStatus.current,
        isBookmarked: true,
        updatedAt: DateTime.now(),
      );

      expect(updatedArticle.id, equals(originalArticle.id));
      expect(updatedArticle.title, equals('更新后的文章'));
      expect(updatedArticle.readOrder, equals(0));
      expect(updatedArticle.readStatus, equals(ReadStatus.current));
      expect(updatedArticle.isBookmarked, isTrue);
      expect(updatedArticle.apiId, equals(originalArticle.apiId)); // 未修改的字段保持不变
    });

    test('DatabaseArticle toMap 和 fromMap 测试', () {
      final now = DateTime.now();
      final originalArticle = DatabaseArticle(
        id: 1,
        apiId: 'test-api-id-1',
        title: '映射测试文章',
        description: '测试Map转换',
        sourceName: '映射测试来源',
        sourceId: 'map-test',
        url: 'https://map.example.com/test',
        publishedAt: now,
        readOrder: 5,
        readStatus: ReadStatus.read,
        retentionPolicy: DataRetentionPolicy.temporary,
        isBookmarked: true,
        readAt: now,
        bookmarkedAt: now,
        createdAt: now,
        updatedAt: now,
      );

      // 转换为Map
      final articleMap = originalArticle.toMap();

      expect(articleMap['id'], equals(1));
      expect(articleMap['title'], equals('映射测试文章'));
      expect(articleMap['readOrder'], equals(5));
      expect(articleMap['readStatus'], equals('read'));
      expect(articleMap['retentionPolicy'], equals('temporary'));
      expect(articleMap['isBookmarked'], equals(1)); // bool 转换为 int

      // 从Map创建对象
      final restoredArticle = DatabaseArticle.fromMap(articleMap);

      expect(restoredArticle.id, equals(originalArticle.id));
      expect(restoredArticle.title, equals(originalArticle.title));
      expect(restoredArticle.readOrder, equals(originalArticle.readOrder));
      expect(restoredArticle.readStatus, equals(originalArticle.readStatus));
      expect(restoredArticle.retentionPolicy, equals(originalArticle.retentionPolicy));
      expect(restoredArticle.isBookmarked, equals(originalArticle.isBookmarked));
    });

    test('数据库基本CRUD操作测试', () async {
      final db = await dbHelper.database;

      // 插入测试文章
      final article = DatabaseArticle(
        apiId: 'crud-test-api-id',
        title: 'CRUD测试文章',
        description: '用于测试CRUD操作的文章',
        sourceName: 'CRUD测试来源',
        sourceId: 'crud-test',
        url: 'https://crud.example.com/test',
        publishedAt: DateTime.now(),
        readOrder: -1,
        readStatus: ReadStatus.unread,
        retentionPolicy: DataRetentionPolicy.cached,
        isBookmarked: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Create - 插入
      final id = await db.insert('articles', article.toMap());
      expect(id, isA<int>());
      expect(id, greaterThan(0));

      // Read - 读取
      final maps = await db.query(
        'articles',
        where: 'id = ?',
        whereArgs: [id],
      );

      expect(maps.length, equals(1));
      final retrievedArticle = DatabaseArticle.fromMap(maps.first);
      expect(retrievedArticle.title, equals('CRUD测试文章'));
      expect(retrievedArticle.readOrder, equals(-1));
      expect(retrievedArticle.readStatus, equals(ReadStatus.unread));

      // Update - 更新
      final updatedArticle = retrievedArticle.copyWith(
        readStatus: ReadStatus.current,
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
      expect(finalArticle.readStatus, equals(ReadStatus.current));
      expect(finalArticle.readOrder, equals(0));
      expect(finalArticle.isBookmarked, isTrue);

      // Delete - 删除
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
        readStatus: index == 2 ? ReadStatus.current : (index < 2 ? ReadStatus.unread : ReadStatus.read),
        retentionPolicy: DataRetentionPolicy.cached,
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
            retentionPolicy: DataRetentionPolicy.bookmarked,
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

    test('数据库查询条件测试', () async {
      final db = await dbHelper.database;

      // 插入不同类型的文章
      final articles = [
        DatabaseArticle(
          apiId: 'query-test-1',
          title: '未读文章',
          sourceName: '测试来源',
          sourceId: 'query-test',
          url: 'https://query.example.com/1',
          publishedAt: DateTime.now(),
          readOrder: -2,
          readStatus: ReadStatus.unread,
          retentionPolicy: DataRetentionPolicy.cached,
          isBookmarked: false,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        DatabaseArticle(
          apiId: 'query-test-2',
          title: '当前阅读文章',
          sourceName: '测试来源',
          sourceId: 'query-test',
          url: 'https://query.example.com/2',
          publishedAt: DateTime.now(),
          readOrder: 0,
          readStatus: ReadStatus.current,
          retentionPolicy: DataRetentionPolicy.cached,
          isBookmarked: true,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        DatabaseArticle(
          apiId: 'query-test-3',
          title: '已读文章',
          sourceName: '测试来源',
          sourceId: 'query-test',
          url: 'https://query.example.com/3',
          publishedAt: DateTime.now(),
          readOrder: 1,
          readStatus: ReadStatus.read,
          retentionPolicy: DataRetentionPolicy.temporary,
          isBookmarked: false,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      ];

      // 插入数据
      for (final article in articles) {
        await db.insert('articles', article.toMap());
      }

      // 查询未读文章
      final unreadMaps = await db.query(
        'articles',
        where: 'read_status = ?',
        whereArgs: ['unread'],
        orderBy: 'read_order ASC',
      );
      expect(unreadMaps.length, equals(1));
      expect(DatabaseArticle.fromMap(unreadMaps.first).title, equals('未读文章'));

      // 查询已收藏文章
      final bookmarkedMaps = await db.query(
        'articles',
        where: 'is_bookmarked = ?',
        whereArgs: [1],
      );
      expect(bookmarkedMaps.length, equals(1));
      expect(DatabaseArticle.fromMap(bookmarkedMaps.first).title, equals('当前阅读文章'));

      // 查询readOrder <= 0的文章（新文章）
      final newArticlesMaps = await db.query(
        'articles',
        where: 'read_order <= ?',
        whereArgs: [0],
        orderBy: 'read_order ASC',
      );
      expect(newArticlesMaps.length, equals(2));
    });

    tearDownAll(() async {
      // 清理测试数据库
      final db = await dbHelper.database;
      await db.close();
    });
  });
}