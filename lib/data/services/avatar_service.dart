import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/identity_response.dart';

/// Square crop in source-image pixels.
class AvatarCrop {
  const AvatarCrop({required this.left, required this.top, required this.size});

  final double left;
  final double top;
  final double size;

  @override
  String toString() => 'AvatarCrop($left, $top, $size)';
}

/// Picks, prepares and uploads profile photos. Contract: `avatar_api.md`.
///
/// Like the big apps, the client does the heavy lifting before upload: the
/// photo is rotated upright, cropped square, resized to [outputSize] px,
/// stripped of EXIF (which can contain GPS location) and JPEG-compressed, so
/// uploads are ~50–120 KB instead of multi-megabyte camera files.
class AvatarService {
  AvatarService({
    ApiClient? client,
    Future<Uint8List?> Function(ImageSource source)? picker,
    Future<Uint8List> Function(Uint8List source, AvatarCrop crop)? processor,
  })  : _client = client ?? ApiClient(),
        _picker = picker ?? _pickWithImagePicker,
        _processor = processor ?? _processInIsolate;

  final ApiClient _client;
  final Future<Uint8List?> Function(ImageSource source) _picker;
  final Future<Uint8List> Function(Uint8List source, AvatarCrop crop)
      _processor;

  static const int outputSize = 512;
  static const int jpegQuality = 85;

  /// Returns the chosen photo's bytes, or null if the runner cancelled.
  Future<Uint8List?> pick(ImageSource source) => _picker(source);

  static Future<Uint8List?> _pickWithImagePicker(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      // Let the platform downscale first; we crop from this.
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 95,
      preferredCameraDevice: CameraDevice.front,
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  }

  /// Crops/resizes/compresses off the UI thread.
  Future<Uint8List> prepare(Uint8List source, AvatarCrop crop) =>
      _processor(source, crop);

  static Future<Uint8List> _processInIsolate(
          Uint8List source, AvatarCrop crop) =>
      compute(_prepare, _PrepareArgs(source, crop));

  /// POST /api/v1/users/me/avatar (multipart, field `file`).
  Future<IdentityResponse> upload(Uint8List jpeg) async {
    final response = await _client.postMultipart(
      '/api/v1/users/me/avatar',
      field: 'file',
      bytes: jpeg,
      filename: 'avatar.jpg',
      contentType: 'image/jpeg',
    );
    return IdentityResponse.fromJson(response as Map<String, dynamic>);
  }

  /// DELETE /api/v1/users/me/avatar
  Future<IdentityResponse> remove() async {
    final response =
        await _client.delete('/api/v1/users/me/avatar', auth: AuthType.bearer);
    return IdentityResponse.fromJson(response as Map<String, dynamic>);
  }
}

class _PrepareArgs {
  const _PrepareArgs(this.bytes, this.crop);
  final Uint8List bytes;
  final AvatarCrop crop;
}

Uint8List _prepare(_PrepareArgs args) =>
    prepareAvatarJpeg(args.bytes, args.crop);

/// Pure function behind [AvatarService.prepare] (exposed for tests).
@visibleForTesting
Uint8List prepareAvatarJpeg(Uint8List bytes, AvatarCrop crop) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('That file isn\'t a supported image.');
  }
  // Apply the camera's rotation flag, then drop all metadata.
  final upright = img.bakeOrientation(decoded);
  final w = upright.width, h = upright.height;
  final size = crop.size.clamp(1, w < h ? w : h).round();
  final left = crop.left.clamp(0, w - size).round();
  final top = crop.top.clamp(0, h - size).round();

  final square =
      img.copyCrop(upright, x: left, y: top, width: size, height: size);
  final out = size > AvatarService.outputSize
      ? img.copyResize(
          square,
          width: AvatarService.outputSize,
          height: AvatarService.outputSize,
          interpolation: img.Interpolation.average,
        )
      : square;
  // JPEG has no alpha: flatten transparent PNGs onto white, not black.
  final flat = out.hasAlpha
      ? img.compositeImage(
          img.fill(
            img.Image(width: out.width, height: out.height),
            color: img.ColorRgb8(255, 255, 255),
          ),
          out,
        )
      : out;
  flat.exif = img.ExifData();
  return img.encodeJpg(flat, quality: AvatarService.jpegQuality);
}
