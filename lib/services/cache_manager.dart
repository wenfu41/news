import 'dart:async';
import 'package:sqflite/sqflite.dart';
import '../data/database_helper.dart';
import '../models/database_article.dart';

/// 缓存管理器 - 处理新文章缓存和数据管理
class CacheManager {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final List<Function()> _listeners = [];

  // 配置常量
  static const int maxCachedArticles = 20; // 最大缓存文章数
  static const Duration cleanupInterval = Duration(hours: 6); // 清理间隔
  static const Duration cacheRefreshInterval = Duration(hours: 1); // 缓存刷新间隔

  Timer? _cleanupTimer;
  Timer? _refreshTimer;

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

  /// 初始化缓存管理器
  void initialize() {
    _startCleanupTimer();
    _startRefreshTimer();
  }

  /// 启动定期清理定时器
  void _startCleanupTimer() {
    _cleanupTimer?.cancel();
    _cleanupTimer = Timer.periodic(cleanupInterval, (_) {
      performMaintenance();
    });
  }

  /// 启动缓存刷新定时器
  void _startRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(cacheRefreshInterval, (_) {
      refreshCache();
    });
  }

  /// 添加新文章到缓存
  Future<int> cacheArticles(List<DatabaseArticle> articles) async {
    final db = await _dbHelper.database;
    final batch = db.batch();
    final now = DateTime.now();
    int cachedCount = 0;

    // 为新文章分配负序号（表示未读）
    int nextOrder = -1;

    for (final article in articles) {
      final cachedArticle = article.copyWith(
        readOrder: nextOrder--,
        readStatus: ReadStatus.unread,
        retentionPolicy: DataRetentionPolicy.cached,
        createdAt: now,
        updatedAt: now,
      );

      batch.insert(
        'articles',
        cachedArticle.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      cachedCount++;
    }

    await batch.commit();

    // 清理超出限制的缓存文章
    await _cleanupExcessCache();

    _notifyListeners();
    return cachedCount;
  }

  /// 获取缓存的文章（负序号）
  Future<List<DatabaseArticle>> getCachedArticles({int limit = maxCachedArticles}) async {
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'articles',
      where: 'read_order < ?',
      whereArgs: [0],
      orderBy: 'read_order DESC, published_at DESC',
      limit: limit,
    );

    return List.generate(maps.length, (i) {
      return DatabaseArticle.fromMap(maps[i]);
    });
  }

  /// 获取缓存统计信息
  Future<Map<String, dynamic>> getCacheStatistics() async {
    final db = await _dbHelper.database;

    // 总缓存数
    final totalResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM articles WHERE read_order < 0'
    );
    final totalCached = Sqflite.firstIntValue(totalResult) ?? 0;

    // 今日缓存数
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final todayResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM articles WHERE read_order < 0 AND created_at >= ?',
      [todayStart.toIso8601String()]
    );
    final todayCached = Sqflite.firstIntValue(todayResult) ?? 0;

    // 缓存大小（字节）
    final sizeResult = await db.rawQuery('''
      SELECT SUM(LENGTH(title) + LENGTH(COALESCE(description, '')) + LENGTH(COALESCE(content, ''))) as size
      FROM articles
      WHERE read_order < 0
    ''');
    final cacheSize = sizeResult.first['size'] ?? 0;

    // 最旧和最新的缓存时间
    final oldestResult = await db.rawQuery('''
      SELECT MIN(created_at) as oldest FROM articles WHERE read_order < 0
    ''');
    final newestResult = await db.rawQuery('''
      SELECT MAX(created_at) as newest FROM articles WHERE read_order < 0
    ''');

    return {
      'total': totalCached,
      'today': todayCached,
      'sizeBytes': cacheSize,
      'oldest': oldestResult.first['oldest'],
      'newest': newestResult.first['newest'],
      'maxLimit': maxCachedArticles,
      'usagePercentage': totalCached / maxCachedArticles,
    };
  }

  /// 清理超出限制的缓存文章
  Future<int> _cleanupExcessCache() async {
    return await _dbHelper.cleanupExcessCacheArticles();
  }

  /// 清理过期的缓存文章
  Future<int> cleanupExpiredCache() async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(const Duration(days: 7));

    // 删除7天前创建且未收藏的缓存文章
    return await db.delete(
      'articles',
      where: '''
        read_order < 0 AND
        created_at < ? AND
        is_bookmarked = 0 AND
        read_status = 'unread'
      ''',
      whereArgs: [sevenDaysAgo.toIso8601String()],
    );
  }

  /// 执行维护操作
  Future<void> performMaintenance() async {
    final cleanedExpired = await cleanupExpiredCache();
    final cleanedExcess = await _cleanupExcessCache();

    print('缓存维护完成：清理过期文章 $cleanedExpired 篇，清理超出限制文章 $cleanedExcess 篇');
    _notifyListeners();
  }

  /// 刷新缓存（获取最新文章）
  Future<void> refreshCache() async {
    // 这里可以触发API请求获取最新文章
    // 由于API集成在其他地方，这里只是标记需要刷新
    _notifyListeners();
  }

  /// 清空所有缓存
  Future<int> clearCache() async {
    final db = await _dbHelper.database;

    final result = await db.delete(
      'articles',
      where: 'read_order < ? AND is_bookmarked = 0',
      whereArgs: [0],
    );

    _notifyListeners();
    return result;
  }

  /// 获取缓存命中率
  Future<double> getCacheHitRate() async {
    final db = await _dbHelper.database;

    // 总文章数
    final totalResult = await db.rawQuery('SELECT COUNT(*) as count FROM articles');
    final total = Sqflite.firstIntValue(totalResult) ?? 0;

    // 已读文章数
    final readResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM articles WHERE read_status != "unread"'
    );
    final read = Sqflite.firstIntValue(readResult) ?? 0;

    if (total == 0) return 0.0;
    return read / total;
  }

  /// 预加载缓存（根据用户偏好预加载可能感兴趣的文章）
  Future<void> preloadCache(List<String> preferredSources) async {
    final db = await _dbHelper.database;

    // 根据用户偏好来源获取文章
    String whereClause = 'read_order < 0 AND is_bookmarked = 0';
    List<dynamic> whereArgs = [-1, 0];

    if (preferredSources.isNotEmpty) {
      final placeholders = List.filled(preferredSources.length, '?').join(',');
      whereClause += ' AND source_name IN ($placeholders)';
      whereArgs.addAll(preferredSources);
    }

    final List<Map<String, dynamic>> maps = await db.query(
      'articles',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'published_at DESC',
      limit: 10,
    );

    // 将这些文章保持在缓存中
    print('预加载了 ${maps.length} 篇偏好文章');
  }

  /// 获取缓存健康状况
  Future<Map<String, dynamic>> getCacheHealth() async {
    final stats = await getCacheStatistics();
    final hitRate = await getCacheHitRate();

    // 评估缓存健康状况
    String health = 'excellent';
    List<String> issues = [];

    if (stats['usagePercentage'] > 0.9) {
      health = 'warning';
      issues.add('缓存使用率过高');
    }

    if (hitRate < 0.3) {
      health = 'warning';
      issues.add('缓存命中率过低');
    }

    if (stats['sizeBytes'] > 50 * 1024 * 1024) { // 50MB
      health = 'warning';
      issues.add('缓存占用空间过大');
    }

    if (health == 'excellent' && stats['total'] == 0) {
      health = 'empty';
      issues.add('缓存为空');
    }

    return {
      'status': health,
      'issues': issues,
      'statistics': stats,
      'hitRate': hitRate,
      'recommendations': _getRecommendations(stats, hitRate),
    };
  }

  /// 获取缓存优化建议
  List<String> _getRecommendations(Map<String, dynamic> stats, double hitRate) {
    final List<String> recommendations = [];

    if (stats['usagePercentage'] > 0.8) {
      recommendations.add('考虑增加缓存限制或更频繁地清理');
    }

    if (hitRate < 0.5) {
      recommendations.add('优化文章推荐算法以提高缓存命中率');
    }

    if (stats['sizeBytes'] > 30 * 1024 * 1024) { // 30MB
      recommendations.add('考虑压缩文章内容或减少缓存大小');
    }

    if (recommendations.isEmpty) {
      recommendations.add('缓存状态良好，继续保持');
    }

    return recommendations;
  }

  /// 导出缓存统计报告
  Future<Map<String, dynamic>> exportCacheReport() async {
    final stats = await getCacheStatistics();
    final health = await getCacheHealth();

    return {
      'timestamp': DateTime.now().toIso8601String(),
      'statistics': stats,
      'health': health,
      'configuration': {
        'maxCachedArticles': maxCachedArticles,
        'cleanupInterval': cleanupInterval.inHours,
        'refreshInterval': cacheRefreshInterval.inHours,
      },
    };
  }

  /// 销毁缓存管理器
  void dispose() {
    _cleanupTimer?.cancel();
    _refreshTimer?.cancel();
    _listeners.clear();
  }
}