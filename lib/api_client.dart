import 'package:dio/dio.dart';

class ApiClient {
  final Dio dio = Dio(BaseOptions(
    //baseUrl: 'http://127.0.0.1:8000/api/',
    baseUrl: 'https://oneiratech01.pythonanywhere.com/api/', 
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));
}