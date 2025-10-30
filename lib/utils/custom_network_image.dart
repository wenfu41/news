import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:http/http.dart' as http;
import 'dart:io';

/// 自定义网络图片提供者，处理证书验证问题
class CustomNetworkImage extends ImageProvider<CustomNetworkImage> {
  const CustomNetworkImage(
    this.url, {
    this.scale = 1.0,
    this.headers,
  });

  final String url;
  final double scale;
  final Map<String, String>? headers;

  @override
  Future<CustomNetworkImage> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<CustomNetworkImage>(this);
  }

  @override
  ImageStreamCompleter loadImage(CustomNetworkImage key, ImageDecoderCallback decode) {
    final chunkEvents = StreamController<ImageChunkEvent>();
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(key, chunkEvents, decode),
      chunkEvents: chunkEvents.stream,
      scale: key.scale,
      debugLabel: key.url,
      informationCollector: () => <DiagnosticsNode>[
        DiagnosticsProperty<ImageProvider>('Image provider', this),
        DiagnosticsProperty<CustomNetworkImage>('Image key', key),
      ],
    );
  }

  Future<Codec> _loadAsync(
    CustomNetworkImage key,
    StreamController<ImageChunkEvent> chunkEvents,
    ImageDecoderCallback decode,
  ) async {
    try {
      final Uri resolved = Uri.base.resolve(key.url);

      // 创建自定义HTTP客户端，忽略证书验证
      final httpClient = HttpClient();
      httpClient.badCertificateCallback = (X509Certificate cert, String host, int port) => true;

      final request = await httpClient.getUrl(resolved);
      headers?.forEach((name, value) {
        request.headers.set(name, value);
      });

      final response = await request.close();

      if (response.statusCode != HttpStatus.ok) {
        throw Exception('HTTP error: ${response.statusCode}');
      }

      final bytes = await consolidateHttpClientResponseBytes(response);

      if (bytes.lengthInBytes == 0) {
        throw Exception('NetworkImage is an empty file: ${resolved}');
      }

      return decode(bytes);
    } catch (e) {
      debugPrint('🔐 自定义图片加载失败: $e');
      rethrow;
    } finally {
      chunkEvents.close();
    }
  }

  @override
  bool operator ==(Object other) {
    if (other.runtimeType != runtimeType) return false;
    return other is CustomNetworkImage && other.url == url && other.scale == scale;
  }

  @override
  int get hashCode => Object.hash(url, scale);

  @override
  String toString() => '${objectRuntimeType(this, 'CustomNetworkImage')}("$url", scale: $scale)';
}