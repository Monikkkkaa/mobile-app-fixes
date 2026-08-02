import 'package:dio/dio.dart';
void main() {
  final e = DioException(requestOptions: RequestOptions(path: ''));
  print(e.copyWith(message: "test"));
}
