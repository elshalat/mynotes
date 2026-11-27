import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class NoteImageStorageException implements Exception {
  const NoteImageStorageException(this.message);

  final String message;

  @override
  String toString() => message;
}

class NoteImageStorage {
  static const _apiBaseUrl = String.fromEnvironment('R2_API_BASE_URL');
  static const _maximumImageSize = 10 * 1024 * 1024;
  static const _requestTimeout = Duration(seconds: 30);

  Future<String> upload({
    required Uint8List bytes,
    required String noteId,
    required String contentType,
  }) async {
    if (bytes.length > _maximumImageSize) {
      throw const NoteImageStorageException('Image exceeds the 10 MB limit.');
    }

    final token = await _firebaseIdToken();
    final uri = _endpoint('/images?noteId=${Uri.encodeQueryComponent(noteId)}');
    final http.Response response;
    try {
      response = await http
          .post(
            uri,
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': contentType,
            },
            body: bytes,
          )
          .timeout(_requestTimeout);
    } on http.ClientException catch (error) {
      throw NoteImageStorageException('Could not upload image: $error');
    } on TimeoutException {
      throw const NoteImageStorageException(
        'Image upload timed out. Check your connection and try again.',
      );
    }

    if (response.statusCode != 201) {
      throw NoteImageStorageException(_responseError(response));
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const NoteImageStorageException(
        'The image service returned an invalid response.',
      );
    }
    if (decoded is! Map || decoded['url'] is! String) {
      throw const NoteImageStorageException(
        'The image service returned an invalid response.',
      );
    }
    final Uri imageUri;
    try {
      imageUri = Uri.parse(decoded['url'] as String);
    } on FormatException {
      throw const NoteImageStorageException(
        'The image service returned an invalid image URL.',
      );
    }
    if (!_isR2ImageUri(imageUri)) {
      throw const NoteImageStorageException(
        'The image service returned an unexpected URL.',
      );
    }
    return imageUri.toString();
  }

  Future<void> delete(String url) async {
    final uri = Uri.parse(url);
    if (!_isR2ImageUri(uri)) {
      throw const NoteImageStorageException(
        'Cannot delete an image URL that does not belong to the configured R2 Worker.',
      );
    }

    final token = await _firebaseIdToken();
    final http.Response response;
    try {
      response = await http
          .delete(uri, headers: {'Authorization': 'Bearer $token'})
          .timeout(_requestTimeout);
    } on http.ClientException catch (error) {
      throw NoteImageStorageException('Could not delete image: $error');
    } on TimeoutException {
      throw const NoteImageStorageException(
        'Image deletion timed out. Check your connection and try again.',
      );
    }

    if (response.statusCode != 204) {
      throw NoteImageStorageException(_responseError(response));
    }
  }

  Future<String> _firebaseIdToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw const NoteImageStorageException(
        'Sign in again before managing note images.',
      );
    }
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw const NoteImageStorageException(
        'Could not authenticate with the image service.',
      );
    }
    return token;
  }

  Uri _endpoint(String path) {
    return _baseUri.resolve(path);
  }

  Uri get _baseUri {
    final uri = Uri.tryParse(_apiBaseUrl);
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'https' &&
            !(uri.scheme == 'http' &&
                (uri.host == 'localhost' || uri.host == '127.0.0.1'))) ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const NoteImageStorageException(
        'Set R2_API_BASE_URL to the HTTPS Worker origin (or a local Worker URL).',
      );
    }
    return uri;
  }

  bool _isR2ImageUri(Uri uri) {
    return uri.origin == _baseUri.origin && uri.path.startsWith('/images/');
  }

  String _responseError(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['error'] is String) {
        return decoded['error'] as String;
      }
    } on FormatException {
      // Use the status code below when the response is not JSON.
    }
    return 'Image service request failed (${response.statusCode}).';
  }

}
