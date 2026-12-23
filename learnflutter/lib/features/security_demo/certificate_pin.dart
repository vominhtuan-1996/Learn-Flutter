import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// SHA-256 of a whole certificate, as `openssl x509 -fingerprint -sha256` prints it, without colons.
String fingerprintOf(List<int> der) => sha256.convert(der).toString();

/// A client that only talks to servers whose certificate is in [pins].
///
/// This comes on top of the usual check by the system. Ship the pin of the next certificate as
/// well: once the old one expires, an app that knows only that one is cut off until it is updated.
Dio pinnedDio(Set<String> pins) => Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    )..httpClientAdapter = IOHttpClientAdapter(
        validateCertificate: (certificate, _, __) =>
            certificate != null && pins.contains(fingerprintOf(certificate.der)),
      );

/// The fingerprint that [host] shows right now. Only to try things out: a real pin is part of the
/// app, because whoever sits in between can also answer this question.
Future<String> readFingerprint(String host) async {
  final socket = await SecureSocket.connect(host, 443, timeout: const Duration(seconds: 10));
  try {
    return fingerprintOf(socket.peerCertificate!.der);
  } finally {
    socket.destroy();
  }
}
