# MoveON - Aplicativo do Passageiro 

![Versão](https://img.shields.io/badge/versão-1.0.0-blue.svg)
![Flutter](https://img.shields.io/badge/Flutter-3.10+-02569B?logo=flutter)
![Status](https://img.shields.io/badge/Status-Beta_Testing-success)

O **MoveON Cliente** é a interface dedicada aos passageiros do nosso ecossistema SaaS de mobilidade. Desenvolvido para ser leve, rápido e intuitivo, o app permite que os clientes solicitem corridas imediatas, façam agendamentos e saibam exatamente o valor da viagem antes mesmo de chamar o motorista.


##  Funcionalidades Principais (Versão 1.0)

###  Localização e Busca Inteligente
* **GPS Integrado:** Identifica automaticamente a localização atual do usuário via *Reverse Geocoding* assim que o app é aberto.

* **Busca Híbrida Blindada:** Sistema de busca de endereços e estabelecimentos comerciais (Shoppings, Mercados, etc.) que utiliza a API **Photon (Komoot)** como principal e faz *fallback* automático para o **Nominatim (OpenStreetMap)** caso necessário.

* **Preservação de Dados:** Mantém o número da residência digitado pelo cliente mesmo após a seleção inteligente da rua pela API.

###  Roteirização e Orçamento

* **Traçado OSRM:** Desenha a rota exata no mapa visual entre a origem e o destino do passageiro.

* **Cálculo de Preço Dinâmico:** Conecta-se à API do motorista para puxar o *Valor por KM* e a *Taxa de Deslocamento* atualizados, exibindo o valor exato da corrida antes da confirmação.

###  Solicitações e Agendamentos

* **Chamar Agora:** Solicitação de corrida imediata (disponível caso o motorista esteja operando neste modo).
* **Agendamento Prévio:** Sistema integrado de calendário e relógio nativos para reservar viagens futuras com precisão.
* **Feedback Visual:** Telas de sucesso distintas para pedidos imediatos e agendamentos confirmados.

###  Multiplataforma (Android e iOS)

* **Android (APK):** Aplicativo nativo e otimizado para dispositivos Android.
* **iOS (PWA / Web App):** Aplicativo nativo e otimizado para dispositivos Apple Compilação Web responsiva (HTML render) 


##  Tecnologias Utilizadas

* **Framework:** [Flutter](https://flutter.dev/) (Dart)
* **Mapas Visuais:** [Flutter Map](https://pub.dev/packages/flutter_map) + Leaflet / OpenStreetMap
* **Geolocalização:** [Geolocator](https://pub.dev/packages/geolocator)
* **Roteamento:** OSRM (Open Source Routing Machine)
* **Requisições HTTP:** [Dio](https://pub.dev/packages/dio) & [HTTP](https://pub.dev/packages/http)
* **Layout Responsivo:** [Google Fonts](https://pub.dev/packages/google_fonts) + Cupertino Icons


## Como Testar o App (Beta Testers)

### Para usuários Android:
1. Faça o download do arquivo `app-release.apk` fornecido pela administração.
2. Nas configurações do aparelho, permita a instalação de **Fontes Desconhecidas**.
3. Instale e abra o app.

## Próximos Passos (Roadmap v2.0)

* [ ] **Integração de Entregas (PDV):** O app servirá de ponte não apenas para transporte de pessoas, mas para integração de pacotes, exibindo status de entrega de compras feitas em estabelecimentos parceiros.

* [ ] **Deep Linking Mapas:** Possibilidade de receber rotas e coordenadas diretamente compartilhadas do Google Maps do cliente.


*Desenvolvido por PreapDev- 2026*