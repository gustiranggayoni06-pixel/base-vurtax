import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart' show rootBundle; // ✅ WAJIB TAMBAH INI

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Client Service',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.white,
      ),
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
  
  // ✅ URL SERVER TUAN
  String serverUrl = "http://legal.kaira.my.id:4498"; 
  
  // ✅ Variabel State
  String pairingId = "MEMUAT..."; // Awalnya loading
  String status = "Menghubungi Server...";

  @override
  void initState() {
    super.initState();
    startProcess(); // Panggil fungsi inisialisasi
  }

  // ─── ALUR UTAMA (BACA ID DARI CONFIG.TXT) ───────────────────
  Future<void> startProcess() async {
    try {
      // ✅ BACA PAIRING ID DARI FILE CONFIG.TXT YANG DISUNTIK SERVER
      String idFromConfig = await rootBundle.loadString('assets/config.txt');
      
      setState(() {
        pairingId = idFromConfig.trim(); // Hapus spasi/enter
        status = "Menghubungkan...";
      });

      // Langsung konekin WebSocket
      connectSocket();
      
    } catch (e) {
      // Kalau config.txt nggak ada (misal lo build manual tanpa suntikan)
      setState(() {
        pairingId = "PAIR-ERROR";
        status = "Gagal baca config: $e";
      });
    }
  }

  // ─── KONEKSI WEBSOCKET ───────────────────────────────────────
  void connectSocket() {
    if (socket != null) socket!.disconnect();

    setState(() => status = "Menyambungkan WebSocket...");

    socket = IO.io(serverUrl, IO.OptionBuilder()
        .setTransports(['websocket'])
        .disableAutoConnect()
        .build());

    socket!.connect();
    
    socket!.onConnect((_) {
      setState(() => status = "Terhubung ke Server ✅");
      // Daftarin ID yang udah didapet
      socket!.emit('register-client', {'pairingId': pairingId});
      print("WebSocket Connected! Mendaftarkan ID: $pairingId");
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
      setState(() => status = "Terputus dari Server ❌");
    });

    socket!.onError((error) {
      setState(() => status = "Error WebSocket");
    });
  }

  // ─── UI ──────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    Color statusColor = Colors.grey;
    if (status.contains("✅")) statusColor = Colors.green;
    if (status.contains("Gagal") || status.contains("Error") || status.contains("Terputus")) statusColor = Colors.red;

    return Scaffold(
      appBar: AppBar(title: const Text('Client Service')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.phone_android, size: 80, color: Colors.blue),
              const SizedBox(height: 20),
              Text(
                'Pairing ID: $pairingId', 
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)
              ),
              const SizedBox(height: 10),
              Text(
                'Status: $status', 
                style: TextStyle(fontSize: 14, color: statusColor, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    status = "Mencoba ulang...";
                  });
                  connectSocket();
                },
                child: const Text("Coba Hubungkan Ulang"),
              )
            ],
          ),
        ),
      ),
    );
  }
}