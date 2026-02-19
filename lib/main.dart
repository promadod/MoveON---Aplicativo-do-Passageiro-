import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

import 'mapa_screen.dart';
import 'historico_cliente.dart'; 
import 'api_client.dart'; 
import 'login_cliente.dart'; // IMPORTANDO A SUA NOVA TELA DE LOGIN

void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    localizationsDelegates: [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: [Locale('pt', 'BR')],
    home: LoginClienteScreen(), // AGORA O APP COMEÇA DIRETAMENTE NA SUA NOVA TELA
  ));
}

// ============================================================================
// TELA 2: HOME COM A NOVA ORDEM DE ABAS E CORES PRETAS
// ============================================================================
class HomeCliente extends StatefulWidget {
  final String nome;
  final String whatsapp;

  const HomeCliente({super.key, required this.nome, required this.whatsapp});

  @override
  State<HomeCliente> createState() => _HomeClienteState();
}

class _HomeClienteState extends State<HomeCliente> {
  int _indiceAtual = 0;

  void _irParaAbaAgendadas() {
    setState(() {
      _indiceAtual = 2; 
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> telas = [
      MapaScreen(nome: widget.nome, whatsapp: widget.whatsapp, onPedidoRealizado: _irParaAbaAgendadas), 
      HistoricoClienteScreen(whatsapp: widget.whatsapp), 
      CorridasAgendadasScreen(whatsapp: widget.whatsapp),                      
      MenuClienteTab(whatsapp: widget.whatsapp),          
    ];

    return Scaffold(
      body: telas[_indiceAtual],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _indiceAtual,
        onTap: (index) => setState(() => _indiceAtual = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.black, 
        selectedItemColor: Colors.greenAccent, 
        unselectedItemColor: Colors.white60, 
        selectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 11),
        unselectedLabelStyle: GoogleFonts.poppins(fontSize: 11),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.map_outlined), activeIcon: Icon(Icons.map), label: "Pedir"),
          BottomNavigationBarItem(icon: Icon(Icons.history_outlined), activeIcon: Icon(Icons.history), label: "Corridas"),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_month_outlined), activeIcon: Icon(Icons.calendar_month), label: "Agendadas"),
          BottomNavigationBarItem(icon: Icon(Icons.menu), label: "Menu"),
        ],
      ),
    );
  }
}

// ============================================================================
// TELA 3: CORRIDAS AGENDADAS (Com Endereço de Origem e Botão WhatsApp)
// ============================================================================
class CorridasAgendadasScreen extends StatefulWidget {
  final String whatsapp;
  const CorridasAgendadasScreen({super.key, required this.whatsapp});

  @override
  State<CorridasAgendadasScreen> createState() => _CorridasAgendadasScreenState();
}

class _CorridasAgendadasScreenState extends State<CorridasAgendadasScreen> {
  final ApiClient _api = ApiClient();
  List<dynamic> _meusPedidos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _carregarPedidos();
  }

  Future<void> _carregarPedidos() async {
    setState(() => _isLoading = true);
    try {
      final response = await _api.dio.get('corridas/');
      if (mounted) {
        setState(() {
          _meusPedidos = (response.data as List).where((c) => 
            c['cliente_whatsapp'] == widget.whatsapp && 
            (c['status'] == 'SOLICITADO' || c['status'] == 'ACEITO')
          ).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _cancelarPedido(int id) async {
    try {
      await _api.dio.patch('corridas/$id/atualizar_status/', data: {'status': 'CANCELADO'});
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Pedido Cancelado!"), backgroundColor: Colors.orange));
      _carregarPedidos(); 
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Erro ao cancelar."), backgroundColor: Colors.red));
    }
  }

  void _falarComMotorista(dynamic corrida) async {
    String wppMotorista = corrida['motorista_whatsapp'] ?? ""; 
    if (wppMotorista.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Motorista ainda não configurou o WhatsApp.")));
      return;
    }
    final url = Uri.parse("https://wa.me/55$wppMotorista");
    launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Corridas Agendadas", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        actions: [ IconButton(icon: const Icon(Icons.refresh), onPressed: _carregarPedidos) ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.black))
        : _meusPedidos.isEmpty 
          ? Center(child: Text("Nenhuma corrida ativa.", style: GoogleFonts.poppins(color: Colors.grey)))
          : RefreshIndicator(
              onRefresh: _carregarPedidos, color: Colors.black,
              child: ListView.builder(
                padding: const EdgeInsets.all(15), itemCount: _meusPedidos.length,
                itemBuilder: (context, i) {
                  var pedido = _meusPedidos[i];
                  String dataStr = pedido['data_agendamento'] != null ? pedido['data_agendamento'].toString() : "";
                  if (dataStr.isNotEmpty && !dataStr.endsWith('Z')) dataStr += 'Z';
                  
                  String dataTxt = dataStr.isNotEmpty 
                    ? "Agendado para: ${DateFormat('dd/MM - HH:mm').format(DateTime.parse(dataStr).toLocal())}"
                    : "Pedido Imediato (Agora)";
                  
                  return Card(
                    elevation: 2, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)), margin: const EdgeInsets.only(bottom: 15),
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(dataTxt, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13)),
                              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: Colors.green[100], borderRadius: BorderRadius.circular(5)), child: Text(pedido['status'], style: GoogleFonts.poppins(color: Colors.green[800], fontSize: 12, fontWeight: FontWeight.bold)))
                            ],
                          ),
                          const Divider(height: 20),
                          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.circle, size: 12, color: Colors.blue), const SizedBox(width: 8), Expanded(child: Text("Origem: ${pedido['origem_texto']}", style: const TextStyle(fontSize: 13, color: Colors.black87)))]),
                          const SizedBox(height: 8),
                          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.square, size: 12, color: Colors.black), const SizedBox(width: 8), Expanded(child: Text("Destino: ${pedido['destino_texto']}", style: const TextStyle(fontSize: 13)))]),
                          const SizedBox(height: 20),
                          
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _cancelarPedido(pedido['id']),
                                  style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red), foregroundColor: Colors.red, padding: const EdgeInsets.symmetric(vertical: 12)),
                                  child: const Text("CANCELAR", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _falarComMotorista(pedido),
                                  icon: const Icon(Icons.chat, size: 16),
                                  label: const Text("WHATSAPP", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green[700], foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12)),
                                ),
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

// ============================================================================
// TELA 4: MENU DO CLIENTE
// ============================================================================
class MenuClienteTab extends StatelessWidget {
  final String whatsapp;
  const MenuClienteTab({super.key, required this.whatsapp});

  void _sair(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    // Envia de volta para a nova tela de Login
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginClienteScreen()), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Menu", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white)), backgroundColor: Colors.black, centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Center(child: CircleAvatar(radius: 40, backgroundColor: Colors.black12, child: Icon(Icons.person, size: 40, color: Colors.black))),
          const SizedBox(height: 10),
          Center(child: Text("Sua Conta", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold))),
          const SizedBox(height: 30),

          ListTile(
            leading: const Icon(Icons.handshake, color: Colors.black),
            title: Text("Falar com Motorista", style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
            subtitle: const Text("agendar corridas com quilometragem maior"),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: Colors.grey[300]!)),
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const NegociarScreen()));
            },
          ),
          
          const SizedBox(height: 20),
          
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _sair(context),
              icon: const Icon(Icons.logout, color: Colors.red),
              label: const Text("SAIR DA CONTA", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red), padding: const EdgeInsets.symmetric(vertical: 15)),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// TELA INTERNA: NEGOCIAR E CHAMAR ZAP DO MOTORISTA
// ============================================================================
class NegociarScreen extends StatefulWidget {
  const NegociarScreen({super.key});

  @override
  State<NegociarScreen> createState() => _NegociarScreenState();
}

class _NegociarScreenState extends State<NegociarScreen> {
  final ApiClient _api = ApiClient();
  bool _isLoading = false;

  void _abrirZapMotorista() async {
    setState(() => _isLoading = true);
    try {
      final response = await _api.dio.get('motoristas/1/'); 
      String numeroMotorista = response.data['whatsapp'] ?? ""; 

      if (numeroMotorista.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Número do motorista indisponível.")));
        setState(() => _isLoading = false);
        return;
      }

      final url = Uri.parse("https://wa.me/55$numeroMotorista?text=Olá, gostaria de negociar uma corrida particular no app MoveON.");
      launchUrl(url, mode: LaunchMode.externalApplication);
      
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Motorista não encontrado.")));
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Fale com o Motorista", style: TextStyle(color: Colors.white)), backgroundColor: Colors.black, iconTheme: const IconThemeData(color: Colors.white)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.chat_bubble, size: 100, color: Colors.green), 
            const SizedBox(height: 20),
            const Text("Precisa de algo especial?", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: Text("Para viagens longas, pacotes mensais ou negociações especiais, fale diretamente com o motorista titular do app.", textAlign: TextAlign.center),
            ),
            _isLoading 
              ? const CircularProgressIndicator(color: Colors.green)
              : ElevatedButton.icon(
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