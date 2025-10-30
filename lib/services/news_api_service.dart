import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:news/models/news_response.dart';
import 'package:news/services/env_service.dart';
import 'package:news/utils/api_exception.dart';

class NewsApiService {
  static const String _topHeadlinesEndpoint = '/top-headlines';
  static const String _everythingEndpoint = '/everything';
  static const int _maxRetries = 3;
  static const Duration _timeout = Duration(seconds: 30);

  final http.Client _client;

  NewsApiService({http.Client? client}) : _client = client ?? http.Client();

  /// 获取技术类中文新闻
  /// 使用technology类别和中文语言关键词搜索
  Future<NewsResponse> getTechnologyNews({
    int pageSize = 30,
    int page = 1,
    String? searchTerm,
  }) async {
    final queryParameters = <String, String>{
      'language': 'zh',
      'pageSize': pageSize.toString(),
      'page': page.toString(),
      'sortBy': 'publishedAt',
    };

    // 由于NewsAPI对中文技术新闻支持有限，我们使用关键词搜索
    final searchQuery = searchTerm ?? _getTechnologyKeywords();
    queryParameters['q'] = searchQuery;

    return _makeRequest<NewsResponse>(
      endpoint: _everythingEndpoint,
      queryParameters: queryParameters,
      parser: (json) => NewsResponse.fromJson(json),
    );
  }

  /// 获取头条新闻
  Future<NewsResponse> getTopHeadlines({
    String? country,
    String? category,
    int pageSize = 30,
    int page = 1,
  }) async {
    final queryParameters = <String, String>{
      'pageSize': pageSize.toString(),
      'page': page.toString(),
    };

    if (country != null) {
      queryParameters['country'] = country;
    }

    if (category != null) {
      queryParameters['category'] = category;
    }

    return _makeRequest<NewsResponse>(
      endpoint: _topHeadlinesEndpoint,
      queryParameters: queryParameters,
      parser: (json) => NewsResponse.fromJson(json),
    );
  }

  /// 搜索新闻
  Future<NewsResponse> searchNews(
    String query, {
    String? language,
    String? sortBy,
    DateTime? from,
    DateTime? to,
    int pageSize = 30,
    int page = 1,
  }) async {
    final queryParameters = <String, String>{
      'q': query,
      'pageSize': pageSize.toString(),
      'page': page.toString(),
      'sortBy': sortBy ?? 'publishedAt',
    };

    if (language != null) {
      queryParameters['language'] = language;
    }

    if (from != null) {
      queryParameters['from'] = _formatDate(from);
    }

    if (to != null) {
      queryParameters['to'] = _formatDate(to);
    }

    return _makeRequest<NewsResponse>(
      endpoint: _everythingEndpoint,
      queryParameters: queryParameters,
      parser: (json) => NewsResponse.fromJson(json),
    );
  }

  /// 通用请求方法
  Future<T> _makeRequest<T>({
    required String endpoint,
    required Map<String, String> queryParameters,
    required T Function(Map<String, dynamic>) parser,
  }) async {
    if (EnvService.newsApiKey.isEmpty) {
      debugPrint('❌ News API key is not configured');
      throw ApiException('News API key is not configured');
    }

    final uri = Uri.parse('${EnvService.newsApiBaseUrl}$endpoint')
        .replace(queryParameters: queryParameters);

    debugPrint('🔍 Making API request to: $uri');
    debugPrint('📋 Query parameters: $queryParameters');

    int retryCount = 0;
    Exception? lastException;

    while (retryCount < _maxRetries) {
      try {
        debugPrint('🌐 Attempt ${retryCount + 1} of $_maxRetries');
        final response = await _client
            .get(uri, headers: _buildHeaders())
            .timeout(_timeout);

        debugPrint('📡 Response status code: ${response.statusCode}');
        debugPrint('📄 Response body length: ${response.body.length}');

        if (response.statusCode == 200) {
          final json = jsonDecode(response.body) as Map<String, dynamic>;
          debugPrint('✅ JSON parsing successful');
          return parser(json);
        } else {
          debugPrint('❌ Request failed with status: ${response.statusCode}');
          debugPrint('❌ Response body: ${response.body}');
          lastException = ApiException(
            'Request failed with status code: ${response.statusCode}',
            statusCode: response.statusCode,
          );
        }
      } on http.ClientException catch (e) {
        debugPrint('🌐 Network error: ${e.message}');
        lastException = ApiException('Network error: ${e.message}');
      } on FormatException catch (e) {
        debugPrint('📄 JSON parsing error: ${e.message}');
        lastException = ApiException('JSON parsing error: ${e.message}');
      } catch (e) {
        debugPrint('⚠️ Unexpected error: $e');
        lastException = ApiException('Unexpected error: $e');
      }

      retryCount++;
      if (retryCount < _maxRetries) {
        // 指数退避策略
        debugPrint('⏳ Waiting ${1 << retryCount} seconds before retry...');
        await Future.delayed(Duration(seconds: 1 << retryCount));
      }
    }

    debugPrint('💥 All retry attempts failed');
    throw lastException ?? ApiException('Request failed after $retryCount retries');
  }

  /// 构建请求头
  Map<String, String> _buildHeaders() {
    return {
      'Content-Type': 'application/json',
      'X-API-Key': EnvService.newsApiKey,
      'User-Agent': '${EnvService.appName}/${EnvService.appVersion}',
    };
  }

  /// 获取技术关键词组合
  String _getTechnologyKeywords() {
    return '人工智能 OR AI OR 机器学习 OR 深度学习 OR 神经网络 OR '
           '区块链 OR 区块链技术 OR 加密货币 OR 比特币 OR 以太坊 OR '
           '云计算 OR 云服务器 OR AWS OR Azure OR Google Cloud OR '
           '大数据 OR 数据分析 OR 数据科学 OR '
           '网络安全 OR 黑客攻击 OR 数据泄露 OR '
           '5G OR 6G OR 物联网 OR IOT OR '
           '量子计算 OR 量子计算机 OR '
           '虚拟现实 OR VR OR 增强现实 OR AR OR '
           '自动驾驶 OR 电动汽车 OR 特斯拉 OR '
           '编程 OR 开发 OR 代码 OR 算法 OR '
           '芯片 OR 半导体 OR 处理器 OR GPU OR CPU OR '
           '软件应用 移动应用 科技创新';
  }

  /// 格式化日期
  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// 释放资源
  void dispose() {
    _client.close();
  }
}