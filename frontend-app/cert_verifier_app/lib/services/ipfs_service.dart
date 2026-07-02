import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Service for uploading files to IPFS via Pinata's pinning API.
class IpfsService {
  // ─── Pinata Credentials Placeholder ──────────────────────────────────────
  // ⚠️  IMPORTANT: Replace the placeholder below with your Pinata JWT token.
  //     Generate it at: https://app.pinata.cloud/keys
  //     In production, use a secure secrets manager; never commit real tokens.
  static const String _pinataJwt =
      'YOUR_PINATA_JWT_TOKEN_HERE';
  static const String _pinataEndpoint =
      'https://api.pinata.cloud/pinning/pinFileToIPFS';

  /// Uploads [file] to IPFS via Pinata and returns the resulting IPFS CID.
  /// Throws an [IpfsException] on failure.
  Future<String> uploadFile(File file) async {
    if (_pinataJwt == 'YOUR_PINATA_JWT_TOKEN_HERE' || _pinataJwt.isEmpty) {
      throw IpfsException(
          'Pinata JWT is not configured. Please set the token in ipfs_service.dart.');
    }

    try {
      final request = http.MultipartRequest('POST', Uri.parse(_pinataEndpoint))
        ..headers['Authorization'] = 'Bearer $_pinataJwt'
        ..files.add(
          await http.MultipartFile.fromPath(
            'file',
            file.path,
            filename: file.uri.pathSegments.last,
          ),
        )
        ..fields['pinataMetadata'] =
            jsonEncode({'name': file.uri.pathSegments.last})
        ..fields['pinataOptions'] = jsonEncode({'cidVersion': 1});

      final streamedResponse =
          await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final cid = body['IpfsHash'] as String?;
        if (cid == null || cid.isEmpty) {
          throw IpfsException('Pinata returned an empty IPFS hash.');
        }
        return cid;
      } else {
        throw IpfsException(
            'Pinata upload failed (HTTP ${response.statusCode}): ${response.body}');
      }
    } on IpfsException {
      rethrow;
    } catch (e) {
      throw IpfsException('IPFS upload error: $e');
    }
  }
}

/// Typed exception for IPFS service errors.
class IpfsException implements Exception {
  final String message;
  const IpfsException(this.message);

  @override
  String toString() => message;
}
