import 'dart:isolate';
import 'package:flutter/material.dart';

void main() => runApp(const MyApp());

// App base
class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Contador con Isolate',
      theme: ThemeData(useMaterial3: true),
      home: const HomePage(),
    );
  }
}

// Pantalla principal
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  ReceivePort? _receivePort;      // para recibir mensajes del isolate
  SendPort? _sendToIsolate;       // para enviarle comandos al isolate
  Isolate? _isolate;              // referencia al isolate
  int _count = 0;                 // valor mostrado en UI

  @override
  void initState() {
    super.initState();
    _startIsolate();
  }

  Future<void> _startIsolate() async {
    _receivePort = ReceivePort();

    // Escuchar mensajes del isolate
    _receivePort!.listen((msg) {
      if (msg is SendPort) {
        // primer mensaje: el isolate nos pasa su SendPort
        _sendToIsolate = msg;
        setState(() {}); // habilita botones
      } else if (msg is List && msg.isNotEmpty) {
        final type = msg[0];
        if (type == 'value') {
          final value = msg[1] as int;
          setState(() => _count = value);
        }
      }
    });

    // arrancar el isolate y pasarle nuestro SendPort
    _isolate = await Isolate.spawn<SendPort>(
      _isolateEntry,
      _receivePort!.sendPort,
      debugName: 'contador_isolate',
    );
  }

  @override
  void dispose() {
    _receivePort?.close();
    _isolate?.kill(priority: Isolate.immediate);
    super.dispose();
  }

  // Comandos a hilo secundario
  void _inc() => _sendToIsolate?.send('inc');
  void _get() => _sendToIsolate?.send('get');
  void _reset() => _sendToIsolate?.send('reset');

  @override
  Widget build(BuildContext context) {
    final ready = _sendToIsolate != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Contador con hilos (Isolate)')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Valor del contador:', style: TextStyle(fontSize: 18)),
            Text('$_count',
                style: const TextStyle(fontSize: 56, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: ready ? _inc : null,
                  child: const Text('Incrementar (hilo)'),
                ),
                ElevatedButton(
                  onPressed: ready ? _get : null,
                  child: const Text('Mostrar valor'),
                ),
                OutlinedButton(
                  onPressed: ready ? _reset : null,
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (!ready)
              const Text('Inicializando hilo secundario...',
                  style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

// ======= CÓDIGO DEL HILO SECUNDARIO (ISOLATE) =======
void _isolateEntry(SendPort mainSendPort) {
  final port = ReceivePort();
  // Enviar a la UI el SendPort del isolate para recibir comandos
  mainSendPort.send(port.sendPort);

  int count = 0;

  port.listen((message) {
    switch (message) {
      case 'inc':
        count++;
        mainSendPort.send(['value', count]);
        break;
      case 'get':
        mainSendPort.send(['value', count]);
        break;
      case 'reset':
        count = 0;
        mainSendPort.send(['value', count]);
        break;
    }
  });
}




