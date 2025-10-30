import 'package:json_annotation/json_annotation.dart';
import 'article.dart';

part 'news_response.g.dart';

@JsonSerializable()
class NewsResponse {
  @JsonKey(name: 'status')
  final String status;

  @JsonKey(name: 'totalResults')
  final int totalResults;

  @JsonKey(name: 'articles')
  final List<Article> articles;

  @JsonKey(name: 'code')
  final String? code;

  @JsonKey(name: 'message')
  final String? message;

  const NewsResponse({
    required this.status,
    required this.totalResults,
    required this.articles,
    this.code,
    this.message,
  });

  factory NewsResponse.fromJson(Map<String, dynamic> json) =>
      _$NewsResponseFromJson(json);
  Map<String, dynamic> toJson() => _$NewsResponseToJson(this);

  bool get isSuccess => status == 'ok';
  bool get hasError => !isSuccess;

  @override
  String toString() {
    return 'NewsResponse{status: $status, totalResults: $totalResults, articles: ${articles.length}, code: $code, message: $message}';
  }
}