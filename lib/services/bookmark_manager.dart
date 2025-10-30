import 'dart:async';
import 'package:sqflite/sqflite.dart';
import '../data/database_helper.dart';
import '../models/database_article.dart';

/// 收藏管理器 - 处理文章收藏和取消收藏
class BookmarkManager {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final List<Function()> _listeners = [];

  // 配置常量
  static const Duration cancelledBookmarkRetention = Duration(days: 30); // 取消收藏保留时间

  /// 添加监听器
  void addListener(Function() listener) {
    _listeners.add(listener);
  }

  /// 移除监听器
  void removeListener(Function() listener) {
    _listeners.remove(listener);
  }

  /// 通知所有监听器
  void _notifyListeners() {
    for (final listener in _listeners) {
      listener();
    }
  }

  /// 切换文章收藏状态
  Future<bool> toggleBookmark(int articleId) async {
    await _dbHelper.toggleBookmarkWithPolicy(articleId);
    _notifyListeners();

    // 获取更新后的状态
    final updatedArticle = await _getArticleById(articleId);
    return updatedArticle?.isBookmarked ?? false;
  }

  /// 获取文章
  Future<DatabaseArticle?> _getArticleById(int id) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'articles',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return DatabaseArticle.fromMap(maps.first);
    }
    return null;
  }

  /// 获取所有收藏的文章
  Future<List<DatabaseArticle>> getBookmarkedArticles({
    int? limit,
    int? offset,
  }) async {
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'articles',
      where: 'is_bookmarked = ?',
      whereArgs: [1],
      orderBy: 'bookmarked_at DESC, updated_at DESC',
      limit: limit,
      offset: offset,
    );

    return List.generate(maps.length, (i) {
      return DatabaseArticle.fromMap(maps[i]);
    });
  }

  /// 获取收藏统计信息
  Future<Map<String, dynamic>> getBookmarkStatistics() async {
    final db = await _dbHelper.database;

    // 总收藏数
    final totalResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM articles WHERE is_bookmarked = 1'
    );
    final totalBookmarked = Sqflite.firstIntValue(totalResult) ?? 0;

    // 今日收藏数
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final todayResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM articles WHERE is_bookmarked = 1 AND bookmarked_at >= ?',
      [todayStart.toIso8601String()]
    );
    final todayBookmarked = Sqflite.firstIntValue(todayResult) ?? 0;

    // 本周收藏数
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final weekStartNormalized = DateTime(weekStart.year, weekStart.month, weekStart.day);
    final weekResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM articles WHERE is_bookmarked = 1 AND bookmarked_at >= ?',
      [weekStartNormalized.toIso8601String()]
    );
    final weekBookmarked = Sqflite.firstIntValue(weekResult) ?? 0;

    // 本月收藏数
    final monthStart = DateTime(today.year, today.month, 1);
    final monthResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM articles WHERE is_bookmarked = 1 AND bookmarked_at >= ?',
      [monthStart.toIso8601String()]
    );
    final monthBookmarked = Sqflite.firstIntValue(monthResult) ?? 0;

    return {
      'total': totalBookmarked,
      'today': todayBookmarked,
      'thisWeek': weekBookmarked,
      'thisMonth': monthBookmarked,
    };
  }

  /// 搜索收藏的文章
  Future<List<DatabaseArticle>> searchBookmarkedArticles(
    String query, {
    int? limit,
    int? offset,
  }) async {
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'articles',
      where: 'is_bookmarked = ? AND (title LIKE ? OR description LIKE ?)',
      whereArgs: [1, '%$query%', '%$query%'],
      orderBy: 'bookmarked_at DESC',
      limit: limit,
      offset: offset,
    );

    return List.generate(maps.length, (i) {
      return DatabaseArticle.fromMap(maps[i]);
    });
  }

  /// 按来源分组获取收藏
  Future<Map<String, List<DatabaseArticle>>> getBookmarkedArticlesBySource() async {
    final articles = await getBookmarkedArticles();
    final Map<String, List<DatabaseArticle>> grouped = {};

    for (final article in articles) {
      final source = article.sourceName;
      if (!grouped.containsKey(source)) {
        grouped[source] = [];
      }
      grouped[source]!.add(article);
    }

    return grouped;
  }

  /// 获取即将过期的取消收藏文章（7天内）
  Future<List<DatabaseArticle>> getExpiringCancelledBookmarks() async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final sevenDaysFromNow = now.add(const Duration(days: 7));

    final List<Map<String, dynamic>> maps = await db.query(
      'articles',
      where: 'retention_policy = ? AND expires_at <= ? AND expires_at > ?',
      whereArgs: [
        'expired',
        sevenDaysFromNow.toIso8601String(),
        now.toIso8601String(),
      ],
      orderBy: 'expires_at ASC',
    );

    return List.generate(maps.length, (i) {
      return DatabaseArticle.fromMap(maps[i]);
    });
  }

  /// 恢复收藏（重新收藏已取消的文章）
  Future<bool> restoreBookmark(int articleId) async {
    final db = await _dbHelper.database;
    final now = DateTime.now();

    final result = await db.update(
      'articles',
      {
        'is_bookmarked': 1,
        'bookmarked_at': now.toIso8601String(),
        'retention_policy': 'bookmarked',
        'expires_at': null,
        'updated_at': now.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [articleId],
    );

    if (result > 0) {
      _notifyListeners();
      return true;
    }
    return false;
  }

  /// 批量取消收藏
  Future<int> batchUnbookmark(List<int> articleIds) async {
    final db = await _dbHelper.database;
    final batch = db.batch();
    final now = DateTime.now();
    final expiresAt = now.add(cancelledBookmarkRetention);

    for (final id in articleIds) {
      batch.update(
        'articles',
        {
          'is_bookmarked': 0,
          'bookmarked_at': null,
          'retention_policy': 'expired',
          'expires_at': expiresAt.toIso8601String(),
          'updated_at': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    }

    final results = await batch.commit();
    final totalUpdated = results.fold<int>(0, (sum, result) => sum + (result as int));

    if (totalUpdated > 0) {
      _notifyListeners();
    }

    return totalUpdated;
  }

  /// 批量收藏
  Future<int> batchBookmark(List<int> articleIds) async {
    final db = await _dbHelper.database;
    final batch = db.batch();
    final now = DateTime.now();

    for (final id in articleIds) {
      batch.update(
        'articles',
        {
          'is_bookmarked': 1,
          'bookmarked_at': now.toIso8601String(),
          'retention_policy': 'bookmarked',
          'expires_at': null,
          'updated_at': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    }

    final results = await batch.commit();
    final totalUpdated = results.fold<int>(0, (sum, result) => sum + (result as int));

    if (totalUpdated > 0) {
      _notifyListeners();
    }

    return totalUpdated;
  }

  /// 导出收藏列表
  Future<List<Map<String, dynamic>>> exportBookmarks() async {
    final articles = await getBookmarkedArticles();

    return articles.map((article) => {
      'title': article.title,
      'description': article.description,
      'url': article.url,
      'author': article.author,
      'sourceName': article.sourceName,
      'publishedAt': article.publishedAt.toIso8601String(),
      'bookmarkedAt': article.bookmarkedAt?.toIso8601String(),
    }).toList();
  }

  /// 清理过期的取消收藏文章
  Future<int> cleanupExpiredCancelledBookmarks() async {
    return await _dbHelper.cleanupExpiredArticles();
  }

  /// 获取收藏活跃度（按天统计）
  Future<Map<String, int>> getBookmarkActivityByDays(int days) async {
    final db = await _dbHelper.database;
    final startDate = DateTime.now().subtract(Duration(days: days));

    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT DATE(bookmarked_at) as date, COUNT(*) as count
      FROM articles
      WHERE is_bookmarked = 1 AND bookmarked_at >= ?
      GROUP BY DATE(bookmarked_at)
      ORDER BY date DESC
    ''', [startDate.toIso8601String()]);

    final Map<String, int> activity = {};
    for (final map in maps) {
      activity[map['date'] as String] = map['count'] as int;
    }

    return activity;
  }

  /// 检查文章是否收藏
  Future<bool> isBookmarked(int articleId) async {
    final article = await _getArticleById(articleId);
    return article?.isBookmarked ?? false;
  }

  /// 获取最热门的收藏来源
  Future<List<Map<String, dynamic>>> getTopBookmarkedSources(int limit) async {
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT source_name, COUNT(*) as count
      FROM articles
      WHERE is_bookmarked = 1
      GROUP BY source_name
      ORDER BY count DESC
      LIMIT ?
    ''', [limit]);

    return maps;
  }
}