// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'article.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Article _$ArticleFromJson(Map<String, dynamic> json) => Article(
      source: Source.fromJson(json['source'] as Map<String, dynamic>),
      author: json['author'] as String?,
      title: json['title'] as String,
      description: json['description'] as String?,
      url: json['url'] as String,
      urlToImage: json['urlToImage'] as String?,
      publishedAt: DateTime.parse(json['publishedAt'] as String),
      content: json['content'] as String?,
      id: (json['id'] as num?)?.toInt(),
      readOrder: (json['readOrder'] as num?)?.toInt() ?? 0,
      readStatus:
          $enumDecodeNullable(_$ReadStatusEnumMap, json['readStatus']) ??
              ReadStatus.unread,
      retentionPolicy: $enumDecodeNullable(
              _$DataRetentionPolicyEnumMap, json['retentionPolicy']) ??
          DataRetentionPolicy.cached,
      isBookmarked: json['isBookmarked'] as bool? ?? false,
      readAt: json['readAt'] == null
          ? null
          : DateTime.parse(json['readAt'] as String),
      bookmarkedAt: json['bookmarkedAt'] == null
          ? null
          : DateTime.parse(json['bookmarkedAt'] as String),
      expiresAt: json['expiresAt'] == null
          ? null
          : DateTime.parse(json['expiresAt'] as String),
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$ArticleToJson(Article instance) => <String, dynamic>{
      'source': instance.source,
      'author': instance.author,
      'title': instance.title,
      'description': instance.description,
      'url': instance.url,
      'urlToImage': instance.urlToImage,
      'publishedAt': instance.publishedAt.toIso8601String(),
      'content': instance.content,
      'id': instance.id,
      'readOrder': instance.readOrder,
      'readStatus': _$ReadStatusEnumMap[instance.readStatus]!,
      'retentionPolicy':
          _$DataRetentionPolicyEnumMap[instance.retentionPolicy]!,
      'isBookmarked': instance.isBookmarked,
      'readAt': instance.readAt?.toIso8601String(),
      'bookmarkedAt': instance.bookmarkedAt?.toIso8601String(),
      'expiresAt': instance.expiresAt?.toIso8601String(),
      'createdAt': instance.createdAt?.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
    };

const _$ReadStatusEnumMap = {
  ReadStatus.unread: 'unread',
  ReadStatus.current: 'current',
  ReadStatus.read: 'read',
  ReadStatus.archived: 'archived',
};

const _$DataRetentionPolicyEnumMap = {
  DataRetentionPolicy.temporary: 'temporary',
  DataRetentionPolicy.cached: 'cached',
  DataRetentionPolicy.bookmarked: 'bookmarked',
  DataRetentionPolicy.expired: 'expired',
};
