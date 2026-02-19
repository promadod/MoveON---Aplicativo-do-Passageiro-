import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

// O import do seu arquivo main para podermos navegar para a HomeCliente
import 'main.dart'; 

class LoginClienteScreen extends StatefulWidget {
  const LoginClienteScreen({super.key});

  @override
  State<LoginClienteScreen> createState() => _LoginClienteScreenState();
}

class _LoginClienteScreenState extends State<LoginClienteScreen> {
  final _nomeController = TextEditingController();
  final _whatsappController = TextEditingController();
  bool _isLoading = false;

  final Color corDestaque = Colors.white; 
  final Color corTextoBotao = Colors.black;

  @override
  void initState() {
    super.initState();
    _verificarLogin();
  }

  // Verifica se o cliente já acessou antes e pula o login
  void _verificarLogin() async {
    final prefs = await SharedPreferences.getInstance();
    String? nome = prefs.getString('cliente_nome');
    String? zap = prefs.getString('cliente_whatsapp');

    if (nome != null && zap != null) {
      _irParaHome(nome, zap);
    }
  }

  // Função chamada ao clicar no botão ENTRAR
  void _salvarEEntrar() async {
    if (_nomeController.text.isEmpty || _whatsappController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Preencha seu nome e WhatsApp para continuar.")),
      );
      return;
    }

    setState(() => _isLoading = true);

    // Salva os dados no celular
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cliente_nome', _nomeController.text);
    await prefs.setString('cliente_whatsapp', _whatsappController.text);

    // Simula um delay rápido para dar tempo da animação de loading
    await Future.delayed(const Duration(milliseconds: 1500));

    _irParaHome(_nomeController.text, _whatsappController.text);
  }

  // Pede a localização e vai pro Mapa
  void _irParaHome(String nome, String zap) async {
    var status = await Permission.location.request();
    if (status.isGranted) {
      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HomeCliente(nome: nome, whatsapp: zap)),
        );
      }
    } else {
      await Permission.location.request(); 
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 1. IMAGEM DE FUNDO
          Positioned.fill(
            child: Image.asset(
              'assets/fundo_login.png', // A IMAGEM DO MOTORISTA QUE VOCÊ VAI COPIAR
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(color: const Color(0xFF111111));
              },
            ),
          ),

          // 2. CAMADA ESCURA POR CIMA
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.6),
            ),
          ),

          // 3. CONTEÚDO CENTRAL (GLASSMORPHISM)
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(30),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  
                  Text(
                    "MoveON",
                    style: GoogleFonts.poppins(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 2,
                    ),
                  ),
                  Text(
                    "Passageiro",
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.white70,
                      letterSpacing: 5,
                    ),
                  ),
                  
                  const SizedBox(height: 50),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), 
                      child: Container(
                        padding: const EdgeInsets.all(25),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1), 
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withOpacity(0.2)),
                        ),
                        child: Column(
                          children: [
                            Text(
                              "Bem Vindo",
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w600
                              ),
                            ),
                            const SizedBox(height: 20),

                            TextField(
                              controller: _nomeController,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.person, color: Colors.white70),
                                hintText: "Seu Nome",
                                hintStyle: const TextStyle(color: Colors.white54),
                                filled: true,
                                fillColor: Colors.black.withOpacity(0.3),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none
                                ),
                              ),
                            ),
                            
                            const SizedBox(height: 15),

                            TextField(
                              controller: _whatsappController,
                              keyboardType: TextInputType.phone,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.phone, color: Colors.white70),
                                hintText: "Seu WhatsApp (Só números)",
                                hintStyle: const TextStyle(color: Colors.white54),
                                filled: true,
                                fillColor: Colors.black.withOpacity(0.3),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none
                                ),
                              ),
                            ),

                            const SizedBox(height: 30),

                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _salvarEEntrar,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: corDestaque,
                                  foregroundColor: corTextoBotao,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)
                                  )
                                ),
                                child: _isLoading 
                                  ? const CircularProgressIndicator(color: Colors.black)
                                  : Text(
                                      "ENTRAR", 
                                      style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.bold, 
                                        fontSize: 16
                                      )
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}