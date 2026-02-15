import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'mapa_screen.dart';
import 'historico_cliente.dart'; 

void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    localizationsDelegates: [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: [Locale('pt', 'BR')],
    home: SplashLoginScreen(),
  ));
}

// TELA 1: LOGIN
class SplashLoginScreen extends StatefulWidget {
  const SplashLoginScreen({super.key});

  @override
  State<SplashLoginScreen> createState() => _SplashLoginScreenState();
}

class _SplashLoginScreenState extends State<SplashLoginScreen> {
  final _nomeController = TextEditingController();
  final _zapController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _verificarLogin();
  }

  void _verificarLogin() async {
    final prefs = await SharedPreferences.getInstance();
    String? nome = prefs.getString('cliente_nome');
    String? zap = prefs.getString('cliente_whatsapp');

    if (nome != null && zap != null) {
      _irParaHome(nome, zap);
    }
  }

  void _salvarEEntrar() async {
    if (_nomeController.text.isEmpty || _zapController.text.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cliente_nome', _nomeController.text);
    await prefs.setString('cliente_whatsapp', _zapController.text);

    _irParaHome(_nomeController.text, _zapController.text);
  }

  void _irParaHome(String nome, String zap) async {
    var status = await Permission.location.request();
    if (status.isGranted) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HomeCliente(nome: nome, whatsapp: zap)),
        );
      }
    } else {
      await Permission.location.request(); 
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Padding(
        padding: const EdgeInsets.all(30.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.local_taxi, color: Colors.white, size: 80),
            const SizedBox(height: 20),
            Text("Cliente Oneira", style: GoogleFonts.poppins(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 40),
            TextField(
              controller: _nomeController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(labelText: "Seu Nome", labelStyle: const TextStyle(color: Colors.grey), filled: true, fillColor: Colors.grey[900], border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _zapController,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(labelText: "Seu WhatsApp (Só números)", labelStyle: const TextStyle(color: Colors.grey), filled: true, fillColor: Colors.grey[900], border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(onPressed: _salvarEEntrar, style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black), child: const Text("ENTRAR")),
            )
          ],
        ),
      ),
    );
  }
}

// TELA 2: HOME COM ABAS
class HomeCliente extends StatefulWidget {
  final String nome;
  final String whatsapp;

  const HomeCliente({super.key, required this.nome, required this.whatsapp});

  @override
  State<HomeCliente> createState() => _HomeClienteState();
}

class _HomeClienteState extends State<HomeCliente> {
  int _indiceAtual = 0;

  // Função para mudar a aba (será passada para o Mapa)
  void _irParaAbaHistorico() {
    setState(() {
      _indiceAtual = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> telas = [
      // Passamos a função callback para o Mapa
      MapaScreen(
        nome: widget.nome, 
        whatsapp: widget.whatsapp, 
        onPedidoRealizado: _irParaAbaHistorico
      ), 
      HistoricoClienteScreen(whatsapp: widget.whatsapp), 
      const NegociarScreen(),                                  
    ];

    return Scaffold(
      body: telas[_indiceAtual],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _indiceAtual,
        onTap: (index) => setState(() => _indiceAtual = index),
        selectedItemColor: Colors.black,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.map), label: "Pedir"),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: "Minhas Corridas"),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: "Negociar"),
        ],
      ),
    );
  }
}

// TELA 3: NEGOCIAR
class NegociarScreen extends StatelessWidget {
  const NegociarScreen({super.key});

  void _abrirZapMotorista() async {
    const numeroMotorista = "5521999999999"; 
    final url = Uri.parse("https://wa.me/$numeroMotorista?text=Olá, gostaria de negociar uma corrida particular.");
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      print("Erro ao abrir zap");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Fale com o Motorista"), backgroundColor: Colors.black, foregroundColor: Colors.white),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.chat_bubble, size: 100, color: Colors.green), 
            const SizedBox(height: 20),
            const Text("Precisa de algo especial?", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: Text("Para viagens longas, pacotes mensais ou negociações especiais, fale diretamente comigo.", textAlign: TextAlign.center),
            ),
            ElevatedButton.icon(
              onPressed: _abrirZapMotorista,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15)),
              icon: const Icon(Icons.chat),
              label: const Text("CHAMAR NO WHATSAPP"),
            )
          ],
        ),
      ),
    );
  }
}