import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../core/constants/secrets.dart';

class CloudinaryService {
  static const String cloudName = Secrets.cloudinaryCloudName;
  static const String uploadPreset = Secrets.cloudinaryUploadPreset;

  static Future<String?> uploadImage(XFile file) async {
    return _upload(await file.readAsBytes(), file.name, 'image');
  }

  static Future<String?> uploadFile(File file, String resourceType) async {
    return _upload(await file.readAsBytes(), file.path.split('/').last, resourceType);
  }

  static Future<String?> uploadBytes(List<int> bytes, String filename, String resourceType) async {
    return _upload(bytes, filename, resourceType);
  }

  /// Used on web where the recorder returns a blob: URL instead of a file path.
  static Future<String?> uploadFromUrl(String blobUrl, String filename) async {
    try {
      final response = await http.get(Uri.parse(blobUrl));
      if (response.statusCode != 200) return null;
      return _upload(response.bodyBytes, filename, 'video');
    } catch (e) {
      // ignore: avoid_print
      print('uploadFromUrl error: $e');
      return null;
    }
  }

  static Future<String?> _upload(List<int> bytes, String filename, String resourceType) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/$resourceType/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));

    final response = await request.send();
    final responseBody = await response.stream.bytesToString();
    if (response.statusCode == 200) {
      final body = jsonDecode(responseBody);
      return body['secure_url'] as String?;
    }
    // ignore: avoid_print
    print('Cloudinary upload failed [${response.statusCode}]: $responseBody');
    return null;
  }
}
