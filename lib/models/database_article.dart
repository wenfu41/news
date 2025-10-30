import 'package:equatable/equatable.dart';

// 阅读状态枚举（与Article模型保持一致）
enum ReadStatus {
  unread,    // 未读
  current,   // 当前阅读（序号0）
  read,      // 已读（向上滑动过）
  archived,  // 归档
}

// 数据保留策略枚举（与Article模型保持一致）
enum DataRetentionPolicy {
  temporary,    // 临时（15天删除）
  cached,       // 缓存（20条限制）
  bookmarked,   // 收藏（永久保存）
  expired,      // 过期（30天删除）
}

class DatabaseArticle extends Equatable {
  final int? id;
  final String apiId;
  final String title;
  final String? description;
  final String? content;
  final String? author;
  final String sourceName;
  final String? sourceId;
  final String url;
  final String? imageUrl;
  final DateTime publishedAt;
  final bool isBookmarked;
  final bool isRead;
  // 新增字段支持相对排序
  final int readOrder;                    // 阅读顺序（当前文章为0，向上滑动为正数，向下滑动为负数）
  final ReadStatus readStatus;             // 阅读状态
  final DataRetentionPolicy retentionPolicy; // 数据保留策略
  final DateTime? readAt;                  // 阅读时间
  final DateTime? bookmarkedAt;            // 收藏时间
  final DateTime? expiresAt;               // 过期时间
  final DateTime createdAt;
  final DateTime updatedAt;

  const DatabaseArticle({
    this.id,
    required this.apiId,
    required this.title,
    this.description,
    this.content,
    this.author,
    required this.sourceName,
    this.sourceId,
    required this.url,
    this.imageUrl,
    required this.publishedAt,
    this.isBookmarked = false,
    this.isRead = false,
    // 新增字段默认值
    this.readOrder = 0,              // 阅读顺序（当前文章为0，向上滑动为正数，向下滑动为负数）
    this.readStatus = ReadStatus.unread,  // 阅读状态
    this.retentionPolicy = DataRetentionPolicy.cached,  // 数据保留策略
    this.readAt,                      // 阅读时间
    this.bookmarkedAt,                // 收藏时间
    this.expiresAt,                   // 过期时间
    required this.createdAt,
    required this.updatedAt,
  });

  DatabaseArticle copyWith({
    int? id,
    String? apiId,
    String? title,
    String? description,
    String? content,
    String? author,
    String? sourceName,
    String? sourceId,
    String? url,
    String? imageUrl,
    DateTime? publishedAt,
    bool? isBookmarked,
    bool? isRead,
    int? readOrder,
    ReadStatus? readStatus,
    DataRetentionPolicy? retentionPolicy,
    DateTime? readAt,
    DateTime? bookmarkedAt,
    DateTime? expiresAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DatabaseArticle(
      id: id ?? this.id,
      apiId: apiId ?? this.apiId,
      title: title ?? this.title,
      description: description ?? this.description,
      content: content ?? this.content,
      author: author ?? this.author,
      sourceName: sourceName ?? this.sourceName,
      sourceId: sourceId ?? this.sourceId,
      url: url ?? this.url,
      imageUrl: imageUrl ?? this.imageUrl,
      publishedAt: publishedAt ?? this.publishedAt,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      isRead: isRead ?? this.isRead,
      readOrder: readOrder ?? this.readOrder,
      readStatus: readStatus ?? this.readStatus,
      retentionPolicy: retentionPolicy ?? this.retentionPolicy,
      readAt: readAt ?? this.readAt,
      bookmarkedAt: bookmarkedAt ?? this.bookmarkedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'api_id': apiId,
      'title': title,
      'description': description,
      'content': content,
      'author': author,
      'source_name': sourceName,
      'source_id': sourceId,
      'url': url,
      'image_url': imageUrl,
      'published_at': publishedAt.toIso8601String(),
      'is_bookmarked': isBookmarked ? 1 : 0,
      'is_read': isRead ? 1 : 0,
      // 新增字段
      'read_order': readOrder,
      'read_status': readStatus.name,
      'retention_policy': retentionPolicy.name,
      'read_at': readAt?.toIso8601String(),
      'bookmarked_at': bookmarkedAt?.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory DatabaseArticle.fromMap(Map<String, dynamic> map) {
    return DatabaseArticle(
      id: map['id']?.toInt(),
      apiId: map['api_id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'],
      content: map['content'],
      author: map['author'],
      sourceName: map['source_name'] ?? '',
      sourceId: map['source_id'],
      url: map['url'] ?? '',
      imageUrl: map['image_url'],
      publishedAt: DateTime.parse(map['published_at']),
      isBookmarked: (map['is_bookmarked'] ?? 0) == 1,
      isRead: (map['is_read'] ?? 0) == 1,
      // 新增字段，处理旧数据兼容性
      readOrder: map['read_order'] ?? 0,
      readStatus: map['read_status'] != null
          ? ReadStatus.values.firstWhere(
              (status) => status.name == map['read_status'],
              orElse: () => ReadStatus.unread,
            )
          : ReadStatus.unread,
      retentionPolicy: map['retention_policy'] != null
          ? DataRetentionPolicy.values.firstWhere(
              (policy) => policy.name == map['retention_policy'],
              orElse: () => DataRetentionPolicy.cached,
            )
          : DataRetentionPolicy.cached,
      readAt: map['read_at'] != null ? DateTime.parse(map['read_at']) : null,
      bookmarkedAt: map['bookmarked_at'] != null ? DateTime.parse(map['bookmarked_at']) : null,
      expiresAt: map['expires_at'] != null ? DateTime.parse(map['expires_at']) : null,
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }

  @override
  List<Object?> get props => [
        id,
        apiId,
        title,
        description,
        content,
        author,
        sourceName,
        sourceId,
        url,
        imageUrl,
        publishedAt,
        isBookmarked,
        isRead,
        readOrder,
        readStatus,
        retentionPolicy,
        readAt,
        bookmarkedAt,
        expiresAt,
        createdAt,
        updatedAt,
      ];

  @override
  String toString() {
    return 'DatabaseArticle{id: $id, apiId: $apiId, title: $title, sourceName: $sourceName, publishedAt: $publishedAt, isBookmarked: $isBookmarked, isRead: $isRead, readOrder: $readOrder, readStatus: $readStatus, retentionPolicy: $retentionPolicy}';
  }
}