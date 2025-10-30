import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:io';

/// 图片加载工具类
class ImageLoader {
  static Widget loadCachedImage({
    required BuildContext context,
    required String imageUrl,
    double? height,
    double? width,
    BoxFit fit = BoxFit.cover,
    Widget Function(BuildContext, String)? placeholder,
    Widget Function(BuildContext, String, dynamic)? errorWidget,
    Map<String, String>? httpHeaders,
  }) {
    // 验证URL有效性
    if (!_isValidUrl(imageUrl)) {
      return errorWidget != null
          ? errorWidget(context, imageUrl, 'Invalid URL')
          : _buildDefaultErrorWidget('无效的图片URL', imageUrl);
    }

    // 使用Container包装CachedNetworkImage以确保正确的布局
    return Container(
      height: height,
      width: width,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: CachedNetworkImage(
          imageUrl: imageUrl,
          fit: fit,
          httpHeaders: httpHeaders ?? _getDefaultHeaders(),
          placeholder: placeholder ?? (context, url) => _buildDefaultPlaceholder(),
          errorWidget: errorWidget ?? (context, url, error) {
            // 打印详细错误日志
            debugPrint('❌ 图片加载失败: $url');
            debugPrint('❌ 错误类型: ${error.runtimeType}');
            debugPrint('❌ 错误详情: $error');

            String errorMessage = _getErrorMessage(error);
            return _buildDefaultErrorWidget(errorMessage, url);
          },
          memCacheWidth: (width != null && width != double.infinity) ? width.toInt() : null,
          memCacheHeight: (height != null && height != double.infinity) ? height.toInt() : null,
          cacheKey: _generateCacheKey(imageUrl),
        ),
      ),
    );
  }

  /// 验证URL是否有效
  static bool _isValidUrl(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https');
    } catch (e) {
      return false;
    }
  }

  /// 获取默认的HTTP头
  static Map<String, String> _getDefaultHeaders() {
    return {
      'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
      'Accept': 'image/webp,image/apng,image/svg+xml,image/*,*/*;q=0.8',
      'Accept-Language': 'zh-CN,zh;q=0.9,en;q=0.8',
      'Connection': 'keep-alive',
    };
  }

  
  /// 构建默认的占位符组件
  static Widget _buildDefaultPlaceholder() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.grey[400]!),
            ),
            const SizedBox(height: 8),
            Text(
              '加载图片中...',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建默认的错误组件
  static Widget _buildDefaultErrorWidget(String errorMessage, String url) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.broken_image_outlined,
              size: 48,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                errorMessage,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 4),
            if (url.length > 30)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  '${url.substring(0, 27)}...',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: Colors.grey[400],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 根据错误类型获取友好的错误消息
  static String _getErrorMessage(dynamic error) {
    if (error.toString().contains('Connection refused') ||
        error.toString().contains('Network is unreachable')) {
      return '网络连接失败';
    } else if (error.toString().contains('timeout')) {
      return '加载超时';
    } else if (error.toString().contains('404') ||
        error.toString().contains('Not Found')) {
      return '图片不存在';
    } else if (error.toString().contains('403') ||
        error.toString().contains('Forbidden')) {
      return '访问被拒绝';
    } else if (error.toString().contains('CERTIFICATE_VERIFY_FAILED') ||
        error.toString().contains('certificate')) {
      return '证书验证失败，使用备用图片';
    } else if (error.toString().contains('Host is unresolved')) {
      return '域名解析失败';
    } else {
      return '图片加载失败';
    }
  }

  /// 生成缓存键
  static String _generateCacheKey(String url) {
    // 对URL进行标准化处理，确保相同的图片使用相同的缓存
    try {
      final uri = Uri.parse(url);
      return '${uri.scheme}://${uri.host}${uri.path}';
    } catch (e) {
      return url;
    }
  }

  /// 尝试修复常见的图片URL问题
  static String? fixImageUrl(String? originalUrl) {
    if (originalUrl == null || originalUrl.isEmpty) {
      return null;
    }

    try {
      Uri uri = Uri.parse(originalUrl);

      // 如果缺少协议，尝试添加https
      if (!uri.hasScheme) {
        return 'https://$originalUrl';
      }

      // 如果是http协议，尝试升级为https
      if (uri.scheme == 'http') {
        return uri.replace(scheme: 'https').toString();
      }

      return originalUrl;
    } catch (e) {
      debugPrint('❌ URL解析失败: $originalUrl');
      return originalUrl;
    }
  }

  /// 检查图片URL是否来自已知的可靠源
  static bool isFromTrustedSource(String url) {
    try {
      final uri = Uri.parse(url);
      final trustedDomains = [
        'unsplash.com',
        'images.unsplash.com',
        'pexels.com',
        'pixabay.com',
        'techcrunch.com',
        'wired.com',
        'theverge.com',
        'arstechnica.com',
        'reuters.com',
        'bbc.com',
        'cnn.com',
        'nytimes.com',
        'wsj.com',
        'bloomberg.com',
        'theguardian.com',
        'washingtonpost.com',
        'apnews.com',
        'reuters.com',
        'xinhuanet.com',
        'people.com.cn',
        'cctv.com',
        'chinadaily.com.cn',
      ];

      return trustedDomains.any((domain) => uri.host.endsWith(domain));
    } catch (e) {
      return false;
    }
  }

  /// 获取图片的备用URL
  static String? getFallbackUrl(String originalUrl) {
    // 这里可以实现一些备用图片URL的逻辑
    // 比如从Unsplash获取随机图片等

    // 根据原始URL的主题生成一个备用图片URL
    if (originalUrl.contains('tech') || originalUrl.contains('technology')) {
      return 'https://images.unsplash.com/photo-1518709268805-4e9042af2176?w=800&h=400&fit=crop';
    } else if (originalUrl.contains('business') || originalUrl.contains('finance')) {
      return 'https://images.unsplash.com/photo-1611224923853-80b023f02d71?w=800&h=400&fit=crop';
    } else if (originalUrl.contains('science') || originalUrl.contains('research')) {
      return 'https://images.unsplash.com/photo-1532094349884-543bc11b234d?w=800&h=400&fit=crop';
    } else {
      return 'https://images.unsplash.com/photo-1486312338219-ce68d2c6f44d?w=800&h=400&fit=crop';
    }
  }
}