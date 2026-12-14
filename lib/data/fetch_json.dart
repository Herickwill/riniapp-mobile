import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/source_exception.dart';

/// Busca um JSON. Toda falha de rede, prazo, status ou formato vira
/// [SourceException].
Future<Object?> fetchJson(
  http.Client client,
  Uri uri, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  final http.Response response;
  try {
    response = await client.get(uri).timeout(timeout);
  } on Exception catch (e) {
    throw SourceException('Sem resposta de ${uri.host}: $e');
  }
  if (response.statusCode != 200) {
    throw SourceException('${uri.host} respondeu ${response.statusCode}');
  }
  try {
    return jsonDecode(utf8.decode(response.bodyBytes));
  } on FormatException {
    throw SourceException('${uri.host} não respondeu em JSON');
  }
}
