import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  CloudinaryService({
    required String cloudName,
    required String uploadPreset,
    http.Client? client,
  }) : _cloudName = cloudName,
       _uploadPreset = uploadPreset,
       _client = client ?? http.Client();

  final String _cloudName;
  final String _uploadPreset;
  final http.Client _client;

  Future<String> uploadImage(XFile file) async {
    // Determine if the file is a video or image
    final isVideo = file.path.toLowerCase().endsWith('.mp4') || 
                   file.path.toLowerCase().endsWith('.mov') || 
                   file.path.toLowerCase().endsWith('.avi');
    
    final resourceType = isVideo ? 'video' : 'image';
    
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/$resourceType/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset;

    final bytes = await file.readAsBytes();
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: file.name.isEmpty ? (isVideo ? 'upload.mp4' : 'upload.jpg') : file.name,
      ),
    );

    final response = await _client.send(request);
    final body = await response.stream.bytesToString();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Cloudinary upload failed (${response.statusCode}).');
    }

    final data = jsonDecode(body) as Map<String, dynamic>;
    final secureUrl = data['secure_url'] as String?;
    if (secureUrl == null || secureUrl.isEmpty) {
      throw Exception('Cloudinary upload failed: missing secure_url.');
    }

    return secureUrl;
  }

  Future<List<String>> uploadImages(List<XFile> files) async {
    final urls = <String>[];
    for (final file in files) {
      urls.add(await uploadImage(file));
    }
    return urls;
  }

  static String getVideoThumbnail(String videoUrl) {
    if (videoUrl.isEmpty) return '';
    final dotIndex = videoUrl.lastIndexOf('.');
    if (dotIndex != -1) {
      return '${videoUrl.substring(0, dotIndex)}.jpg';
    }
    return videoUrl;
  }
}
