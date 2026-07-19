import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:firebase_remote_config/firebase_remote_config.dart';

class HttpService {

  String get _baseUrl =>
      FirebaseRemoteConfig.instance.getString('backend_url');

  Future<Map<String, dynamic>> registerFace({
    required String studentUid,
    required File imageFile,
  }) async {
    final uri = Uri.parse('$_baseUrl/register-face');
    final request = http.MultipartRequest('POST', uri)
      ..fields['studentUid'] = studentUid
      ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

    final response = await request.send();
    final body = await response.stream.bytesToString();
    final data = jsonDecode(body) as Map<String, dynamic>;

    if (response.statusCode != 200) {
      throw HttpException(data['detail'] ?? 'Face registration failed');
    }
    return data;
  }

  Future<Map<String, dynamic>> recognizeFace({
    required File imageFile,
  }) async {
    final uri = Uri.parse('$_baseUrl/recognize-face');
    final request = http.MultipartRequest('POST', uri)
      ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

    final response = await request.send();
    final body = await response.stream.bytesToString();
    final data = jsonDecode(body) as Map<String, dynamic>;

    if (response.statusCode != 200) {
      throw HttpException(data['detail'] ?? 'Face recognition failed');
    }
    return data;
  }
}
