import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Client RAT',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const ClientPage(),
    );
  }
}

class ClientPage extends StatefulWidget {
  const ClientPage({super.key});
  @override
  State<ClientPage> createState() => _ClientPageState();
}

class _ClientPageState extends State<ClientPage> {
  IO.Socket? socket;
  String pairingId = "PAIR-0001";
  String serverUrl = "http://legal.kaira.my.id:4498"; // GANTI INI TUAN!
  String status = "Belum terhubung";

  @override
  void initState() {
    super.initState();
    connectSocket();
  }

  void connectSocket() {
    socket = IO.io(serverUrl, IO.OptionBuilder()
        .setTransports(['websocket'])
        .disableAutoConnect()
        .build());

    socket!.connect();
    
    socket!.onConnect((_) {
      setState(() => status = "Terhubung ke Server");
      socket!.emit('register-client', {'pairingId': pairingId});
    });

    socket!.on('command', (data) async {
      String cmd = data['cmd'];
      if (cmd == 'device_info') {
        final plugin = DeviceInfoPlugin();
        final androidInfo = await plugin.androidInfo;
        socket!.emit('response', {
          'pairingId': pairingId,
          'result': "Model: ${androidInfo.model}, Android: ${androidInfo.version.release}"
        });
      } else if (cmd == 'ping') {
        socket!.emit('response', {'pairingId': pairingId, 'result': 'Pong!'});
      }
    });

    socket!.onDisconnect((_) {
      setState(() => status = "Terputus");
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Client Service')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Pairing ID: $pairingId', style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 10),
            Text('Status: $status', style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
