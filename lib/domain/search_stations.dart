import 'air.dart';

/// Estações em que todas as palavras da busca aparecem no nome ou na cidade,
/// em ordem alfabética.
List<Station> searchStations(List<Station> stations, String query) {
  final words = _fold(query).split(' ').where((word) => word.isNotEmpty);
  return stations.where((station) {
    final text = _fold('${station.name} ${station.city}');
    return words.every(text.contains);
  }).toList()..sort((a, b) => _fold(a.name).compareTo(_fold(b.name)));
}

const _accented = 'áàâãäéèêëíìîïóòôõöúùûüç';
const _plain = 'aaaaaeeeeiiiiooooouuuuc';

String _fold(String text) => text.toLowerCase().split('').map((letter) {
  final i = _accented.indexOf(letter);
  return i < 0 ? letter : _plain[i];
}).join();
