import '../domain/air.dart';
import '../domain/location.dart';
import '../domain/sao_paulo_time.dart';

const _oldAfter = Duration(hours: 3);

extension AirLevelText on AirLevel {
  String get label => switch (this) {
    AirLevel.good => 'Boa',
    AirLevel.moderate => 'Moderada',
    AirLevel.bad => 'Ruim',
    AirLevel.veryBad => 'Muito ruim',
    AirLevel.terrible => 'Péssima',
  };
}

extension PollutantText on Pollutant {
  String get label => switch (this) {
    Pollutant.pm25 => 'Partículas finas',
    Pollutant.pm10 => 'Partículas inaláveis',
    Pollutant.o3 => 'Ozônio',
    Pollutant.no2 => 'Dióxido de nitrogênio',
    Pollutant.so2 => 'Dióxido de enxofre',
    Pollutant.co => 'Monóxido de carbono',
  };

  String get description => switch (this) {
    Pollutant.pm25 =>
      'São partículas muito pequenas, sólidas ou líquidas. Vêm de veículos, '
          'queimadas e indústrias, e chegam ao fundo dos pulmões.',
    Pollutant.pm10 =>
      'São poeira, fuligem e outras partículas em suspensão. Vêm do trânsito, '
          'de obras e do solo seco.',
    Pollutant.o3 =>
      'É um gás que se forma quando a luz do sol reage com a poluição de '
          'veículos e indústrias. Costuma subir em tardes de sol.',
    Pollutant.no2 =>
      'É um gás que sai da queima de combustíveis. Costuma ser mais alto perto '
          'de ruas com muito trânsito.',
    Pollutant.so2 =>
      'É um gás que sai da queima de combustíveis com enxofre, como o óleo '
          'diesel, e de algumas indústrias.',
    Pollutant.co =>
      'É um gás sem cor e sem cheiro. Sai da queima incompleta de '
          'combustíveis, principalmente em veículos.',
  };

  /// As fontes de cada texto estão em docs/textos-de-saude.md.
  String get rhinitisEffect => switch (this) {
    Pollutant.pm25 =>
      'Podem irritar as vias respiratórias. Estudos associam essas partículas '
          'à rinite, mas os resultados variam.',
    Pollutant.pm10 =>
      'Boa parte fica retida no nariz e na garganta. Podem irritar as vias '
          'respiratórias.',
    Pollutant.o3 =>
      'Irrita a garganta e as vias respiratórias. Junto com o pólen, pode '
          'piorar os sintomas de quem tem alergia.',
    Pollutant.no2 =>
      'Irrita as vias respiratórias. Pode aumentar a reação a alérgenos, como '
          'o pólen.',
    Pollutant.so2 => 'Em níveis altos, causa ardência no nariz e na garganta.',
    Pollutant.co =>
      'Não costuma irritar o nariz. Em níveis altos, reduz o oxigênio que o '
          'sangue leva ao corpo.',
  };
}

/// Poluentes ligados à irritação das vias respiratórias, do pior para o
/// melhor. SO2 e CO só entram quando explicam o índice geral.
List<(Pollutant, int)> shownPollutants(AirReading reading) =>
    [
      for (final MapEntry(key: pollutant, value: index)
          in reading.pollutants.entries)
        if (pollutant == reading.dominant ||
            pollutant != Pollutant.so2 && pollutant != Pollutant.co)
          (pollutant, index),
    ]..sort((a, b) {
      final byIndex = b.$2.compareTo(a.$2);
      return byIndex != 0 ? byIndex : a.$1.index.compareTo(b.$1.index);
    });

const _accentedCityWords = {
  'ANDRE': 'André',
  'ARACATUBA': 'Araçatuba',
  'CARAPICUIBA': 'Carapicuíba',
  'CUBATAO': 'Cubatão',
  'GUARATINGUETA': 'Guaratinguetá',
  'JACAREI': 'Jacareí',
  'JAU': 'Jaú',
  'JOSE': 'José',
  'JUNDIAI': 'Jundiaí',
  'MARILIA': 'Marília',
  'MAUA': 'Mauá',
  'PAULINIA': 'Paulínia',
  'RIBEIRAO': 'Ribeirão',
  'SAO': 'São',
  'SEBASTIAO': 'Sebastião',
  'TABOAO': 'Taboão',
  'TATUI': 'Tatuí',
  'TAUBATE': 'Taubaté',
};

/// A CETESB publica as cidades em maiúsculas e sem acento.
String cityLabel(String city) => city
    .split(' ')
    .map(
      (word) => switch (word) {
        'DO' || 'DA' || 'DOS' || 'DAS' || 'DE' => word.toLowerCase(),
        '' => '',
        _ =>
          _accentedCityWords[word] ?? word[0] + word.substring(1).toLowerCase(),
      },
    )
    .join(' ');

/// Por exemplo "a 1,2 km".
String distanceText(double km) {
  final number = km < 10 ? km.toStringAsFixed(1) : km.toStringAsFixed(0);
  return 'a ${number.replaceFirst('.', ',')} km';
}

/// Por exemplo "das 20h", "de ontem às 20h" ou "de 10/12 às 20h".
String measuredAtText(DateTime measuredAt, DateTime now) {
  final local = saoPauloTime(measuredAt);
  final today = saoPauloTime(now);
  final daysAgo = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(local.year, local.month, local.day)).inDays;
  final hour = local.hour;
  if (daysAgo == 0) return hour == 1 ? 'da 1h' : 'das ${hour}h';
  String two(int n) => '$n'.padLeft(2, '0');
  final day = daysAgo == 1 ? 'ontem' : '${two(local.day)}/${two(local.month)}';
  return 'de $day ${hour == 1 ? 'à' : 'às'} ${hour}h';
}

/// Aviso sobre medição salva ou antiga. Nulo quando ela é recente.
String? readingNotice(
  AirReading reading, {
  required bool isSaved,
  required DateTime now,
}) {
  final when = measuredAtText(reading.measuredAt, now);
  final isOld = now.difference(reading.measuredAt) > _oldAfter;
  return switch ((isSaved, isOld)) {
    (false, false) => null,
    (false, true) => 'Medição antiga, $when.',
    (true, false) => 'Não foi possível atualizar.\nMedição salva $when.',
    (true, true) => 'Não foi possível atualizar.\nMedição antiga, $when.',
  };
}

extension LocationProblemText on LocationProblem {
  String get explanation => switch (this) {
    LocationProblem.denied =>
      'Sem a sua localização, o app não sabe qual estação fica mais perto. '
          'Escolha uma na lista.',
    LocationProblem.deniedForever =>
      'O app não tem permissão para usar a sua localização. Escolha uma '
          'estação na lista ou permita o acesso nas configurações do aparelho.',
    LocationProblem.serviceOff =>
      'A localização do aparelho está desligada. Escolha uma estação na lista '
          'ou ligue a localização.',
    LocationProblem.noFix =>
      'Não foi possível encontrar a sua localização agora. Escolha uma estação '
          'na lista ou tente de novo.',
  };
}
