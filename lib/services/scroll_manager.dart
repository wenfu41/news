import 'dart:async';
import 'package:sqflite/sqflite.dart';
import '../data/database_helper.dart';
import '../models/database_article.dart';

/// 滑动管理器 - 处理相对排序和滑动历史
class ScrollManager {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // 当前位置和状态
  int _currentPosition = 0;
  DatabaseArticle? _currentArticle;
  List<DatabaseArticle> _readHistory = []; // 向上滑动历史
  List<DatabaseArticle> _newArticles = []; // 向下滑动缓存
  final List<Function()> _listeners = [];

  // 配置常量
  static const int maxReadHistory = 100; // 最大历史记录数
  static const int maxNewArticles = 20; // 最大新文章缓存数
  static const Duration readHistoryRetention = Duration(days: 15); // 历史记录保留时间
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

  /// 初始化滑动管理器
  Future<void> initialize() async {
    await _loadCurrentArticle();
    await _loadReadHistory();
    await _loadNewArticles();
    await _cleanupOldData();
  }

  /// 加载当前文章
  Future<void> _loadCurrentArticle() async {
    _currentArticle = await _dbHelper.getCurrentArticle();
  }

  /// 加载向上滑动历史
  Future<void> _loadReadHistory() async {
    _readHistory = await _dbHelper.getReadArticles(limit: maxReadHistory);
  }

  /// 加载向下滑动的新文章
  Future<void> _loadNewArticles() async {
    _newArticles = await _dbHelper.getNewArticles(limit: maxNewArticles);
  }

  /// 清理过期数据
  Future<void> _cleanupOldData() async {
    await _dbHelper.cleanupExpiredArticles();
    await _dbHelper.cleanupExcessCacheArticles();
  }

  /// 向上滑动（查看历史）
  Future<DatabaseArticle?> scrollUp() async {
    if (_currentPosition >= _readHistory.length) {
      return null; // 没有更多历史记录
    }

    // 将当前文章标记为已读
    if (_currentArticle != null) {
      await _markAsRead(_currentArticle!);
    }

    // 获取下一篇历史文章
    final nextArticle = _readHistory[_currentPosition];
    _currentPosition++;

    // 设置为新当前文章
    await _setCurrentArticle(nextArticle);

    return nextArticle;
  }

  /// 向下滑动（加载新文章）
  Future<DatabaseArticle?> scrollDown() async {
    if (_currentPosition <= -_newArticles.length) {
      // 尝试从数据库加载更多新文章
      await _loadNewArticles();
      if (_currentPosition <= -_newArticles.length) {
        return null; // 没有更多新文章
      }
    }

    // 将当前文章标记为已读
    if (_currentArticle != null) {
      await _markAsRead(_currentArticle!);
    }

    // 获取下一篇新文章
    final articleIndex = -_currentPosition - 1;
    if (articleIndex < _newArticles.length) {
      final nextArticle = _newArticles[articleIndex];
      _currentPosition--;

      // 设置为新当前文章
      await _setCurrentArticle(nextArticle);

      return nextArticle;
    }

    return null;
  }

  /// 标记文章为已读
  Future<void> _markAsRead(DatabaseArticle article) async {
    await _dbHelper.updateReadOrder(
      article.id!,
      _currentPosition,
      ReadStatus.read,
    );

    // 更新本地状态
    final index = _readHistory.indexWhere((a) => a.id == article.id);
    if (index >= 0) {
      _readHistory[index] = article.copyWith(
        readOrder: _currentPosition,
        readStatus: ReadStatus.read,
        readAt: DateTime.now(),
      );
    }
  }

  /// 设置当前文章
  Future<void> _setCurrentArticle(DatabaseArticle article) async {
    _currentArticle = article.copyWith(
      readOrder: 0,
      readStatus: ReadStatus.current,
    );

    await _dbHelper.updateReadOrder(
      article.id!,
      0,
      ReadStatus.current,
    );

    _notifyListeners();
  }

  /// 添加新文章到缓存
  Future<void> addNewArticles(List<DatabaseArticle> articles) async {
    // 为新文章分配负序号
    int nextOrder = -_currentPosition - _newArticles.length - 1;

    for (final article in articles) {
      final newArticle = article.copyWith(
        readOrder: nextOrder--,
        readStatus: ReadStatus.unread,
        retentionPolicy: DataRetentionPolicy.cached,
      );

      await _dbHelper.insertArticle(newArticle);
    }

    await _loadNewArticles(); // 重新加载新文章列表
    _notifyListeners();
  }

  /// 切换收藏状态
  Future<void> toggleBookmark(DatabaseArticle article) async {
    await _dbHelper.toggleBookmarkWithPolicy(article.id!);

    // 更新本地状态
    final updatedArticle = article.copyWith(
      isBookmarked: !article.isBookmarked,
      bookmarkedAt: !article.isBookmarked ? DateTime.now() : null,
      retentionPolicy: !article.isBookmarked
          ? DataRetentionPolicy.bookmarked
          : DataRetentionPolicy.expired,
      expiresAt: !article.isBookmarked
          ? null
          : DateTime.now().add(cancelledBookmarkRetention),
    );

    // 更新对应的本地列表
    _updateArticleInLists(updatedArticle);

    _notifyListeners();
  }

  /// 更新列表中的文章
  void _updateArticleInLists(DatabaseArticle updatedArticle) {
    // 更新当前文章
    if (_currentArticle?.id == updatedArticle.id) {
      _currentArticle = updatedArticle;
    }

    // 更新历史记录
    final historyIndex = _readHistory.indexWhere((a) => a.id == updatedArticle.id);
    if (historyIndex >= 0) {
      _readHistory[historyIndex] = updatedArticle;
    }

    // 更新新文章缓存
    final newArticlesIndex = _newArticles.indexWhere((a) => a.id == updatedArticle.id);
    if (newArticlesIndex >= 0) {
      _newArticles[newArticlesIndex] = updatedArticle;
    }
  }

  /// 重置所有阅读位置
  Future<void> resetAllPositions() async {
    await _dbHelper.resetAllReadOrders();
    _currentPosition = 0;
    _currentArticle = null;
    _readHistory.clear();
    _newArticles.clear();

    await initialize();
    _notifyListeners();
  }

  /// 获取当前文章
  DatabaseArticle? get currentArticle => _currentArticle;

  /// 获取当前位置
  int get currentPosition => _currentPosition;

  /// 获取向上滑动历史
  List<DatabaseArticle> get readHistory => List.unmodifiable(_readHistory);

  /// 获取向下滑动的新文章
  List<DatabaseArticle> get newArticles => List.unmodifiable(_newArticles);

  /// 检查是否可以向上滑动
  bool get canScrollUp => _currentPosition < _readHistory.length;

  /// 检查是否可以向下滑动
  bool get canScrollDown => _currentPosition > -_newArticles.length;

  /// 获取滑动统计信息
  Map<String, int> getScrollStatistics() {
    return {
      'currentPosition': _currentPosition,
      'readHistoryCount': _readHistory.length,
      'newArticlesCount': _newArticles.length,
      'totalArticles': _readHistory.length + _newArticles.length + (_currentArticle != null ? 1 : 0),
    };
  }

  /// 执行定期清理
  Future<void> performMaintenance() async {
    await _cleanupOldData();
    await _loadReadHistory();
    await _loadNewArticles();
    _notifyListeners();
  }
}