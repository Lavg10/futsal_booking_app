import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/cloudinary_constants.dart';

class StorageService {
  const StorageService(this._uuid);

  final Uuid _uuid;

  Future<String> uploadImage({
    required String folderPath,
    required XFile file,
    String? fileName,
  }) async {
    final bytes = await file.readAsBytes();
    final request =
        http.MultipartRequest('POST', Uri.parse(CloudinaryConstants.uploadUrl))
          ..fields['upload_preset'] = CloudinaryConstants.uploadPreset
          ..fields['folder'] = folderPath
          ..files.add(
            http.MultipartFile.fromBytes(
              'file',
              bytes,
              filename: fileName ?? '${_uuid.v4()}.jpg',
            ),
          );

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Image upload failed (${response.statusCode}): ${response.body}',
      );
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final url = body['secure_url'] as String?;
    if (url == null) {
      throw Exception('Image upload failed: no URL returned');
    }
    return url;
  }

  Future<List<String>> uploadImages({
    required String folderPath,
    required List<XFile> files,
  }) async {
    final urls = <String>[];
    for (final file in files) {
      urls.add(await uploadImage(folderPath: folderPath, file: file));
    }
    return urls;
  }

  String ownerDocumentPath(String uid, String type) {
    return '${AppConstants.ownerDocumentsPath}/$uid';
  }

  String groundImagesPath(String groundId) {
    return '${AppConstants.groundImagesPath}/$groundId';
  }
}

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService(const Uuid());
});
