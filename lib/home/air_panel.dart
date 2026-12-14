import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../domain/air.dart';
import 'air_text.dart';
import 'app_theme.dart';

const _noDoctor = 'O RiniApp não substitui a orientação de um médico.';

class AirPanel extends StatelessWidget {
  const AirPanel({super.key, required this.reading, required this.notice});

  final AirReading reading;
  final String? notice;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (notice case final notice?) ...[
        _Notice(notice),
        const SizedBox(height: 16),
      ],
      _Scale(current: reading.level),
      if (reading.healthMessage case final message?) ...[
        const SizedBox(height: 14),
        Text(message),
      ],
      const SizedBox(height: 8),
      _TwoColumns([
        for (final (pollutant, index) in shownPollutants(reading))
          _PollutantCell(pollutant, index),
      ]),
      const SizedBox(height: 10),
      Text(
        'Toque em um poluente para saber mais. $_noDoctor',
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );
}

/// Tem a forma do painel de medição, para a tela não pular quando ela chega.
class LoadingPanel extends StatelessWidget {
  const LoadingPanel({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Scale(current: null),
      const SizedBox(height: 14),
      Semantics(
        liveRegion: true,
        child: const Text('Buscando a medição mais recente da CETESB.\n'),
      ),
      const SizedBox(height: 8),
      _TwoColumns([
        for (var i = 0; i < 4; i++)
          const SizedBox(
            height: 48,
            child: Align(
              alignment: Alignment(0, .7),
              child: _Bar(value: 0, color: Colors.transparent),
            ),
          ),
      ]),
      const SizedBox(height: 40),
    ],
  );
}

class MessagePanel extends StatelessWidget {
  const MessagePanel({
    super.key,
    required this.message,
    required this.action,
    required this.onAction,
    this.secondAction,
    this.onSecondAction,
  });

  final String message;
  final String action;
  final VoidCallback onAction;
  final String? secondAction;
  final VoidCallback? onSecondAction;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(message, style: const TextStyle(fontSize: 16, height: 1.4)),
      const SizedBox(height: 18),
      FilledButton(
        onPressed: onAction,
        child: Text(action, textAlign: TextAlign.center),
      ),
      if (secondAction case final secondAction?) ...[
        const SizedBox(height: 4),
        TextButton(
          onPressed: onSecondAction,
          child: Text(secondAction, textAlign: TextAlign.center),
        ),
      ],
    ],
  );
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AirLevel.moderate.color.withValues(alpha: .2),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.history, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    ),
  );
}

class _Scale extends StatelessWidget {
  const _Scale({required this.current});

  final AirLevel? current;

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.onSurface;
    return Row(
      spacing: 4,
      children: [
        for (final level in AirLevel.values)
          Expanded(
            child: Container(
              height: 7,
              decoration: BoxDecoration(
                color: level.color.withValues(
                  alpha: level == current ? 1 : .42,
                ),
                borderRadius: BorderRadius.circular(9),
                border: level == current
                    ? Border.all(
                        color: outline,
                        width: 2,
                        strokeAlign: BorderSide.strokeAlignOutside,
                      )
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

class _TwoColumns extends StatelessWidget {
  const _TwoColumns(this.cells);

  final List<Widget> cells;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < cells.length; i += 2)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 20,
            children: [
              Expanded(child: cells[i]),
              Expanded(
                child: i + 1 < cells.length
                    ? cells[i + 1]
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
    ],
  );
}

class _PollutantCell extends StatelessWidget {
  const _PollutantCell(this.pollutant, this.index);

  final Pollutant pollutant;
  final int index;

  @override
  Widget build(BuildContext context) {
    final level = AirLevel.of(index);
    void openDetails() => unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => _PollutantSheet(pollutant, index),
      ),
    );
    return Semantics(
      button: true,
      label: '${pollutant.label}, índice $index, ${level.label}',
      onTapHint: 'saber mais',
      onTap: openDetails,
      excludeSemantics: true,
      child: InkWell(
        onTap: openDetails,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Expanded(child: Text(pollutant.label)),
                    Text(
                      '$index',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                _Bar(value: index / 120, color: level.color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.color});

  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(9),
    child: ColoredBox(
      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .18),
      child: SizedBox(
        height: 5,
        width: double.infinity,
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: value.clamp(0, 1),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(9),
            ),
          ),
        ),
      ),
    ),
  );
}

class _PollutantSheet extends StatelessWidget {
  const _PollutantSheet(this.pollutant, this.index);

  final Pollutant pollutant;
  final int index;

  @override
  Widget build(BuildContext context) {
    const heading = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
    const body = TextStyle(fontSize: 16, height: 1.4);
    final level = AirLevel.of(index);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              pollutant.label,
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            spacing: 8,
            children: [
              CircleAvatar(radius: 5, backgroundColor: level.color),
              Expanded(
                child: Text('Índice $index, ${level.label}', style: body),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(pollutant.description, style: body),
          const SizedBox(height: 16),
          const Text('Para quem tem rinite', style: heading),
          const SizedBox(height: 4),
          Text(pollutant.rhinitisEffect, style: body),
          const SizedBox(height: 16),
          const Text(_noDoctor, style: TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}
