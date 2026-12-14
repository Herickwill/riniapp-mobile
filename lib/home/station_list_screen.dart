import 'package:material_ui/material_ui.dart';

import '../domain/air.dart';
import '../domain/search_stations.dart';
import 'air_text.dart';
import 'app_theme.dart';

class StationListScreen extends StatefulWidget {
  const StationListScreen({
    super.key,
    required this.stations,
    required this.onChoose,
    required this.onUseLocation,
  });

  final List<Station> stations;
  final ValueChanged<Station> onChoose;
  final VoidCallback onUseLocation;

  @override
  State<StationListScreen> createState() => _StationListScreenState();
}

class _StationListScreenState extends State<StationListScreen> {
  String _query = '';

  void _leaveWith(VoidCallback action) {
    Navigator.of(context).pop();
    action();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final found = searchStations(widget.stations, _query);
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Escolha uma estação'),
        titleTextStyle: TextStyle(
          fontFamily: 'Outfit',
          fontSize: 19,
          fontWeight: FontWeight.w600,
          color: colors.onSurface,
        ),
        titleSpacing: 4,
        backgroundColor: colors.surface,
        scrolledUnderElevation: 0,
        systemOverlayStyle: systemBarsFor(
          top: colors.brightness,
          bottom: colors.brightness,
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (query) => setState(() => _query = query),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Buscar por estação ou cidade',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: colors.onSurface.withValues(alpha: .08),
                border: fieldBorder,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.only(
                bottom: 16 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              itemCount: found.isEmpty ? 2 : found.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return ListTile(
                    leading: const Icon(Icons.my_location),
                    title: const Text('Usar minha localização'),
                    onTap: () => _leaveWith(widget.onUseLocation),
                  );
                }
                if (found.isEmpty) {
                  return const ListTile(
                    title: Text('Nenhuma estação com esse nome ou cidade.'),
                  );
                }
                final station = found[i - 1];
                return _StationTile(
                  station,
                  onTap: () => _leaveWith(() => widget.onChoose(station)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StationTile extends StatelessWidget {
  const _StationTile(this.station, {required this.onTap});

  final Station station;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reading = station.reading;
    return ListTile(
      title: Text(station.name),
      subtitle: Text(cityLabel(station.city)),
      trailing: reading == null
          ? const Text('Sem medição')
          : Semantics(
              label: 'Índice ${reading.index}, ${reading.level.label}',
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  Text(
                    '${reading.index}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  CircleAvatar(radius: 5, backgroundColor: reading.level.color),
                ],
              ),
            ),
      onTap: onTap,
    );
  }
}
