/// Hora de parede em São Paulo, que não tem horário de verão desde 2019. O
/// resultado só serve para ler dia e hora, seja qual for o fuso do aparelho.
DateTime saoPauloTime(DateTime instant) =>
    instant.toUtc().subtract(const Duration(hours: 3));
