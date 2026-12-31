import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

class FaceVerificationResult {
  const FaceVerificationResult({
    required this.verified,
    required this.similarity,
    required this.confidencePercent,
    required this.message,
  });

  final bool verified;
  final double similarity;
  final double confidencePercent;
  final String message;
}

class FaceVerificationService {
  FaceVerificationService._();
  static final FaceVerificationService instance = FaceVerificationService._();

  static const String baseUrl = String.fromEnvironment(
    'FACE_API_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<List<double>> extractEmbedding({
    required Uint8List imageBytes,
    required String filename,
  }) async {
    final uri = Uri.parse('$baseUrl/extract-embedding');
    final req = http.MultipartRequest('POST', uri)
      ..files.add(
        http.MultipartFile.fromBytes('image', imageBytes, filename: filename),
      );
    final streamed = await req.send().timeout(const Duration(seconds: 25));
    final body = await streamed.stream.bytesToString();
    final data = jsonDecode(body) as Map<String, dynamic>;
    if (streamed.statusCode != 200) {
      throw Exception((data['detail'] as String?) ?? 'Face extraction failed.');
    }
    final raw = (data['embedding'] as List<dynamic>?) ?? const [];
    return raw.map((e) => (e as num).toDouble()).toList();
  }

  Future<FaceVerificationResult> verifyFace({
    required Uint8List imageBytes,
    required String filename,
    required List<double> referenceEmbedding,
  }) async {
    final uri = Uri.parse('$baseUrl/verify-face');
    final req = http.MultipartRequest('POST', uri)
      ..fields['reference_embedding'] = jsonEncode(referenceEmbedding)
      ..files.add(
        http.MultipartFile.fromBytes('image', imageBytes, filename: filename),
      );
    final streamed = await req.send().timeout(const Duration(seconds: 25));
    final body = await streamed.stream.bytesToString();
    final data = jsonDecode(body) as Map<String, dynamic>;
    if (streamed.statusCode != 200) {
      throw Exception((data['detail'] as String?) ?? 'Face verification failed.');
    }
    return FaceVerificationResult(
      verified: data['verified'] == true,
      similarity: ((data['similarity'] as num?) ?? 0).toDouble(),
      confidencePercent: ((data['confidence_percent'] as num?) ?? 0).toDouble(),
      message: (data['message'] as String?) ?? 'Verification complete.',
    );
  }

  Future<void> savePartnerEmbedding({
    required String uid,
    required List<double> embedding,
  }) async {
    await _db.collection('users').doc(uid).update({
      'faceEmbedding': embedding,
      'faceRegisteredAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<double>?> fetchPartnerEmbedding(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    final raw = doc.data()?['faceEmbedding'] as List<dynamic>?;
    if (raw == null || raw.isEmpty) return null;
    return raw.map((e) => (e as num).toDouble()).toList();
  }
}
