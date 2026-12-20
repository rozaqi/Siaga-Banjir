import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Kesalahan jaringan dengan pesan yang ramah pengguna.
class NetworkException implements Exception {
  final String message;
  const NetworkException(this.message);
  @override
  String toString() => message;
}

const _defaultTimeout = Duration(seconds: 15);

/// Mengubah semua jenis kegagalan jaringan menjadi [NetworkException].
Future<Map<String, dynamic>> guardedJson(
    Future<http.Response> Function() request,
    {Map<int, String> statusMessages = const {},
    Duration timeout = _defaultTimeout}) async {
  try {
    final res = await request().timeout(timeout);
    final custom = statusMessages[res.statusCode];
    if (custom != null) throw NetworkException(custom);
    if (res.statusCode == 429) {
      throw const NetworkException(
          'Terlalu banyak permintaan. Coba lagi beberapa saat.');
    }
    if (res.statusCode >= 500) {
      throw NetworkException(
          'Server sedang bermasalah (kode ${res.statusCode}). Coba lagi nanti.');
    }
    if (res.statusCode != 200) {
      throw NetworkException('Permintaan gagal (kode ${res.statusCode}).');
    }
    final body = jsonDecode(utf8.decode(res.bodyBytes));
    if (body is! Map<String, dynamic>) {
      throw const NetworkException('Format data dari server tidak dikenal.');
    }
    return body;
  } on SocketException {
    throw const NetworkException(
        'Tidak ada koneksi internet. Menampilkan data tersimpan bila ada.');
  } on TimeoutException {
    throw NetworkException(
        'Sinyal lemah: server tidak merespons dalam ${timeout.inSeconds} detik.');
  } on http.ClientException catch (e) {
    throw NetworkException('Koneksi terputus: ${e.message}');
  } on FormatException {
    throw const NetworkException('Data dari server rusak atau tidak valid.');
  } on HandshakeException {
    throw const NetworkException('Koneksi aman (HTTPS) gagal dibuat.');
  }
}
