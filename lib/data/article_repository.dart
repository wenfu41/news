import 'dart:async';
import '../models/database_article.dart';
import '../models/article.dart';
import '../models/source.dart';
import 'database_helper.dart';

class ArticleRepository {
  final DatabaseHelper _databaseHelper;

  ArticleRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  /// 获取所有文章
  Future<List<DatabaseArticle>> getArticles({
    int? limit,
    int? offset,
    bool onlyBookmarked = false,
    bool unreadOnly = false,
  }) async {
    return await _databaseHelper.getAllArticles(
      limit: limit,
      offset: offset,
      onlyBookmarked: onlyBookmarked,
      unreadOnly: unreadOnly,
    );
  }

  /// 根据API ID获取文章
  Future<DatabaseArticle?> getArticleByApiId(String apiId) async {
    return await _databaseHelper.getArticleByApiId(apiId);
  }

  /// 根据URL获取文章
  Future<DatabaseArticle?> getArticleByUrl(String url) async {
    return await _databaseHelper.getArticleByUrl(url);
  }

  /// 保存文章
  Future<int> saveArticle(Article article) async {
    final dbArticle = _convertToDatabaseArticle(article);
    return await _databaseHelper.insertArticle(dbArticle);
  }

  /// 批量保存文章
  Future<void> saveArticles(List<Article> articles) async {
    final dbArticles = articles.map(_convertToDatabaseArticle).toList();
    await _databaseHelper.insertArticles(dbArticles);
  }

  /// 更新文章
  Future<int> updateArticle(DatabaseArticle article) async {
    return await _databaseHelper.updateArticle(article);
  }

  /// 切换收藏状态
  Future<int> toggleBookmark(int articleId) async {
    return await _databaseHelper.toggleBookmark(articleId);
  }

  /// 标记文章为已读
  Future<int> markAsRead(int articleId) async {
    return await _databaseHelper.markAsRead(articleId);
  }

  /// 删除文章
  Future<int> deleteArticle(int articleId) async {
    return await _databaseHelper.deleteArticle(articleId);
  }

  /// 清理旧文章
  Future<int> cleanupOldArticles() async {
    return await _databaseHelper.deleteOldArticles();
  }

  /// 获取统计信息
  Future<Map<String, int>> getStatistics() async {
    return await _databaseHelper.getStatistics();
  }

  /// 清空数据库
  Future<void> clearAllArticles() async {
    await _databaseHelper.clearDatabase();
  }

  /// 同步文章（先检查是否存在，不存在则插入）
  Future<void> syncArticles(List<Article> articles) async {
    for (final article in articles) {
      final existingArticle = await getArticleByUrl(article.url);
      if (existingArticle == null) {
        await saveArticle(article);
      }
    }
  }

  /// 搜索文章（本地搜索）- 搜索30天内的所有新闻
  Future<List<DatabaseArticle>> searchArticles(String query) async {
    final db = await _databaseHelper.database;
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));

    // 搜索30天内的所有新闻（包括已读和未读）
    final List<Map<String, dynamic>> maps = await db.query(
      'articles',
      where: '''
        (title LIKE ? OR description LIKE ? OR content LIKE ?) AND
        (published_at >= ? OR is_bookmarked = 1)
      ''',
      whereArgs: [
        '%$query%', '%$query%', '%$query%',
        thirtyDaysAgo.toIso8601String(),
      ],
      orderBy: 'published_at DESC',
      limit: 50,
    );

    return maps.map((map) => DatabaseArticle.fromMap(map)).toList();
  }

  /// 获取收藏的文章
  Future<List<DatabaseArticle>> getBookmarkedArticles({int? limit, int? offset}) async {
    return await getArticles(
      limit: limit,
      offset: offset,
      onlyBookmarked: true,
    );
  }

  /// 获取未读文章数量
  Future<int> getUnreadCount() async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM articles WHERE is_read = 0'
    );
    return result.first['count'] as int? ?? 0;
  }

  /// 将API文章转换为数据库文章
  DatabaseArticle _convertToDatabaseArticle(Article article) {
    final now = DateTime.now();

    return DatabaseArticle(
      apiId: _generateApiId(article),
      title: article.title,
      description: article.description,
      content: article.content,
      author: article.author,
      sourceName: article.source.name,
      sourceId: article.source.id,
      url: article.url,
      imageUrl: article.urlToImage,
      publishedAt: article.publishedAt,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// 生成API ID（用于数据库唯一标识）
  String _generateApiId(Article article) {
    // 使用URL的哈希值作为API ID，确保唯一性
    return article.url.hashCode.toString();
  }

  /// 关闭数据库连接
  Future<void> close() async {
    await _databaseHelper.close();
  }
}