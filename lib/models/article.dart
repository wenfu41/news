import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'source.dart';

part 'article.g.dart';

// 阅读状态枚举
enum ReadStatus {
  unread,    // 未读
  current,   // 当前阅读（序号0）
  read,      // 已读（向上滑动过）
  archived,  // 归档
}

// 数据保留策略枚举
enum DataRetentionPolicy {
  temporary,    // 临时（15天删除）
  cached,       // 缓存（20条限制）
  bookmarked,   // 收藏（永久保存）
  expired,      // 过期（30天删除）
}

@JsonSerializable()
class Article extends Equatable {
  @JsonKey(name: 'source')
  final Source source;

  @JsonKey(name: 'author')
  final String? author;

  @JsonKey(name: 'title')
  final String title;

  @JsonKey(name: 'description')
  final String? description;

  @JsonKey(name: 'url')
  final String url;

  @JsonKey(name: 'urlToImage')
  final String? urlToImage;

  @JsonKey(name: 'publishedAt')
  final DateTime publishedAt;

  @JsonKey(name: 'content')
  final String? content;

  // 本地数据库字段
  final int? id;
  final int readOrder;                    // 阅读顺序（当前文章为0，向上滑动为正数，向下滑动为负数）
  final ReadStatus readStatus;             // 阅读状态
  final DataRetentionPolicy retentionPolicy; // 数据保留策略
  final bool isBookmarked;                 // 是否收藏
  final DateTime? readAt;                  // 阅读时间
  final DateTime? bookmarkedAt;            // 收藏时间
  final DateTime? expiresAt;               // 过期时间
  final DateTime? createdAt;               // 创建时间
  final DateTime? updatedAt;                // 更新时间

  const Article({
    required this.source,
    this.author,
    required this.title,
    this.description,
    required this.url,
    this.urlToImage,
    required this.publishedAt,
    this.content,
    // 本地数据库字段
    this.id,
    this.readOrder = 0,              // 阅读顺序（当前文章为0，向上滑动为正数，向下滑动为负数）
    this.readStatus = ReadStatus.unread,  // 阅读状态
    this.retentionPolicy = DataRetentionPolicy.cached,  // 数据保留策略
    this.isBookmarked = false,        // 是否收藏
    this.readAt,                      // 阅读时间
    this.bookmarkedAt,                // 收藏时间
    this.expiresAt,                   // 过期时间
    this.createdAt,                   // 创建时间
    this.updatedAt,                   // 更新时间
  });

  factory Article.fromJson(Map<String, dynamic> json) => _$ArticleFromJson(json);
  Map<String, dynamic> toJson() => _$ArticleToJson(this);

  // 计算属性
  bool get isRead => readStatus != ReadStatus.unread;
  bool get isCurrent => readStatus == ReadStatus.current;
  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);
  bool get shouldKeep =>
      isBookmarked ||
      retentionPolicy == DataRetentionPolicy.bookmarked ||
      (retentionPolicy == DataRetentionPolicy.cached && readOrder >= -20 && readOrder <= 100) ||
      (retentionPolicy == DataRetentionPolicy.temporary &&
          readAt != null &&
          DateTime.now().difference(readAt!).inDays < 15) ||
      (retentionPolicy == DataRetentionPolicy.expired &&
          bookmarkedAt != null &&
          DateTime.now().difference(bookmarkedAt!).inDays < 30);

  Article copyWith({
    Source? source,
    String? author,
    String? title,
    String? description,
    String? url,
    String? urlToImage,
    DateTime? publishedAt,
    String? content,
    int? id,
    int? readOrder,
    ReadStatus? readStatus,
    DataRetentionPolicy? retentionPolicy,
    bool? isBookmarked,
    DateTime? readAt,
    DateTime? bookmarkedAt,
    DateTime? expiresAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Article(
      source: source ?? this.source,
      author: author ?? this.author,
      title: title ?? this.title,
      description: description ?? this.description,
      url: url ?? this.url,
      urlToImage: urlToImage ?? this.urlToImage,
      publishedAt: publishedAt ?? this.publishedAt,
      content: content ?? this.content,
      id: id ?? this.id,
      readOrder: readOrder ?? this.readOrder,
      readStatus: readStatus ?? this.readStatus,
      retentionPolicy: retentionPolicy ?? this.retentionPolicy,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      readAt: readAt ?? this.readAt,
      bookmarkedAt: bookmarkedAt ?? this.bookmarkedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // 便利方法
  Article markAsCurrent() {
    return copyWith(
      readStatus: ReadStatus.current,
      readOrder: 0,
      readAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  Article markAsRead({int order = 1}) {
    return copyWith(
      readStatus: ReadStatus.read,
      readOrder: order,
      readAt: DateTime.now(),
      retentionPolicy: DataRetentionPolicy.temporary,
      updatedAt: DateTime.now(),
    );
  }

  Article markAsNew({int order = -1}) {
    return copyWith(
      readStatus: ReadStatus.unread,
      readOrder: order,
      retentionPolicy: DataRetentionPolicy.cached,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  Article toggleBookmark() {
    if (isBookmarked) {
      return copyWith(
        isBookmarked: false,
        bookmarkedAt: null,
        retentionPolicy: DataRetentionPolicy.expired,
        expiresAt: DateTime.now().add(const Duration(days: 30)),
        updatedAt: DateTime.now(),
      );
    } else {
      return copyWith(
        isBookmarked: true,
        bookmarkedAt: DateTime.now(),
        retentionPolicy: DataRetentionPolicy.bookmarked,
        expiresAt: null,
        updatedAt: DateTime.now(),
      );
    }
  }

  // 从API创建新文章
  factory Article.fromApi({
    required Source source,
    String? author,
    required String title,
    String? description,
    required String url,
    String? urlToImage,
    required DateTime publishedAt,
    String? content,
  }) {
    final now = DateTime.now();
    return Article(
      source: source,
      author: author,
      title: title,
      description: description,
      url: url,
      urlToImage: urlToImage,
      publishedAt: publishedAt,
      content: content,
      readOrder: -1, // 新新闻默认为负序号
      readStatus: ReadStatus.unread,
      retentionPolicy: DataRetentionPolicy.cached,
      isBookmarked: false,
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  List<Object?> get props => [
        source,
        author,
        title,
        description,
        url,
        urlToImage,
        publishedAt,
        content,
        id,
        readOrder,
        readStatus,
        retentionPolicy,
        isBookmarked,
        readAt,
        bookmarkedAt,
        expiresAt,
        createdAt,
        updatedAt,
      ];

  @override
  String toString() {
    return 'Article{source: $source, author: $author, title: $title, description: $description, url: $url, urlToImage: $urlToImage, publishedAt: $publishedAt, content: $content, id: $id, readOrder: $readOrder, readStatus: $readStatus, retentionPolicy: $retentionPolicy, isBookmarked: $isBookmarked, readAt: $readAt, bookmarkedAt: $bookmarkedAt, expiresAt: $expiresAt, createdAt: $createdAt, updatedAt: $updatedAt}';
  }
}