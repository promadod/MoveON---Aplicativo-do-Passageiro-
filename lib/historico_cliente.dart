import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api_client.dart';

class HistoricoClienteScreen extends StatefulWidget {
  final String whatsapp;

  const HistoricoClienteScreen({super.key, required this.whatsapp});

  @override
  State<HistoricoClienteScreen> createState() => _HistoricoClienteScreenState();
}

class _HistoricoClienteScreenState extends State<HistoricoClienteScreen> {
  final ApiClient _api = ApiClient();
  List<dynamic> _corridas = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _buscarHistorico();
  }

  Future<void> _buscarHistorico() async {
    try {
      // Chama API filtrando pelo WhatsApp do cliente
      final response = await _api.dio.get('corridas/?cliente_whatsapp=${widget.whatsapp}');
      if (mounted) {
        setState(() {
          _corridas = response.data as List;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_corridas.isEmpty) return const Center(child: Text("Você ainda não fez corridas."));

    return Scaffold(
      appBar: AppBar(title: const Text("Minhas Corridas"), backgroundColor: Colors.white, foregroundColor: Colors.black, elevation: 0),
      body: ListView.builder(
        padding: const EdgeInsets.all(15),
        itemCount: _corridas.length,
        itemBuilder: (ctx, i) {
          final item = _corridas[i];
          DateTime data = DateTime.parse(item['data_solicitacao']).toLocal();
          String dataFormatada = DateFormat('dd/MM - HH:mm').format(data);

          // Cores baseadas no status
          Color corStatus = Colors.grey;
          String statusTexto = item['status'];
          if (statusTexto == 'SOLICITADO') { corStatus = Colors.orange; statusTexto = "Aguardando"; }
          if (statusTexto == 'ACEITO') { corStatus = Colors.blue; statusTexto = "Motorista à caminho"; }
          if (statusTexto == 'EM_ANDAMENTO') { corStatus = Colors.green; statusTexto = "Em Viagem"; }
          if (statusTexto == 'CONCLUIDO') { corStatus = Colors.black; statusTexto = "Finalizado"; }

          return Card(
            elevation: 2,
            margin: const EdgeInsets.only(bottom: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: corStatus.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: Text(statusTexto, style: TextStyle(color: corStatus, fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                      Text(dataFormatada, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(children: [const Icon(Icons.circle, size: 10, color: Colors.blue), const SizedBox(width: 8), Expanded(child: Text(item['origem_texto'], maxLines: 1, overflow: TextOverflow.ellipsis))]),
                  const SizedBox(height: 5),
                  Row(children: [const Icon(Icons.square, size: 10, color: Colors.black), const SizedBox(width: 8), Expanded(child: Text(item['destino_texto'], maxLines: 1, overflow: TextOverflow.ellipsis))]),
                  const Divider(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text("R\$ ${item['valor_cobrado']}", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green[700])),
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}