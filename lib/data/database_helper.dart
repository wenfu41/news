import 'dart:async';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/database_article.dart';

class DatabaseHelper {
  static const String _databaseName = 'news_database.db';
  static const int _databaseVersion = 2; // 升级版本以支持相对排序
  static const String _tableName = 'articles';

  static Database? _database;

  // 单例模式
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  // 获取数据库实例
  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  // 初始化数据库
  Future<Database> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  // 创建数据库表
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        api_id TEXT UNIQUE NOT NULL,
        title TEXT NOT NULL,
        description TEXT,
        content TEXT,
        author TEXT,
        source_name TEXT NOT NULL,
        source_id TEXT,
        url TEXT NOT NULL UNIQUE,
        image_url TEXT,
        published_at DATETIME NOT NULL,
        is_bookmarked INTEGER DEFAULT 0,
        is_read INTEGER DEFAULT 0,
        -- 新增相对排序字段
        read_order INTEGER DEFAULT 0,
        read_status TEXT DEFAULT 'unread',
        retention_policy TEXT DEFAULT 'cached',
        read_at DATETIME,
        bookmarked_at DATETIME,
        expires_at DATETIME,
        created_at DATETIME NOT NULL,
        updated_at DATETIME NOT NULL
      )
    ''');

    // 创建索引
    await db.execute('CREATE INDEX idx_articles_published_at ON $_tableName(published_at DESC)');
    await db.execute('CREATE INDEX idx_articles_api_id ON $_tableName(api_id)');
    await db.execute('CREATE INDEX idx_articles_is_bookmarked ON $_tableName(is_bookmarked)');
    await db.execute('CREATE INDEX idx_articles_is_read ON $_tableName(is_read)');
    await db.execute('CREATE INDEX idx_articles_updated_at ON $_tableName(updated_at DESC)');
    // 新增索引以支持相对排序
    await db.execute('CREATE INDEX idx_articles_read_order ON $_tableName(read_order)');
    await db.execute('CREATE INDEX idx_articles_read_status ON $_tableName(read_status)');
    await db.execute('CREATE INDEX idx_articles_retention_policy ON $_tableName(retention_policy)');
    await db.execute('CREATE INDEX idx_articles_expires_at ON $_tableName(expires_at)');
  }

  // 数据库升级
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // 版本1升级到版本2：添加相对排序字段
      await db.execute('ALTER TABLE $_tableName ADD COLUMN read_order INTEGER DEFAULT 0');
      await db.execute('ALTER TABLE $_tableName ADD COLUMN read_status TEXT DEFAULT "unread"');
      await db.execute('ALTER TABLE $_tableName ADD COLUMN retention_policy TEXT DEFAULT "cached"');
      await db.execute('ALTER TABLE $_tableName ADD COLUMN read_at DATETIME');
      await db.execute('ALTER TABLE $_tableName ADD COLUMN bookmarked_at DATETIME');
      await db.execute('ALTER TABLE $_tableName ADD COLUMN expires_at DATETIME');

      // 创建新索引
      await db.execute('CREATE INDEX idx_articles_read_order ON $_tableName(read_order)');
      await db.execute('CREATE INDEX idx_articles_read_status ON $_tableName(read_status)');
      await db.execute('CREATE INDEX idx_articles_retention_policy ON $_tableName(retention_policy)');
      await db.execute('CREATE INDEX idx_articles_expires_at ON $_tableName(expires_at)');

      // 为现有文章设置默认的保留策略
      final now = DateTime.now();
      await db.update(
        _tableName,
        {
          'retention_policy': 'cached',
          'read_status': 'unread',
          'read_order': 0,
          'updated_at': now.toIso8601String(),
        },
      );
    }
  }

  // 插入文章
  Future<int> insertArticle(DatabaseArticle article) async {
    final db = await database;
    return await db.insert(
      _tableName,
      article.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // 批量插入文章
  Future<void> insertArticles(List<DatabaseArticle> articles) async {
    final db = await database;
    final batch = db.batch();

    for (final article in articles) {
      batch.insert(
        _tableName,
        article.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit();
  }

  // 获取所有文章
  Future<List<DatabaseArticle>> getAllArticles({
    int? limit,
    int? offset,
    bool? onlyBookmarked,
    bool? unreadOnly,
  }) async {
    final db = await database;
    final now = DateTime.now();
    final twentyFourHoursAgo = now.subtract(const Duration(hours: 24));

    String whereClause = '';
    List<dynamic> whereArgs = [];

    if (onlyBookmarked == true) {
      // 收藏的文章：显示所有收藏的文章，不限制时间
      whereClause += 'is_bookmarked = ?';
      whereArgs.add(1);
    } else {
      // 非收藏文章：显示24小时内的文章 + 未过期的文章
      whereClause += '''
        (is_bookmarked = 1) OR
        (is_bookmarked = 0 AND (published_at >= ? OR expires_at IS NULL OR expires_at > ?))
      ''';
      whereArgs.add(twentyFourHoursAgo.toIso8601String());
      whereArgs.add(now.toIso8601String());
    }

    if (unreadOnly == true) {
      if (whereClause.isNotEmpty) whereClause += ' AND ';
      whereClause += 'is_read = ?';
      whereArgs.add(0);
    }

    final orderBy = 'published_at DESC';
    final limitClause = limit != null ? 'LIMIT $limit' : '';
    final offsetClause = offset != null ? 'OFFSET $offset' : '';

    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: whereClause.isNotEmpty ? whereClause : null,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );

    return List.generate(maps.length, (i) {
      return DatabaseArticle.fromMap(maps[i]);
    });
  }

  // 根据API ID获取文章
  Future<DatabaseArticle?> getArticleByApiId(String apiId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: 'api_id = ?',
      whereArgs: [apiId],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return DatabaseArticle.fromMap(maps.first);
    }
    return null;
  }

  // 根据URL获取文章
  Future<DatabaseArticle?> getArticleByUrl(String url) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: 'url = ?',
      whereArgs: [url],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return DatabaseArticle.fromMap(maps.first);
    }
    return null;
  }

  // 更新文章
  Future<int> updateArticle(DatabaseArticle article) async {
    final db = await database;
    return await db.update(
      _tableName,
      article.toMap(),
      where: 'id = ?',
      whereArgs: [article.id],
    );
  }

  // 切换收藏状态
  Future<int> toggleBookmark(int id) async {
    final db = await database;
    final now = DateTime.now();

    // 先获取当前文章状态
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) return 0;

    final article = DatabaseArticle.fromMap(maps.first);
    final isCurrentlyBookmarked = article.isBookmarked;

    if (isCurrentlyBookmarked) {
      // 取消收藏：设置24小时后过期（从取消收藏时刻开始）
      return await db.update(
        _tableName,
        {
          'is_bookmarked': 0,
          'bookmarked_at': null,
          'expires_at': now.add(const Duration(hours: 24)).toIso8601String(),
          'updated_at': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    } else {
      // 添加收藏：清除过期时间
      return await db.update(
        _tableName,
        {
          'is_bookmarked': 1,
          'bookmarked_at': now.toIso8601String(),
          'expires_at': null,
          'updated_at': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }

  // 标记为已读
  Future<int> markAsRead(int id) async {
    final db = await database;
    return await db.update(
      _tableName,
      {
        'is_read': 1,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // 删除文章
  Future<int> deleteArticle(int id) async {
    final db = await database;
    return await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // 删除旧文章（保留30天内的和收藏的文章）
  Future<int> deleteOldArticles() async {
    final db = await database;
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    return await db.delete(
      _tableName,
      where: 'published_at < ? AND is_bookmarked = 0',
      whereArgs: [thirtyDaysAgo.toIso8601String()],
    );
  }

  // 获取统计信息
  Future<Map<String, int>> getStatistics() async {
    final db = await database;

    final totalResult = await db.rawQuery('SELECT COUNT(*) as count FROM $_tableName');
    final bookmarkedResult = await db.rawQuery('SELECT COUNT(*) as count FROM $_tableName WHERE is_bookmarked = 1');
    final readResult = await db.rawQuery('SELECT COUNT(*) as count FROM $_tableName WHERE is_read = 1');

    return {
      'total': Sqflite.firstIntValue(totalResult) ?? 0,
      'bookmarked': Sqflite.firstIntValue(bookmarkedResult) ?? 0,
      'read': Sqflite.firstIntValue(readResult) ?? 0,
    };
  }

  // ============== 相对排序功能支持 ==============

  // 获取当前文章（read_order = 0）
  Future<DatabaseArticle?> getCurrentArticle() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: 'read_order = ?',
      whereArgs: [0],
      orderBy: 'updated_at DESC',
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return DatabaseArticle.fromMap(maps.first);
    }
    return null;
  }

  // 获取向上滑动过的文章（read_order > 0）
  Future<List<DatabaseArticle>> getReadArticles({int limit = 100}) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: 'read_order > ?',
      whereArgs: [0],
      orderBy: 'read_order ASC',
      limit: limit,
    );

    return List.generate(maps.length, (i) {
      return DatabaseArticle.fromMap(maps[i]);
    });
  }

  // 获取向下滑动的新文章（read_order < 0）
  Future<List<DatabaseArticle>> getNewArticles({int limit = 20}) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: 'read_order < ?',
      whereArgs: [0],
      orderBy: 'read_order DESC, published_at DESC',
      limit: limit,
    );

    return List.generate(maps.length, (i) {
      return DatabaseArticle.fromMap(maps[i]);
    });
  }

  // 更新文章阅读顺序
  Future<int> updateReadOrder(int id, int readOrder, ReadStatus readStatus) async {
    final db = await database;
    final now = DateTime.now();

    return await db.update(
      _tableName,
      {
        'read_order': readOrder,
        'read_status': readStatus.name,
        'read_at': readStatus == ReadStatus.read ? now.toIso8601String() : null,
        'updated_at': now.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // 批量更新文章阅读顺序（向上滑动时使用）
  Future<void> updateReadOrderBatch(List<int> articleIds, int startOrder) async {
    final db = await database;
    final batch = db.batch();
    final now = DateTime.now();

    for (int i = 0; i < articleIds.length; i++) {
      batch.update(
        _tableName,
        {
          'read_order': startOrder + i,
          'read_status': ReadStatus.read.name,
          'read_at': now.toIso8601String(),
          'retention_policy': DataRetentionPolicy.temporary.name,
          'updated_at': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [articleIds[i]],
      );
    }

    await batch.commit();
  }

  // 切换收藏状态并设置过期时间
  Future<int> toggleBookmarkWithPolicy(int id) async {
    final db = await database;
    final now = DateTime.now();

    // 先获取当前文章状态
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) return 0;

    final article = DatabaseArticle.fromMap(maps.first);
    final isCurrentlyBookmarked = article.isBookmarked;

    if (isCurrentlyBookmarked) {
      // 取消收藏，设置30天后过期
      return await db.update(
        _tableName,
        {
          'is_bookmarked': 0,
          'bookmarked_at': null,
          'retention_policy': DataRetentionPolicy.expired.name,
          'expires_at': now.add(const Duration(days: 30)).toIso8601String(),
          'updated_at': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    } else {
      // 添加收藏，永久保存
      return await db.update(
        _tableName,
        {
          'is_bookmarked': 1,
          'bookmarked_at': now.toIso8601String(),
          'retention_policy': DataRetentionPolicy.bookmarked.name,
          'expires_at': null,
          'updated_at': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }

  // 清理过期文章（15天的临时文章和30天的取消收藏文章）
  Future<int> cleanupExpiredArticles() async {
    final db = await database;
    final now = DateTime.now();
    final fifteenDaysAgo = now.subtract(const Duration(days: 15));
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));

    return await db.delete(
      _tableName,
      where: '''
        (retention_policy = 'temporary' AND read_at < ? AND is_bookmarked = 0) OR
        (retention_policy = 'expired' AND expires_at < ?)
      ''',
      whereArgs: [
        fifteenDaysAgo.toIso8601String(),
        thirtyDaysAgo.toIso8601String(),
      ],
    );
  }

  // 清理超出限制的缓存文章（保留最新的20条）
  Future<int> cleanupExcessCacheArticles() async {
    final db = await database;

    // 获取所有缓存文章，按更新时间排序
    final List<Map<String, dynamic>> maps = await db.query(
      _tableName,
      where: "retention_policy = 'cached' AND is_bookmarked = 0",
      orderBy: 'updated_at DESC',
    );

    if (maps.length <= 20) return 0;

    // 删除超出20条的文章
    final articlesToDelete = maps.skip(20).toList();
    int deletedCount = 0;

    for (final map in articlesToDelete) {
      final result = await db.delete(
        _tableName,
        where: 'id = ?',
        whereArgs: [map['id']],
      );
      deletedCount += result;
    }

    return deletedCount;
  }

  // 重置所有文章的阅读顺序（用于重新开始阅读）
  Future<int> resetAllReadOrders() async {
    final db = await database;
    final now = DateTime.now();

    return await db.update(
      _tableName,
      {
        'read_order': 0,
        'read_status': 'unread',
        'retention_policy': 'cached',
        'read_at': null,
        'updated_at': now.toIso8601String(),
      },
    );
  }

  // 清空数据库
  Future<void> clearDatabase() async {
    final db = await database;
    await db.delete(_tableName);
  }

  // 关闭数据库
  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}