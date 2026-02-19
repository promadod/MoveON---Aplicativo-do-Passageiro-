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
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_client.dart';

// ============================================================================
// TELA 0: O MAPA E PEDIDO DE CORRIDA (Sem menu duplicado)
// ============================================================================
class MapaScreen extends StatefulWidget {
  final String nome;
  final String whatsapp;
  final VoidCallback onPedidoRealizado;

  const MapaScreen({super.key, required this.nome, required this.whatsapp, required this.onPedidoRealizado});

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends State<MapaScreen> {
  final MapController _mapController = MapController();
  final ApiClient _api = ApiClient();
  
  Timer? _debounce;
  DateTime? _dataAgendamento;
  List<dynamic> _corridasOcupadas = []; 

  double _precoPorKm = 2.0; 
  double _taxaDeslocamento = 0.0;
  bool _permitirImediata = true;
  bool _limite10kmAtivo = false;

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
  String _formaPagamento = "";

  // =========================================================================
  // =========================================================================
  // Cole esta lista no seu mapa_screen.dart
final List<Map<String, String>> _locaisIcara = [
    {
      "nome": "Super Moniari - Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7152194",
      "lon": "-49.3021659"
    },
    {
      "nome": "Giassi Supermercados - Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7141997",
      "lon": "-49.2981691"
    },
    {
      "nome": "Abimar Supermercados",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7165276",
      "lon": "-49.3020843"
    },
    {
      "nome": "Combo Atacadista - Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7039853",
      "lon": "-49.302899"
    },
    {
      "nome": "Mercado Melhor Preço",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7565424",
      "lon": "-49.2730438"
    },
    {
      "nome": "Freitas Supermercado",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6853688",
      "lon": "-49.3258613"
    },
    {
      "nome": "Castagneti Supermercados - Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7211571",
      "lon": "-49.3013267"
    },
    {
      "nome": "Mercado Central",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6988875",
      "lon": "-49.3034685"
    },
    {
      "nome": "Fort Atacadista",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6835238",
      "lon": "-49.3318749"
    },
    {
      "nome": "Mercado Steiner",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7069529",
      "lon": "-49.2882675"
    },
    {
      "nome": "Mercado Trevisol",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7080188",
      "lon": "-49.2882541"
    },
    {
      "nome": "Mercado Casagrande",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7028369",
      "lon": "-49.3184991"
    },
    {
      "nome": "Supermercado Beatriz",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7152589",
      "lon": "-49.3131227"
    },
    {
      "nome": "Central de Distribuição - Bistek Supermercados Ltda.",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7712554",
      "lon": "-49.3028907"
    },
    {
      "nome": "Liri Supermercados",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7025778",
      "lon": "-49.3171053"
    },
    {
      "nome": "Mercado Frango com Cerveja",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.754014",
      "lon": "-49.3003543"
    },
    {
      "nome": "Centro de Distribuição (CD) - Super Moniari",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7111244",
      "lon": "-49.3180885"
    },
    {
      "nome": "Giassi Supermercados - CD (Depósito)",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.733801",
      "lon": "-49.2964906"
    },
    {
      "nome": "MERCADO JARDIM ELIZABETH",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7162631",
      "lon": "-49.2917906"
    },
    {
      "nome": "Posto Olivia Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.705772",
      "lon": "-49.3009225"
    },
    {
      "nome": "Posto San Pietro - Ipiranga",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7161429",
      "lon": "-49.2968629"
    },
    {
      "nome": "Posto Planalto 2 - Içara - SC GNV",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7592009",
      "lon": "-49.2836945"
    },
    {
      "nome": "Posto Tigrão - GNV",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.707499",
      "lon": "-49.2994839"
    },
    {
      "nome": "Comércio de Combustíveis J & J Rosso",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7504668",
      "lon": "-49.2780835"
    },
    {
      "nome": "Posto Serafin",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7166167",
      "lon": "-49.3046371"
    },
    {
      "nome": "Posto Shell",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7516104",
      "lon": "-49.2726833"
    },
    {
      "nome": "Auto Posto Cardoso",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7141692",
      "lon": "-49.2962679"
    },
    {
      "nome": "Posto Ronsani",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7004214",
      "lon": "-49.1886475"
    },
    {
      "nome": "Posto Selinger Ltda",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.728167",
      "lon": "-49.3009985"
    },
    {
      "nome": "Via Mais Rede De Postos | Içara - SC",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7516105",
      "lon": "-49.2726978"
    },
    {
      "nome": "Posto Pessoa III",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7552277",
      "lon": "-49.2789121"
    },
    {
      "nome": "Posto Ipiranga",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7505463",
      "lon": "-49.2782414"
    },
    {
      "nome": "Posto Pessoa II",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.8054489",
      "lon": "-49.2844667"
    },
    {
      "nome": "Posto de Gasolina",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7552373",
      "lon": "-49.278029"
    },
    {
      "nome": "Auto Posto Spillere",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6983766",
      "lon": "-49.3125086"
    },
    {
      "nome": "Rota Litoral Comercio de Combustíveis ltda",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.699479",
      "lon": "-49.3097952"
    },
    {
      "nome": "Drogaria Catarinense",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7164758",
      "lon": "-49.3000882"
    },
    {
      "nome": "Farmacia Farma Vida",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7131113",
      "lon": "-49.3020498"
    },
    {
      "nome": "Super Econômica Farmácias | Farmácia tele-entrega em Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7089121",
      "lon": "-49.2996719"
    },
    {
      "nome": "Farmácia do Trabalhador Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7167077",
      "lon": "-49.3005441"
    },
    {
      "nome": "Drogaria Ultra Popular",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.71659",
      "lon": "-49.3016984"
    },
    {
      "nome": "Farmácia Preço Popular",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7129433",
      "lon": "-49.299283"
    },
    {
      "nome": "Farmácia Super Popular",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7167287",
      "lon": "-49.300665"
    },
    {
      "nome": "Farmagnus Farmácia Remédio Popular",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7128176",
      "lon": "-49.3009046"
    },
    {
      "nome": "Farmácias São João",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7168767",
      "lon": "-49.301952"
    },
    {
      "nome": "Farmácia MasterFarma Santa Barbara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.714334",
      "lon": "-49.2991318"
    },
    {
      "nome": "Farmácia Santuário",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7140851",
      "lon": "-49.2930715"
    },
    {
      "nome": "Farmácia do Trabalhador FCT em Içara | Presidente Vargas",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6807128",
      "lon": "-49.3259712"
    },
    {
      "nome": "Farmacia Içaramed",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7133804",
      "lon": "-49.2992551"
    },
    {
      "nome": "Farmácia E Drogaria Içara Farma",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6987798",
      "lon": "-49.3037072"
    },
    {
      "nome": "Farmácia Santa Bárbara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7520377",
      "lon": "-49.2938179"
    },
    {
      "nome": "Farmácia Municipal",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7145507",
      "lon": "-49.2909514"
    },
    {
      "nome": "Farmácia LeoFarma",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.754221",
      "lon": "-49.2751206"
    },
    {
      "nome": "Mila Farmácia de Manipulação",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7155901",
      "lon": "-49.3001068"
    },
    {
      "nome": "FARMÁCIA POLIFARMA/ LIDER FARMA",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6805588",
      "lon": "-49.3272445"
    },
    {
      "nome": "Farmácia São João",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7144139",
      "lon": "-49.3013332"
    },
    {
      "nome": "Restaurante dos Pampas",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7193779",
      "lon": "-49.298831"
    },
    {
      "nome": "Paiol Mar & Fogo",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.752581",
      "lon": "-49.2998979"
    },
    {
      "nome": "Tio João - Restaurante & Churrascaria",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7521002",
      "lon": "-49.2736372"
    },
    {
      "nome": "CHURRASCARIA O GAUCHÃO",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7598871",
      "lon": "-49.2840921"
    },
    {
      "nome": "Tempero Caseiro Restaurante e Churrascaria",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6986927",
      "lon": "-49.3122625"
    },
    {
      "nome": "Maristela Restaurante Churrascaria",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6970306",
      "lon": "-49.3134273"
    },
    {
      "nome": "Restaurante Cheiro Verde",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7164355",
      "lon": "-49.2998908"
    },
    {
      "nome": "Caffe Au Latte - Café e A La Minuta",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7799265",
      "lon": "-49.3288664"
    },
    {
      "nome": "Francisco's Restaurante",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7499689",
      "lon": "-49.2775705"
    },
    {
      "nome": "Lanchonete e Pastelaria Tigrão",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.714112",
      "lon": "-49.29689"
    },
    {
      "nome": "Do Nono Restaurante & Churrascaria",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7138156",
      "lon": "-49.3006935"
    },
    {
      "nome": "Restaurante Içara (Casarão)",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7144493",
      "lon": "-49.2971157"
    },
    {
      "nome": "Yoshin Sushi Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7097924",
      "lon": "-49.3018545"
    },
    {
      "nome": "Restaurante e Pizzaria Confraria Do Peixe",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.698375",
      "lon": "-49.3125875"
    },
    {
      "nome": "Armazém Restaurante e Pizzaria",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7049738",
      "lon": "-49.301989"
    },
    {
      "nome": "Dinner Restaurante Hambúrgueria",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7122515",
      "lon": "-49.3009179"
    },
    {
      "nome": "Restaurante Garcia",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7439194",
      "lon": "-49.2866294"
    },
    {
      "nome": "Restaurante Santuário SCMJ",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7319332",
      "lon": "-49.3283498"
    },
    {
      "nome": "Don João Gastrobar",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7095877",
      "lon": "-49.3019335"
    },
    {
      "nome": "La Masseria Pizzaria",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7237529",
      "lon": "-49.2964589"
    },
    {
      "nome": "Pizzaria Dom Ruan Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7130885",
      "lon": "-49.2920363"
    },
    {
      "nome": "Floremia Pizzaria | Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7350985",
      "lon": "-49.3258733"
    },
    {
      "nome": "Dida's Pizzas",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.709035",
      "lon": "-49.3019922"
    },
    {
      "nome": "PIZZARIA CREPALDI",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7005637",
      "lon": "-49.3036544"
    },
    {
      "nome": "Pizza Dom Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.710472",
      "lon": "-49.3006416"
    },
    {
      "nome": "Quero Pizza - Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6974877",
      "lon": "-49.3035294"
    },
    {
      "nome": "Dugas Delivery Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.713999",
      "lon": "-49.2884539"
    },
    {
      "nome": "Pizzaria Nona Emilia",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6848573",
      "lon": "-49.3196254"
    },
    {
      "nome": "Pizza rápida",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7097848",
      "lon": "-49.302317"
    },
    {
      "nome": "Buga Pizzas e Lanches",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.698742",
      "lon": "-49.3117852"
    },
    {
      "nome": "Via-Pian Lancheria",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7113665",
      "lon": "-49.3016718"
    },
    {
      "nome": "Montibeller Pizza",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.758401",
      "lon": "-49.3032119"
    },
    {
      "nome": "Cantinho da Massa Restaurante & Pizzaria",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6803899",
      "lon": "-49.3541085"
    },
    {
      "nome": "Pizzaria e Lanchonete Nostri Amici",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.719219",
      "lon": "-49.3019083"
    },
    {
      "nome": "Pizzello Pizzas",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6960712",
      "lon": "-49.306928"
    },
    {
      "nome": "SUPER PIZZA PREMIUM",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7594435",
      "lon": "-49.2727032"
    },
    {
      "nome": "D' Trento Pizzas e Massas",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.67788",
      "lon": "-49.3491391"
    },
    {
      "nome": "Rincao",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.8122052",
      "lon": "-49.2011867"
    },
    {
      "nome": "Deck praia",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.8328751",
      "lon": "-49.228351"
    },
    {
      "nome": "Balneário rincão",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.8405939",
      "lon": "-49.2391557"
    },
    {
      "nome": "Plataforma de Pesca - Praia do Rincão",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.8244411",
      "lon": "-49.2164352"
    },
    {
      "nome": "Lagoa dos Esteves",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.8498202",
      "lon": "-49.2832321"
    },
    {
      "nome": "Praia de Barra Velha",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.8770122",
      "lon": "-49.2898139"
    },
    {
      "nome": "Praia do rincao",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.8229081",
      "lon": "-49.2150435"
    },
    {
      "nome": "Praia",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.8414445",
      "lon": "-49.2426301"
    },
    {
      "nome": "NG86 Store",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7546078",
      "lon": "-49.2777667"
    },
    {
      "nome": "Mirante da Praia",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7960262",
      "lon": "-49.2487144"
    },
    {
      "nome": "Peixaria Rota da Praia",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7203559",
      "lon": "-49.2966562"
    },
    {
      "nome": "CVC Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7137842",
      "lon": "-49.3002412"
    },
    {
      "nome": "Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7166667",
      "lon": "-49.3018105"
    },
    {
      "nome": "Boa Vista",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.798225",
      "lon": "-49.2930602"
    },
    {
      "nome": "Pres. Vargas",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.688056",
      "lon": "-49.3171053"
    },
    {
      "nome": "Jaqueline",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7140806",
      "lon": "-49.2854104"
    },
    {
      "nome": "Vila Nova",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7586092",
      "lon": "-49.2714702"
    },
    {
      "nome": "Aurora",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7466193",
      "lon": "-49.291748"
    },
    {
      "nome": "Içara, Santa Catarina",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.71371",
      "lon": "-49.3091694"
    },
    {
      "nome": "Parque Municipal de Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7180067",
      "lon": "-49.3011817"
    },
    {
      "nome": "Parque ecológico jardim Elizabeth",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.718794",
      "lon": "-49.2926653"
    },
    {
      "nome": "Parque Municipal Walmor Paulo de Luca",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7352876",
      "lon": "-49.3228734"
    },
    {
      "nome": "Aquático Parque Verde",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.8363879",
      "lon": "-49.2772496"
    },
    {
      "nome": "Horto Municipal de Içara Arnaldo Lodetti",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7321337",
      "lon": "-49.3228713"
    },
    {
      "nome": "PARK DAY",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7343283",
      "lon": "-49.3230601"
    },
    {
      "nome": "Praça da Juventude Fernando Pacheco",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7114934",
      "lon": "-49.2974223"
    },
    {
      "nome": "Parque ecológico",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7070052",
      "lon": "-49.3079254"
    },
    {
      "nome": "Camping Parque Verde",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.8368173",
      "lon": "-49.2763811"
    },
    {
      "nome": "Praça Presidente João Goulart",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.718941",
      "lon": "-49.2993826"
    },
    {
      "nome": "Parque das Nações",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6827496",
      "lon": "-49.3500408"
    },
    {
      "nome": "Praça Ecológica Luiz castagnetti",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.706969",
      "lon": "-49.3078805"
    },
    {
      "nome": "Parque Amigos Do JM Produções",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7508525",
      "lon": "-49.2089985"
    },
    {
      "nome": "Parque Cincinato Naspolini",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6814551",
      "lon": "-49.3507209"
    },
    {
      "nome": "Complexo Esportivo João Ramos Roussenq",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7214341",
      "lon": "-49.3023472"
    },
    {
      "nome": "Sítio Sr. Taurino",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7260093",
      "lon": "-49.2971121"
    },
    {
      "nome": "Praça Fridolino Schueroff",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6830215",
      "lon": "-49.3219642"
    },
    {
      "nome": "Praça da Igreja Matriz",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7141976",
      "lon": "-49.299775"
    },
    {
      "nome": "Parque dos Açores",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7875205",
      "lon": "-49.2629283"
    },
    {
      "nome": "Praça das Estações",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7281885",
      "lon": "-49.3178774"
    },
    {
      "nome": "Nações Shopping",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6851929",
      "lon": "-49.3331891"
    },
    {
      "nome": "Criciúma Shopping Center",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6819116",
      "lon": "-49.3489462"
    },
    {
      "nome": "Shopping",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6836902",
      "lon": "-49.3324525"
    },
    {
      "nome": "KM Moda Intima I Sexy Shop e Lingerie Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7153358",
      "lon": "-49.3020768"
    },
    {
      "nome": "Shopping Della",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6786037",
      "lon": "-49.3699973"
    },
    {
      "nome": "Havan Criciúma Shopping - Tudo num só lugar",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.682041",
      "lon": "-49.3490087"
    },
    {
      "nome": "Magazine Luiza",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7147685",
      "lon": "-49.299058"
    },
    {
      "nome": "Sant'is Store - Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7164902",
      "lon": "-49.2985914"
    },
    {
      "nome": "Total Storm Shop",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7122864",
      "lon": "-49.3019456"
    },
    {
      "nome": "Mar Aberto Surf Shop",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7121958",
      "lon": "-49.2993089"
    },
    {
      "nome": "New Sunshine Lan House",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7138569",
      "lon": "-49.2988192"
    },
    {
      "nome": "Loja Hiper 1,99 Nacionais e Importados Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7166697",
      "lon": "-49.2995409"
    },
    {
      "nome": "O Boticário",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7135207",
      "lon": "-49.299357"
    },
    {
      "nome": "Pontão das Fábricas | Loja de Departamento em Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.721645",
      "lon": "-49.2960735"
    },
    {
      "nome": "Center Shopping Araranguá",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.940486",
      "lon": "-49.491514"
    },
    {
      "nome": "Loja Koerich - Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.714441",
      "lon": "-49.2986953"
    },
    {
      "nome": "Hard Shop Informática",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7076988",
      "lon": "-49.3054228"
    },
    {
      "nome": "Centro Comercial Antônio Fortulino",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6917742",
      "lon": "-49.3444463"
    },
    {
      "nome": "Benincá Praça Comercial",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6975255",
      "lon": "-49.3142409"
    },
    {
      "nome": "eShop Importados",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.714305",
      "lon": "-49.2959572"
    },
    {
      "nome": "Arte do Saber - Centro Educacional",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7171008",
      "lon": "-49.3046258"
    },
    {
      "nome": "Colégio Cristo Rei",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.713967",
      "lon": "-49.3064262"
    },
    {
      "nome": "EEB Antonio Colonetti",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.716461",
      "lon": "-49.2864289"
    },
    {
      "nome": "Escola de Educação Básica Professora Maria Gloria e Silva",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7537642",
      "lon": "-49.2971801"
    },
    {
      "nome": "EMEF Quintino Rizzieri",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7133731",
      "lon": "-49.2898788"
    },
    {
      "nome": "Eeb Antonio G Sobrinho",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7581858",
      "lon": "-49.2725872"
    },
    {
      "nome": "Escola de Educação Básica Quintino Folharini Dajori",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6850958",
      "lon": "-49.3199447"
    },
    {
      "nome": "E.M.E.F. Alaíde Tabalipa",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6965197",
      "lon": "-49.1856693"
    },
    {
      "nome": "Escola Munipal Ângelo Zanelatto",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7263971",
      "lon": "-49.3009393"
    },
    {
      "nome": "Escola Basica Municipal Maria Arlete Bitencourt Lodetti",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7074881",
      "lon": "-49.3059146"
    },
    {
      "nome": "EEF Augusta Scotti Bacis",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.716812",
      "lon": "-49.3148005"
    },
    {
      "nome": "Eeb Ignacio Stakowski",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.68072",
      "lon": "-49.325426"
    },
    {
      "nome": "EMEF José Fernandes Silveira",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7837733",
      "lon": "-49.2657053"
    },
    {
      "nome": "Escola Vem Ser Educação Infantil",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7125434",
      "lon": "-49.2973336"
    },
    {
      "nome": "Eef Dimer Pizzetti",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6970289",
      "lon": "-49.3182116"
    },
    {
      "nome": "Escola Municipal de Ensino Fundamental Paulo Rizzieri",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.8051719",
      "lon": "-49.2858924"
    },
    {
      "nome": "C.E.I APRENDENDO BRINCANDO",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6894022",
      "lon": "-49.3179522"
    },
    {
      "nome": "EMEF Lúcia de Lucca",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7074884",
      "lon": "-49.2966708"
    },
    {
      "nome": "Escola Municipal Tranquilo Pizzetti",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6970912",
      "lon": "-49.3021452"
    },
    {
      "nome": "CEI BALÃO MÁGICO",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.704762",
      "lon": "-49.296753"
    },
    {
      "nome": "Padaria Juli Pany",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7166243",
      "lon": "-49.3042957"
    },
    {
      "nome": "Padaria San Donato",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7089714",
      "lon": "-49.2996754"
    },
    {
      "nome": "Kamily Padaria e Confeitaria",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7592855",
      "lon": "-49.2891414"
    },
    {
      "nome": "Wagner Pães e Doces.",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6807433",
      "lon": "-49.325739"
    },
    {
      "nome": "Padaria Vitória",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7117855",
      "lon": "-49.3021226"
    },
    {
      "nome": "Mania Pães e Doces",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7114802",
      "lon": "-49.3059212"
    },
    {
      "nome": "Padaria e Confeitaria Café Com Pão Ltda",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7140871",
      "lon": "-49.292725"
    },
    {
      "nome": "Max Pães",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7347382",
      "lon": "-49.3043307"
    },
    {
      "nome": "Wagner Pães e Doces - Encomenda Tortas E Salgados",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7590779",
      "lon": "-49.2710769"
    },
    {
      "nome": "Quitudes Pães e Doces",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6857291",
      "lon": "-49.3194911"
    },
    {
      "nome": "Nete PADARIA E COZINHA INDUSTRIAL",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7628563",
      "lon": "-49.3057054"
    },
    {
      "nome": "Padaria gabriel",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7009928",
      "lon": "-49.3035059"
    },
    {
      "nome": "Novak Restaurante e Padaria",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6772519",
      "lon": "-49.3058998"
    },
    {
      "nome": "Bellopan Panificadora",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7527625",
      "lon": "-49.2929383"
    },
    {
      "nome": "Padaria Simone",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7537555",
      "lon": "-49.298631"
    },
    {
      "nome": "Casa Magaldi",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7595516",
      "lon": "-49.2706835"
    },
    {
      "nome": "Padaria e Confeitaria Margotti",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7104301",
      "lon": "-49.3103025"
    },
    {
      "nome": "Fabiano Confeitaria",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7521939",
      "lon": "-49.2934102"
    },
    {
      "nome": "Casano Padaria Cafeteria e Restaurante Pizzaria - Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.701937",
      "lon": "-49.3072427"
    },
    {
      "nome": "Terminal Rodoviário de Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7126",
      "lon": "-49.3031611"
    },
    {
      "nome": "Rodoviária de Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7126567",
      "lon": "-49.3030833"
    },
    {
      "nome": "Prime Clínica Médica",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7167279",
      "lon": "-49.3006096"
    },
    {
      "nome": "Cliniçara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7170408",
      "lon": "-49.2988624"
    },
    {
      "nome": "Clínica Vital",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7101799",
      "lon": "-49.3018484"
    },
    {
      "nome": "Luma Clínica Médica",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7146719",
      "lon": "-49.2989682"
    },
    {
      "nome": "Cliniimagem Içara - Diagnóstico por Imagem",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7167446",
      "lon": "-49.299711"
    },
    {
      "nome": "CEDIC - Centro de Diagnóstico por Imagem Catarinense",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7169042",
      "lon": "-49.3008017"
    },
    {
      "nome": "Convsul Centro Médico Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7085169",
      "lon": "-49.3020283"
    },
    {
      "nome": "Dr Ranieri Moreira",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7169043",
      "lon": "-49.3008018"
    },
    {
      "nome": "Clínica Med Sul - Excelência em Medicina",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7152941",
      "lon": "-49.3049387"
    },
    {
      "nome": "CLÍNICA MÉDICA DE TRÂNSITO IÇARA LTDA - DETRAN",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.6975871",
      "lon": "-49.3138515"
    },
    {
      "nome": "Clinica União",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7165757",
      "lon": "-49.2969072"
    },
    {
      "nome": "Centro de Especialidades Médicas e Diagnóstico de Içara",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7148912",
      "lon": "-49.2909172"
    },
    {
      "nome": "Larissa Honorato Votri",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7169759",
      "lon": "-49.2988177"
    },
    {
      "nome": "Clínica Visuallis",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7120755",
      "lon": "-49.2993385"
    },
    {
      "nome": "Clínica Infantil Dr. Osmar",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7165693",
      "lon": "-49.3016926"
    },
    {
      "nome": "Laboratório Içara e Toxicologia",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7168518",
      "lon": "-49.303199"
    },
    {
      "nome": "Clínica Felicittá",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7170758",
      "lon": "-49.3007548"
    },
    {
      "nome": "Clínica Casagrande",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7128373",
      "lon": "-49.295639"
    },
    {
      "nome": "OdontomedSC Clinica Odontológica",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7162114",
      "lon": "-49.2989595"
    },
    {
      "nome": "IDC CLÍNICA DE QUIROPRAXIA",
      "rua": "Içara",
      "bairro": "Centro/Região",
      "lat": "-28.7149142",
      "lon": "-49.3016321"
    }
  ];
  // =========================================================================

  @override
  void initState() {
    super.initState();
    _buscarConfiguracoes();
    _localizarUsuario(); 
    _carregarHorariosOcupados(); 
    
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

  Future<void> _carregarHorariosOcupados() async {
    try {
      final response = await _api.dio.get('corridas/');
      final corridas = response.data as List;
      if (mounted) {
        setState(() {
          _corridasOcupadas = corridas.where((c) => 
            c['data_agendamento'] != null && 
            (c['status'] == 'SOLICITADO' || c['status'] == 'ACEITO')
          ).toList();
        });
      }
    } catch (e) {
      print("Erro ao carregar agenda ocupada: $e");
    }
  }

  Future<void> _buscarConfiguracoes() async {
    try {
      final resPreco = await _api.dio.get('corridas/gerenciar_preco/');
      final resStatus = await _api.dio.get('corridas/status_imediato/');
      final resLimite = await _api.dio.get('corridas/limite_km/');

      if (mounted) {
        setState(() {
          _precoPorKm = double.parse(resPreco.data['valor'].toString());
          _taxaDeslocamento = resPreco.data['taxa'] != null ? double.parse(resPreco.data['taxa'].toString()) : 0.0;
          _permitirImediata = resStatus.data['ativo'];
          _limite10kmAtivo = resLimite.data['ativo'] ?? false;
        });
      }
    } catch (e) {}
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
      } catch (e) {}

      setState(() {
        _origemPosicao = LatLng(pos.latitude, pos.longitude);
        _origemController.text = nomeRua;
        if (_destinoPosicao != null) _calcularRota();
      });
      _mapController.move(_origemPosicao!, 15);
    } catch (e) {
      if (mounted) {
        setState(() {
          _origemPosicao = const LatLng(-28.7135, -49.3015);
          _origemController.text = "Minha Localização (SC)";
        });
        _mapController.move(_origemPosicao!, 15);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Ative o GPS. Usando local padrão (SC).")));
      }
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), () {
      _buscarEndereco(query);
    });
  }
  
  // =========================================================================
  // NOVA FUNÇÃO DE BUSCA HÍBRIDA (Busca na sua lista VIP + Internet)
  // =========================================================================
  void _buscarEndereco(String query) async {
    if (query.length < 3) return;
    setState(() => _buscandoEndereco = true);

    List<dynamic> resultadosHibridos = [];

    // 1. BUSCA NA LISTA VIP LOCAL (Extremamente rápido)
    String qNormalizado = query.toLowerCase();
    
    var locaisEncontrados = _locaisIcara.where((local) {
      return local['nome']!.toLowerCase().contains(qNormalizado) ||
             local['rua']!.toLowerCase().contains(qNormalizado);
    }).toList();

    // Transforma a sua lista no formato que o mapa já entende
    for (var local in locaisEncontrados) {
      resultadosHibridos.add({
        "display_name": "${local['nome']}, ${local['rua']}, ${local['bairro']}",
        "lat": local['lat'],
        "lon": local['lon'],
        "address": {
          "road": "⭐ ${local['nome']}", 
          "suburb": "${local['rua']} - ${local['bairro']}",
          "city": "Içara",
          "state": "SC"
        }
      });
    }

    // 2. BUSCA NA INTERNET (Ruas e Numerações)
    String queryBusca = query;
    if (!query.toLowerCase().contains("sc") && !query.toLowerCase().contains("santa catarina")) {
      queryBusca = "$query, Içara, Santa Catarina"; 
    }

    try {
      String queryEncodada = Uri.encodeComponent(queryBusca);
      String urlPhoton = "https://photon.komoot.io/api/?q=$queryEncodada&limit=5&lang=pt";
      if (_origemPosicao != null) {
        urlPhoton += "&lat=${_origemPosicao!.latitude}&lon=${_origemPosicao!.longitude}";
      }

      final responsePhoton = await http.get(Uri.parse(urlPhoton));
      if (responsePhoton.statusCode == 200) {
        final data = json.decode(responsePhoton.body);
        if (data['features'] != null && (data['features'] as List).isNotEmpty) {
           resultadosHibridos.addAll(data['features']);
        }
      } else {
        // Fallback pro Nominatim
        String urlNominatim = "https://nominatim.openstreetmap.org/search?q=$queryBusca&format=json&limit=5&addressdetails=1&countrycodes=br";
        final responseNom = await http.get(Uri.parse(urlNominatim), headers: {'User-Agent': 'app_motorista_br', 'Accept-Language': 'pt-BR'});
        if (responseNom.statusCode == 200) {
          final dataNom = json.decode(responseNom.body);
          resultadosHibridos.addAll(dataNom);
        }
      }
    } catch (e) {
      print("Erro busca internet: $e");
    } finally {
      // Exibe os locais + resultados da internet
      if (mounted) {
        setState(() {
          _sugestoesEndereco = resultadosHibridos;
          _mostrarSugestoes = true;
          _buscandoEndereco = false;
        });
      }
    }
  }

  String _preservarNumeroDigitado(String textoNovo) {
    String textoAtual = _editandoOrigem ? _origemController.text : _destinoController.text;
    RegExp regexNumero = RegExp(r'(\d+)$'); 
    Match? match = regexNumero.firstMatch(textoAtual.trim());
    if (match != null) {
      String numero = match.group(0)!;
      if (!textoNovo.contains(numero)) return "$textoNovo, $numero";
    }
    return textoNovo;
  }

  void _selecionarLocalDaLista(dynamic local) {
    double lat = 0; double lon = 0; String textoBase = "";

    if (local['geometry'] != null) {
      final coords = local['geometry']['coordinates'];
      lon = coords[0]; lat = coords[1];
      final props = local['properties'];
      String nome = props['name'] ?? "";
      String rua = props['street'] ?? "";
      String cidade = props['city'] ?? props['district'] ?? props['state'] ?? "";
      
      if (nome.isNotEmpty) {
        textoBase = nome; if (rua.isNotEmpty) textoBase += " - $rua";
      } else if (rua.isNotEmpty) {
        textoBase = rua;
      } else {
        textoBase = cidade;
      }
      if (props['housenumber'] != null) textoBase += ", ${props['housenumber']}";
    } else {
      lat = double.parse(local['lat']); lon = double.parse(local['lon']);
      final address = local['address'] ?? {};
      String nomeLugar = address['shop'] ?? address['amenity'] ?? address['leisure'] ?? address['tourism'] ?? "";
      String rua = address['road'] ?? "";
      
      if (nomeLugar.isNotEmpty) {
         textoBase = "$nomeLugar - $rua";
      } else {
         textoBase = rua.isNotEmpty ? rua : local['display_name'].split(',')[0];
      }
      if (address['house_number'] != null) textoBase += ", ${address['house_number']}";
    }
    
    String textoFinal = _preservarNumeroDigitado(textoBase);

    setState(() {
      if (_editandoOrigem) { _origemPosicao = LatLng(lat, lon); _origemController.text = textoFinal; } 
      else { _destinoPosicao = LatLng(lat, lon); _destinoController.text = textoFinal; }
      _sugestoesEndereco = []; _mostrarSugestoes = false; FocusScope.of(context).unfocus();
    });

    _calcularRota();
  }

  void _calcularRota() async {
    if (_origemPosicao == null || _destinoPosicao == null) return;
    setState(() => _calculandoRota = true);
    _formaPagamento = "";

    final url = Uri.parse("https://routing.openstreetmap.de/routed-car/route/v1/driving/${_origemPosicao!.longitude},${_origemPosicao!.latitude};${_destinoPosicao!.longitude},${_destinoPosicao!.latitude}?overview=full&geometries=geojson");
    
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] == null || data['routes'].isEmpty) {
           setState(() => _calculandoRota = false); return;
        }

        final route = data['routes'][0];
        List<LatLng> pontos = (route['geometry']['coordinates'] as List).map((p) => LatLng(p[1], p[0])).toList();
        double distanciaKm = double.parse(route['distance'].toString()) / 1000;
        if (_limite10kmAtivo && distanciaKm > 10.0) {
          setState(() {
            _calculandoRota = false;
            _destinoPosicao = null; 
            _destinoController.clear(); 
            _rotaPoints = []; 
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("O motorista só trabalha em corridas até 10 km"),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 4),
            )
          );
          return;
        }
        double preco = (distanciaKm * _precoPorKm) + _taxaDeslocamento;
        if (preco < 10.0) preco = 10.0;

        setState(() {
          _rotaPoints = pontos; _distanciaKm = distanciaKm; _precoEstimado = preco; _calculandoRota = false;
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

  // 1. Função que busca a agenda (Futuramente puxará da API)
  // Função que busca a agenda REAAAAAL do servidor
  Future<Map<String, dynamic>> _buscarAgendaMotorista() async {
    try {
      final response = await _api.dio.get('corridas/gerenciar_agenda/');
      return Map<String, dynamic>.from(response.data);
    } catch (e) {
      print("Erro ao buscar agenda: $e");
      // Prevenção de erro: Se o servidor falhar, devolve vazio para não quebrar a tela
      return {}; 
    }
  }

  // 2. A função de escolher data e hora atualizada
  Future<void> _escolherDataHora() async {
    final DateTime? dataEscolhida = await showDatePicker(
      context: context, initialDate: DateTime.now(), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 30)),
      locale: const Locale('pt', 'BR'), builder: (context, child) => Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: Colors.black)), child: child!),
    );

    if (dataEscolhida == null || !mounted) return;

    // A) Puxa a agenda e descobre qual dia da semana o cliente clicou
    Map<String, dynamic> agendaMotorista = await _buscarAgendaMotorista();
    List<String> diasSemana = ['Segunda-feira', 'Terça-feira', 'Quarta-feira', 'Quinta-feira', 'Sexta-feira', 'Sábado', 'Domingo'];
    String diaNome = diasSemana[dataEscolhida.weekday - 1]; 

    // B) Regra de Negócio: O motorista atende neste dia?
    if (agendaMotorista[diaNome] == null || agendaMotorista[diaNome]['aberto'] == false) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("O motorista não atende na $diaNome."), backgroundColor: Colors.red)
      );
      return; // Trava aqui e não abre os horários
    }

    // C) Pega os limites de horário (Ex: 08:00 até 18:00)
    String horaInicioStr = agendaMotorista[diaNome]['inicio'];
    String horaFimStr = agendaMotorista[diaNome]['fim'];

    int inicioHour = int.parse(horaInicioStr.split(":")[0]);
    int inicioMin = int.parse(horaInicioStr.split(":")[1]);
    int fimHour = int.parse(horaFimStr.split(":")[0]);
    int fimMin = int.parse(horaFimStr.split(":")[1]);

    // D) Gera os botões EXATAMENTE dentro do limite do motorista
    List<TimeOfDay> horariosDisponiveis = [];
    int currentHour = inicioHour;
    int currentMin = inicioMin;

    while (currentHour < fimHour || (currentHour == fimHour && currentMin <= fimMin)) {
      horariosDisponiveis.add(TimeOfDay(hour: currentHour, minute: currentMin));
      currentMin += 20; // Pula de 30 em 30 minutos
      if (currentMin >= 60) {
        currentHour += 1;
        currentMin -= 60;
      }
    }

    TimeOfDay? horarioEscolhido = await showModalBottomSheet<TimeOfDay>(
      context: context, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (BuildContext ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("Selecione um Horário", style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              Text("Horários com círculo vermelho estão ocupados.", style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 20),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 2.2, crossAxisSpacing: 10, mainAxisSpacing: 10),
                  itemCount: horariosDisponiveis.length, // Agora usa a lista filtrada!
                  itemBuilder: (context, index) {
                    final time = horariosDisponiveis[index];
                    bool ocupado = false;

                    for (var corrida in _corridasOcupadas) {
                      String dataStr = corrida['data_agendamento'].toString();
                      if (!dataStr.endsWith('Z')) dataStr += 'Z';
                      DateTime dateAgendada = DateTime.parse(dataStr).toLocal();
                      if (dateAgendada.year == dataEscolhida.year && dateAgendada.month == dataEscolhida.month && dateAgendada.day == dataEscolhida.day && dateAgendada.hour == time.hour && dateAgendada.minute == time.minute) {
                        ocupado = true; break;
                      }
                    }

                    // A SUA REGRA QUE BLOQUEIA HORÁRIOS QUE JÁ PASSARAM NO DIA DE HOJE
                    bool passou = dataEscolhida.day == DateTime.now().day && (time.hour < DateTime.now().hour || (time.hour == DateTime.now().hour && time.minute <= DateTime.now().minute));
                    bool desabilitado = ocupado || passou;

                    return InkWell(
                      onTap: desabilitado ? null : () => Navigator.pop(ctx, time),
                      child: Container(
                        decoration: BoxDecoration(color: desabilitado ? Colors.grey[200] : Colors.white, border: Border.all(color: desabilitado ? Colors.transparent : Colors.black), borderRadius: BorderRadius.circular(10)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (ocupado) Container(margin: const EdgeInsets.only(right: 6), width: 10, height: 10, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)),
                            Text("${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}", style: TextStyle(color: desabilitado ? Colors.grey : Colors.black, fontWeight: FontWeight.bold, decoration: ocupado ? TextDecoration.lineThrough : null)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );

    if (horarioEscolhido == null) return;
    setState(() => _dataAgendamento = DateTime(dataEscolhida.year, dataEscolhida.month, dataEscolhida.day, horarioEscolhido.hour, horarioEscolhido.minute));
    _solicitarCorrida(agendado: true);
  }

  void _solicitarCorrida({bool agendado = false}) async {
    if (_origemPosicao == null || _destinoPosicao == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Defina origem e destino!")));
      return;
    }

    try {
      int idMotoristaPadrao = 1; 

      // MÁGICA: Anexa a forma de pagamento no nome do destino para o motorista ver!
      String destinoFinal = "${_destinoController.text} (Pagamento: $_formaPagamento)";

      Map<String, dynamic> dados = {
        "cliente_nome": widget.nome, "cliente_whatsapp": widget.whatsapp,
        "origem_texto": _origemController.text, 
        "destino_texto": destinoFinal, // <--- Enviando com a forma de pagamento
        "origem_lat": _origemPosicao!.latitude.toString(), "origem_long": _origemPosicao!.longitude.toString(),
        "destino_lat": _destinoPosicao!.latitude.toString(), "destino_long": _destinoPosicao!.longitude.toString(),
        "distancia_km": double.parse(_distanciaKm.toStringAsFixed(2)), 
        "valor_cobrado": double.parse(_precoEstimado.toStringAsFixed(2)),
        "motorista_id": idMotoristaPadrao, "status": "SOLICITADO"
      };

      if (agendado && _dataAgendamento != null) {
        dados["data_agendamento"] = _dataAgendamento!.toUtc().toIso8601String();
      }

      await _api.dio.post('corridas/solicitar/', data: dados);

      if (mounted) {
        widget.onPedidoRealizado();
        await Navigator.push(context, MaterialPageRoute(builder: (_) => SucessoScreen(agendado: agendado, dataHora: agendado && _dataAgendamento != null ? DateFormat('dd/MM - HH:mm').format(_dataAgendamento!) : "")));
        
        _carregarHorariosOcupados(); 
        setState(() { 
          _dataAgendamento = null; 
          _destinoPosicao = null; 
          _rotaPoints = []; 
          _destinoController.clear(); 
          _formaPagamento = "";
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Erro ao solicitar."), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Retorna DIRETAMENTE o Stack, removendo o Menu Duplicado
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: const LatLng(-27.5954, -48.5480),
            initialZoom: 15,
            onTap: (_, __) { FocusScope.of(context).unfocus(); setState(() => _mostrarSugestoes = false); },
          ),
          children: [
            TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.seumotorista.app'),
            if (_rotaPoints.isNotEmpty) PolylineLayer(polylines: [Polyline(points: _rotaPoints, color: Colors.black, strokeWidth: 5.0), Polyline(points: _rotaPoints, color: Colors.blue, strokeWidth: 3.0)]),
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
                    TextField(controller: _origemController, focusNode: _focusOrigem, onChanged: _onSearchChanged, decoration: InputDecoration(hintText: "Origem", prefixIcon: const Icon(Icons.circle, color: Colors.blue, size: 12), suffixIcon: IconButton(icon: const Icon(Icons.my_location, color: Colors.grey), onPressed: _localizarUsuario), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15))),
                    const Divider(height: 1, indent: 40, endIndent: 20),
                    TextField(controller: _destinoController, focusNode: _focusDestino, onChanged: _onSearchChanged, decoration: const InputDecoration(hintText: "Para onde vamos?", prefixIcon: Icon(Icons.square, color: Colors.black, size: 12), border: InputBorder.none, contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 15))),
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
                    padding: EdgeInsets.zero, shrinkWrap: true, itemCount: _sugestoesEndereco.length,
                    separatorBuilder: (ctx, i) => const Divider(height: 1, indent: 50),
                    itemBuilder: (context, index) {
                      final item = _sugestoesEndereco[index];
                      String titulo = ""; String subtitulo = "";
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

                      return ListTile(dense: true, leading: const Icon(Icons.location_on, color: Colors.grey, size: 20), title: Text(titulo, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14)), subtitle: Text(subtitulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 12)), onTap: () => _selecionarLocalDaLista(item));
                    },
                  ),
                )
            ],
          ),
        ),

        // =========================================================
        // CARD INFERIOR (COM DISTÂNCIA, PREÇO E OPÇÕES DE PAGAMENTO)
        // =========================================================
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
                    
                    // --- NOVA SEÇÃO DE PAGAMENTO ---
                    if (!_calculandoRota) ...[
                      const SizedBox(height: 20),
                      Text("Como deseja pagar?", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => setState(() => _formaPagamento = "Pix"),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: _formaPagamento == "Pix" ? Colors.green[50] : Colors.grey[100],
                                  border: Border.all(color: _formaPagamento == "Pix" ? Colors.green : Colors.transparent, width: 2),
                                  borderRadius: BorderRadius.circular(10)
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.pix, size: 18, color: _formaPagamento == "Pix" ? Colors.green : Colors.grey),
                                    const SizedBox(width: 8),
                                    Text("Pix", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: _formaPagamento == "Pix" ? Colors.green : Colors.grey)),
                                  ]
                                )
                              )
                            )
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: InkWell(
                              onTap: () => setState(() => _formaPagamento = "Dinheiro"),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: _formaPagamento == "Dinheiro" ? Colors.grey[300] : Colors.grey[100],
                                  border: Border.all(color: _formaPagamento == "Dinheiro" ? Colors.black : Colors.transparent, width: 2),
                                  borderRadius: BorderRadius.circular(10)
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.money, size: 18, color: _formaPagamento == "Dinheiro" ? Colors.black : Colors.grey),
                                    const SizedBox(width: 8),
                                    Text("Dinheiro", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: _formaPagamento == "Dinheiro" ? Colors.black : Colors.grey)),
                                  ]
                                )
                              )
                            )
                          ),
                        ]
                      ),
                    ],

                    const SizedBox(height: 20),
                    
                    // --- BOTÕES AGENDAR / CHAMAR (SÓ APARECEM SE A FORMA DE PAGAMENTO FOR ESCOLHIDA) ---
                    if (_formaPagamento.isNotEmpty && !_calculandoRota)
                      Row(
                        children: [
                          Expanded(flex: 1, child: ElevatedButton(onPressed: _escolherDataHora, style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[200], foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 15)), child: Text("AGENDAR", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)))),
                          if (_permitirImediata) ...[
                            const SizedBox(width: 10),
                            Expanded(flex: 1, child: ElevatedButton(onPressed: () => _solicitarCorrida(agendado: false), style: ElevatedButton.styleFrom(backgroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 15)), child: Text("CHAMAR", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)))),
                          ]
                        ],
                      )
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ============================================================================
// TELA 1: MINHAS CORRIDAS / HISTÓRICO
// ============================================================================
class MinhasCorridasTab extends StatelessWidget {
  const MinhasCorridasTab({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Histórico", style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white)), backgroundColor: Colors.black, centerTitle: true),
      body: Center(child: Text("Histórico em breve.", style: GoogleFonts.poppins(color: Colors.grey))),
    );
  }
}

// ============================================================================
// TELA 2: NEGOCIAR E CHAMAR ZAP DO MOTORISTA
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

// ============================================================================
// TELA 3: MENU DO CLIENTE
// ============================================================================
class MenuClienteTab extends StatelessWidget {
  final String whatsapp;
  const MenuClienteTab({super.key, required this.whatsapp});

  void _sair(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    // Apenas volta para a primeira tela caso o usuário queira deslogar do app
    Navigator.of(context).popUntil((route) => route.isFirst);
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
            title: Text("Negociar / Falar com Motorista", style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
            subtitle: const Text("Dúvidas, valores ou pacotes"),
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
// TELA 4: LISTA DE AGENDAMENTOS (AGORA COM WHATSAPP)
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
    // Puxando diretamente da API (ou cache se disponível no futuro)
    try {
      final res = await _api.dio.get('motoristas/1/');
      String wppMotorista = res.data['whatsapp'] ?? ""; 

      if (wppMotorista.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Motorista ainda não vinculou um WhatsApp.")));
        return;
      }

      final url = Uri.parse("https://wa.me/55$wppMotorista");
      launchUrl(url, mode: LaunchMode.externalApplication);
    } catch(e) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Erro ao conectar com Motorista.")));
    }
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
// TELA 5: TELA DE SUCESSO APÓS PEDIDO
// ============================================================================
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
                child: const Text("VOLTAR PARA O MAPA"),
              ),
            )
          ],
        ),
      ),
    );
  }
}