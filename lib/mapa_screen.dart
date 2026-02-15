import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:dio/dio.dart' as dio_package;
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'api_client.dart';

class MapaScreen extends StatefulWidget {
  final String nome;
  final String whatsapp;
  final VoidCallback onPedidoRealizado;

  const MapaScreen({
    super.key, 
    required this.nome, 
    required this.whatsapp, 
    required this.onPedidoRealizado
  });

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends State<MapaScreen> {
  final MapController _mapController = MapController();
  final ApiClient _api = ApiClient();
  
  Timer? _debounce;
  DateTime? _dataAgendamento;

  // --- CONFIGURAÇÕES ---
  double _precoPorKm = 2.0; 
  double _taxaDeslocamento = 0.0;
  bool _permitirImediata = true; 

  LatLng? _origemPosicao;
  LatLng? _destinoPosicao;
  List<LatLng> _rotaPoints = [];
  
  final TextEditingController _origemController = TextEditingController();
  final TextEditingController _destinoController = TextEditingController();
  
  final FocusNode _focusOrigem = FocusNode();
  final FocusNode _focusDestino = FocusNode();
  bool _editandoOrigem = false;

  List<dynamic> _sugestoesEndereco = [];
  bool _mostrarSugestoes = false;
  bool _buscandoEndereco = false;
  
  double _distanciaKm = 0.0;
  double _precoEstimado = 0.0;
  bool _calculandoRota = false;

  @override
  void initState() {
    super.initState();
    _buscarConfiguracoes();
    _localizarUsuario(); 
    
    _focusOrigem.addListener(() {
      if (_focusOrigem.hasFocus) setState(() => _editandoOrigem = true);
    });
    _focusDestino.addListener(() {
      if (_focusDestino.hasFocus) setState(() => _editandoOrigem = false);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _origemController.dispose();
    _destinoController.dispose();
    _focusOrigem.dispose();
    _focusDestino.dispose();
    super.dispose();
  }

  Future<void> _buscarConfiguracoes() async {
    try {
      final resPreco = await _api.dio.get('corridas/gerenciar_preco/');
      final resStatus = await _api.dio.get('corridas/status_imediato/');

      if (mounted) {
        setState(() {
          _precoPorKm = double.parse(resPreco.data['valor'].toString());
          _taxaDeslocamento = resPreco.data['taxa'] != null 
              ? double.parse(resPreco.data['taxa'].toString()) 
              : 0.0;
          _permitirImediata = resStatus.data['ativo'];
        });
      }
    } catch (e) {
      print("Erro configs: $e");
    }
  }

  Future<void> _localizarUsuario() async {
    setState(() {
      _sugestoesEndereco = [];
      _mostrarSugestoes = false;
      FocusScope.of(context).unfocus();
    });

    try {
      Position pos = await Geolocator.getCurrentPosition();
      
      String nomeRua = "Minha Localização";
      try {
        final url = Uri.parse("https://nominatim.openstreetmap.org/reverse?format=json&lat=${pos.latitude}&lon=${pos.longitude}");
        final response = await http.get(url, headers: {'User-Agent': 'app_motorista_br'});
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          final address = data['address'];
          String rua = address['road'] ?? address['suburb'] ?? "";
          String numero = address['house_number'] ?? "";
          nomeRua = numero.isNotEmpty ? "$rua, $numero" : rua;
          if (nomeRua.isEmpty) nomeRua = "Minha Localização";
        }
      } catch (e) {
        print("Erro GPS Reverso: $e");
      }

      setState(() {
        _origemPosicao = LatLng(pos.latitude, pos.longitude);
        _origemController.text = nomeRua;
        if (_destinoPosicao != null) _calcularRota();
      });
      _mapController.move(_origemPosicao!, 15);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Ative o GPS.")));
      }
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), () {
      _buscarEndereco(query);
    });
  }

  
  void _buscarEndereco(String query) async {
    if (query.length < 3) return;
    setState(() => _buscandoEndereco = true);

    try {
      // 1. TENTA PHOTON (Para Supermercados, Shoppings, etc)
      String urlPhoton = "https://photon.komoot.io/api/?q=$query&limit=5&lang=pt";
      if (_origemPosicao != null) {
        
        urlPhoton += "&lat=${_origemPosicao!.latitude}&lon=${_origemPosicao!.longitude}";
      }

      final responsePhoton = await http.get(Uri.parse(urlPhoton));
      
      if (responsePhoton.statusCode == 200) {
        final data = json.decode(responsePhoton.body);
        if (data['features'] != null && (data['features'] as List).isNotEmpty) {
          if (mounted) {
            setState(() {
              _sugestoesEndereco = data['features'];
              _mostrarSugestoes = true;
              _buscandoEndereco = false;
            });
          }
          return;
        }
      }

      // 2. SE NÃO ACHOU, TENTA NOMINATIM (Endereços formais)
      String urlNominatim = "https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=5&addressdetails=1&countrycodes=br";
      final responseNom = await http.get(
        Uri.parse(urlNominatim), 
        headers: {'User-Agent': 'app_motorista_br', 'Accept-Language': 'pt-BR'}
      );

      if (responseNom.statusCode == 200) {
        final dataNom = json.decode(responseNom.body);
        if (mounted) {
          setState(() {
            _sugestoesEndereco = dataNom; 
            _mostrarSugestoes = true;
          });
        }
      }

    } catch (e) {
      print("Erro busca: $e");
    } finally {
      if (mounted) setState(() => _buscandoEndereco = false);
    }
  }

  // --- LÓGICA PARA RECUPERAR O NÚMERO DIGITADO ---
  String _preservarNumeroDigitado(String textoNovo) {
    
    String textoAtual = _editandoOrigem ? _origemController.text : _destinoController.text;
    
    
    RegExp regexNumero = RegExp(r'(\d+)$'); 
    Match? match = regexNumero.firstMatch(textoAtual.trim());
    
    if (match != null) {
      String numero = match.group(0)!;
      
      if (!textoNovo.contains(numero)) {
        return "$textoNovo, $numero";
      }
    }
    return textoNovo;
  }

  // --- SELEÇÃO CORRIGIDA ---
  void _selecionarLocalDaLista(dynamic local) {
    double lat = 0;
    double lon = 0;
    String textoBase = "";

    // Lógica Híbrida: Identifica se é Photon ou Nominatim
    if (local['geometry'] != null) {
      
      final coords = local['geometry']['coordinates'];
      lon = coords[0];
      lat = coords[1];
      
      final props = local['properties'];
      String nome = props['name'] ?? "";
      String rua = props['street'] ?? "";
      String cidade = props['city'] ?? props['district'] ?? props['state'] ?? "";
      
      // Prioridade: Nome do Lugar > Rua > Cidade
      if (nome.isNotEmpty) {
        textoBase = nome;
        if (rua.isNotEmpty) textoBase += " - $rua";
      } else if (rua.isNotEmpty) {
        textoBase = rua;
      } else {
        textoBase = cidade;
      }
      
      // Se a API já mandou número, usa ele
      if (props['housenumber'] != null) {
        textoBase += ", ${props['housenumber']}";
      }

    } else {
      
      lat = double.parse(local['lat']);
      lon = double.parse(local['lon']);
      
      final address = local['address'] ?? {};
      
      String nomeLugar = address['shop'] ?? address['amenity'] ?? address['leisure'] ?? address['tourism'] ?? "";
      String rua = address['road'] ?? "";
      
      if (nomeLugar.isNotEmpty) {
         textoBase = "$nomeLugar - $rua";
      } else {
         textoBase = rua.isNotEmpty ? rua : local['display_name'].split(',')[0];
      }
      
      if (address['house_number'] != null) {
        textoBase += ", ${address['house_number']}";
      }
    }

    
    String textoFinal = _preservarNumeroDigitado(textoBase);

    setState(() {
      if (_editandoOrigem) {
        _origemPosicao = LatLng(lat, lon);
        _origemController.text = textoFinal;
      } else {
        _destinoPosicao = LatLng(lat, lon);
        _destinoController.text = textoFinal;
      }
      
      _sugestoesEndereco = [];
      _mostrarSugestoes = false;
      FocusScope.of(context).unfocus();
    });

    _calcularRota();
  }

  void _calcularRota() async {
    if (_origemPosicao == null || _destinoPosicao == null) return;
    setState(() => _calculandoRota = true);

    final url = Uri.parse("http://router.project-osrm.org/route/v1/driving/${_origemPosicao!.longitude},${_origemPosicao!.latitude};${_destinoPosicao!.longitude},${_destinoPosicao!.latitude}?overview=full&geometries=geojson");
    
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] == null || data['routes'].isEmpty) {
           setState(() => _calculandoRota = false);
           return;
        }

        final route = data['routes'][0];
        final geometry = route['geometry']['coordinates'] as List;
        List<LatLng> pontos = geometry.map((p) => LatLng(p[1], p[0])).toList();
        
        double distanciaMetros = double.parse(route['distance'].toString());
        double distanciaKm = distanciaMetros / 1000;
        
        double preco = (distanciaKm * _precoPorKm) + _taxaDeslocamento;
        if (preco < 10.0) preco = 10.0;

        setState(() {
          _rotaPoints = pontos;
          _distanciaKm = distanciaKm;
          _precoEstimado = preco;
          _calculandoRota = false;
        });

        _ajustarZoomMapa();
      }
    } catch (e) {
      setState(() => _calculandoRota = false);
    }
  }

  void _ajustarZoomMapa() {
    if (_origemPosicao != null && _destinoPosicao != null) {
      final bounds = LatLngBounds.fromPoints([_origemPosicao!, _destinoPosicao!]);
      _mapController.fitCamera(CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(80)));
    }
  }

  Future<void> _escolherDataHora() async {
    final DateTime? dataPicked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      locale: const Locale('pt', 'BR'),
      builder: (context, child) {
        return Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: Colors.black)), child: child!);
      },
    );

    if (dataPicked == null) return;
    if (!mounted) return;
    
    final TimeOfDay? timePicked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: Colors.black)), child: Localizations.override(context: context, locale: const Locale('pt', 'BR'), child: child));
      },
    );

    if (timePicked == null) return;

    setState(() {
      _dataAgendamento = DateTime(dataPicked.year, dataPicked.month, dataPicked.day, timePicked.hour, timePicked.minute);
    });

    _solicitarCorrida(agendado: true);
  }

  void _solicitarCorrida({bool agendado = false}) async {
    if (_origemPosicao == null || _destinoPosicao == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Defina origem e destino!")));
      return;
    }

    try {
      int idMotoristaPadrao = 1; 

      Map<String, dynamic> dados = {
        "cliente_nome": widget.nome,
        "cliente_whatsapp": widget.whatsapp,
        "origem_texto": _origemController.text,
        "destino_texto": _destinoController.text,
        "origem_lat": _origemPosicao!.latitude.toString(),
        "origem_long": _origemPosicao!.longitude.toString(),
        "destino_lat": _destinoPosicao!.latitude.toString(),
        "destino_long": _destinoPosicao!.longitude.toString(),
        "distancia_km": double.parse(_distanciaKm.toStringAsFixed(2)), 
        "valor_cobrado": double.parse(_precoEstimado.toStringAsFixed(2)),
        "motorista_id": idMotoristaPadrao,
        "status": "SOLICITADO"
      };

      if (agendado && _dataAgendamento != null) {
        dados["data_agendamento"] = _dataAgendamento!.toIso8601String();
      }

      await _api.dio.post('corridas/solicitar/', data: dados);

      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SucessoScreen(
              agendado: agendado,
              dataHora: agendado && _dataAgendamento != null 
                  ? DateFormat('dd/MM - HH:mm').format(_dataAgendamento!) 
                  : "",
            ),
          ),
        );
        
        widget.onPedidoRealizado();

        setState(() {
           _dataAgendamento = null;
           _destinoPosicao = null;
           _rotaPoints = [];
           _destinoController.clear();
        });
      }
    } on dio_package.DioException catch (e) {
      String erroMsg = "Erro ao solicitar.";
      if (e.response != null) erroMsg = "Erro: ${e.response?.data}";
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erroMsg), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(-23.5505, -46.6333),
              initialZoom: 15,
              onTap: (_, __) {
                FocusScope.of(context).unfocus();
                setState(() => _mostrarSugestoes = false);
              },
            ),
            children: [
              TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.seumotorista.app'),
              if (_rotaPoints.isNotEmpty)
                PolylineLayer(polylines: [Polyline(points: _rotaPoints, color: Colors.black, strokeWidth: 5.0), Polyline(points: _rotaPoints, color: Colors.blue, strokeWidth: 3.0)]),
              MarkerLayer(markers: [
                if (_origemPosicao != null) Marker(point: _origemPosicao!, width: 40, height: 40, child: const Icon(Icons.my_location, color: Colors.blue, size: 30)),
                if (_destinoPosicao != null) Marker(point: _destinoPosicao!, width: 40, height: 40, child: const Icon(Icons.location_on, color: Colors.red, size: 40)),
              ]),
            ],
          ),

          Positioned(
            top: 50, left: 15, right: 15,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: [const BoxShadow(blurRadius: 10, color: Colors.black12)]),
                  child: Column(
                    children: [
                      TextField(
                        controller: _origemController,
                        focusNode: _focusOrigem,
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          hintText: "Origem",
                          prefixIcon: const Icon(Icons.circle, color: Colors.blue, size: 12),
                          suffixIcon: IconButton(icon: const Icon(Icons.my_location, color: Colors.grey), onPressed: _localizarUsuario),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                        ),
                      ),
                      const Divider(height: 1, indent: 40, endIndent: 20),
                      TextField(
                        controller: _destinoController,
                        focusNode: _focusDestino,
                        onChanged: _onSearchChanged,
                        decoration: const InputDecoration(hintText: "Para onde vamos?", prefixIcon: Icon(Icons.square, color: Colors.black, size: 12), border: InputBorder.none, contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 15)),
                      ),
                    ],
                  ),
                ),
                
                if (_buscandoEndereco) const Padding(padding: EdgeInsets.all(8.0), child: LinearProgressIndicator(minHeight: 2)),

                if (_mostrarSugestoes && _sugestoesEndereco.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 5),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: [const BoxShadow(color: Colors.black12, blurRadius: 10)]),
                    constraints: const BoxConstraints(maxHeight: 250),
                    child: ListView.separated(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: _sugestoesEndereco.length,
                      separatorBuilder: (ctx, i) => const Divider(height: 1, indent: 50),
                      itemBuilder: (context, index) {
                        final item = _sugestoesEndereco[index];
                        String titulo = "";
                        String subtitulo = "";

                        // -- Lógica de Exibição do Item --
                        if (item['geometry'] != null) {
                          final props = item['properties'];
                          titulo = props['name'] ?? props['street'] ?? "Local";
                          List<String> partes = [];
                          if (props['city'] != null) partes.add(props['city']);
                          if (props['state'] != null) partes.add(props['state']);
                          subtitulo = partes.join(', ');
                        } else {
                          final address = item['address'] ?? {};
                          titulo = address['road'] ?? item['display_name'].split(',')[0];
                          if (address['house_number'] != null) titulo += ", ${address['house_number']}";
                          subtitulo = address['suburb'] ?? address['city'] ?? "";
                        }

                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.location_on, color: Colors.grey, size: 20),
                          title: Text(titulo, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14)),
                          subtitle: Text(subtitulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 12)),
                          onTap: () => _selecionarLocalDaLista(item),
                        );
                      },
                    ),
                  )
              ],
            ),
          ),

          if (_rotaPoints.isNotEmpty)
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: Container(
                padding: const EdgeInsets.all(25),
                decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(25)), boxShadow: [BoxShadow(blurRadius: 20, color: Colors.black26)]),
                child: SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("Distância Total", style: GoogleFonts.poppins(color: Colors.grey, fontSize: 12)), Text("${_distanciaKm.toStringAsFixed(1)} km", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold))]),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text("Valor Estimado", style: GoogleFonts.poppins(color: Colors.grey, fontSize: 12)), _calculandoRota ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text("R\$ ${_precoEstimado.toStringAsFixed(2)}", style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green[700]))]),
                        ],
                      ),
                      const SizedBox(height: 25),
                      Row(
                        children: [
                          Expanded(
                            flex: 1,
                            child: ElevatedButton(onPressed: _calculandoRota ? null : _escolherDataHora, style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[200], foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 15)), child: Text("AGENDAR", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16))),
                          ),
                          if (_permitirImediata) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 1,
                              child: ElevatedButton(onPressed: _calculandoRota ? null : () => _solicitarCorrida(agendado: false), style: ElevatedButton.styleFrom(backgroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 15)), child: Text("CHAMAR AGORA", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
                            ),
                          ]
                        ],
                      )
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SucessoScreen extends StatelessWidget {
  final bool agendado;
  final String dataHora;

  const SucessoScreen({super.key, required this.agendado, required this.dataHora});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 100),
            const SizedBox(height: 30),
            Text(agendado ? "Agendamento Confirmado!" : "Pedido Enviado!", style: GoogleFonts.poppins(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            const SizedBox(height: 10),
            Text(agendado ? "O motorista reservou sua vaga para:\n$dataHora" : "Aguarde, o motorista já vai aceitar sua corrida.", style: GoogleFonts.poppins(color: Colors.grey, fontSize: 16), textAlign: TextAlign.center),
            const SizedBox(height: 50),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () { Navigator.pop(context); },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
                child: const Text("VOLTAR"),
              ),
            )
          ],
        ),
      ),
    );
  }
}