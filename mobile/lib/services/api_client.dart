import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Adresse imposée au lancement, pour un téléphone physique :
/// `flutter run --dart-define=ONELE_HOTE=mon-mac.local`. Le script
/// `scripts/iphone.sh` la renseigne tout seul.
const _hoteImpose = String.fromEnvironment('ONELE_HOTE');

/// Où joindre l'API, selon d'où l'application tourne.
///
/// Sur le web, on reprend l'hôte qui a servi la page : ouverte depuis un
/// téléphone du réseau local sur `http://192.168.x.y:8090`, l'application
/// s'adresse d'elle-même à `192.168.x.y:8000`, sans rien à configurer.
/// L'émulateur Android, lui, route son propre « localhost » vers lui-même ;
/// 10.0.2.2 est l'alias spécial qui désigne la machine hôte.
String get hoteServeur {
  if (_hoteImpose != '') return _hoteImpose;
  if (kIsWeb) return Uri.base.host;
  return Platform.isAndroid ? '10.0.2.2' : '127.0.0.1';
}

String get apiBase => 'http://$hoteServeur:8000/api';

class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}

class ApiClient {
  static const _tokenKey = 'onele_token';
  static const _delaiMax = Duration(seconds: 15);
  static const _injoignable =
      'Le serveur est injoignable. Vérifiez votre connexion et réessayez.';

  Future<String?> get token async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<void> setToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Future<Map<String, String>> _headers({bool withBody = false}) async {
    final headers = {'Accept': 'application/json'};
    if (withBody) headers['Content-Type'] = 'application/json';
    final t = await token;
    if (t != null) headers['Authorization'] = 'Bearer $t';
    return headers;
  }

  dynamic _decode(http.Response res) {
    if (res.statusCode == 204 || res.body.isEmpty) return null;
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  void _throwIfError(http.Response res, dynamic data) {
    if (res.statusCode >= 200 && res.statusCode < 300) return;
    final message = (data is Map && data['message'] is String)
        ? data['message'] as String
        : 'Une erreur est survenue (${res.statusCode}).';
    throw ApiException(message, res.statusCode);
  }

  /// Envoie la requête et traduit les pannes de réseau : sans cela, l'écran
  /// afficherait le texte brut de l'exception, adresse du serveur comprise.
  Future<dynamic> _envoyer(Future<http.Response> Function() requete) async {
    try {
      final res = await requete().timeout(_delaiMax);
      final data = _decode(res);
      _throwIfError(res, data);
      return data;
    } on http.ClientException {
      throw ApiException(_injoignable, 0);
    } on TimeoutException {
      throw ApiException(_injoignable, 0);
    } on FormatException {
      throw ApiException('Le serveur a renvoyé une réponse illisible.', 0);
    }
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) async {
    final uri = Uri.parse('$apiBase$path').replace(queryParameters: query);
    final headers = await _headers();
    return _envoyer(() => http.get(uri, headers: headers));
  }

  Future<dynamic> post(
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    final headers = await _headers(withBody: true);
    return _envoyer(
      () => http.post(
        Uri.parse('$apiBase$path'),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      ),
    );
  }

  Future<dynamic> put(String path, {Map<String, dynamic>? body}) async {
    final headers = await _headers(withBody: true);
    return _envoyer(
      () => http.put(
        Uri.parse('$apiBase$path'),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      ),
    );
  }

  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) async {
    final headers = await _headers(withBody: true);
    return _envoyer(
      () => http.patch(
        Uri.parse('$apiBase$path'),
        headers: headers,
        body: body != null ? jsonEncode(body) : null,
      ),
    );
  }

  Future<void> delete(String path) async {
    final headers = await _headers();
    await _envoyer(
      () => http.delete(Uri.parse('$apiBase$path'), headers: headers),
    );
  }
}
