import 'package:material_ui/material_ui.dart';

void main() => runApp(const RiniApp());

class RiniApp extends StatelessWidget {
  const RiniApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'RiniApp',
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: Center(child: Text('RiniApp'))),
    );
  }
}
