import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../core/api_client.dart';

class BackendImage extends StatelessWidget {
  const BackendImage(
    this.source, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.fallbackAsset,
  });

  final String? source;
  final BoxFit fit;
  final double? width;
  final double? height;
  final String? fallbackAsset;

  static final Map<String, Uint8List> _cache = <String, Uint8List>{};

  @override
  Widget build(BuildContext context) {
    final value = source?.trim() ?? '';
    if (value.isEmpty) return _fallback();

    if (!value.startsWith('http://') && !value.startsWith('https://') && !value.startsWith('/')) {
      final assetPath = value.startsWith('assets/') ? value : 'assets/$value';
      return Image.asset(
        assetPath,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }

    if (_cache.containsKey(value)) {
      return Image.memory(
        _cache[value]!,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }

    return FutureBuilder<Uint8List?>(
      future: _load(value),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data != null && snapshot.data!.isNotEmpty) {
          return Image.memory(
            snapshot.data!,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, __, ___) => _fallback(),
          );
        }
        return _fallback();
      },
    );
  }

  Future<Uint8List?> _load(String value) async {
    try {
      final dio = ApiClient().dio;
      var path = value.trim();
      if (path.contains('/api/v1/owner/restaurants/') && path.contains('/documents/') && path.endsWith('/download')) {
        path = path.substring(path.indexOf('/api/v1/owner/restaurants/'));
        path = path.replaceFirst('/api/v1/owner/restaurants/', '/public/restaurants/');
        path = path.replaceFirst('/documents/', '/media/');
        path = path.substring(0, path.length - '/download'.length);
      }
      if (path.contains('/api/v1/')) {
        path = path.substring(path.indexOf('/api/v1/') + '/api/v1'.length);
      }

      final response = await dio.get<List<int>>(
        path,
        options: Options(
          responseType: ResponseType.bytes,
          headers: const {'Accept': '*/*'},
        ),
      );
      if (response.data != null && response.data!.isNotEmpty) {
        final bytes = Uint8List.fromList(response.data!);
        _cache[value] = bytes;
        return bytes;
      }
    } catch (e) {
      debugPrint('BackendImage failed to load "$value": $e');
    }
    return null;
  }

  Widget _fallback() {
    final asset = fallbackAsset?.trim();
    if (asset != null && asset.isNotEmpty) {
      final assetPath = asset.startsWith('assets/') ? asset : 'assets/$asset';
      return Image.asset(
        assetPath,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _iconFallback(),
      );
    }
    return _iconFallback();
  }

  Widget _iconFallback() => Container(
        width: width,
        height: height,
        color: Colors.grey.shade200,
        child: Center(
          child: Icon(
            Icons.restaurant_rounded,
            size: (width != null && width! < 40) ? 16 : 28,
            color: Colors.grey.shade400,
          ),
        ),
      );
}
