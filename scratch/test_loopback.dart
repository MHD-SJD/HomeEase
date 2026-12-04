import 'dart:io';

void main() async {
  var server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  print('Bound to port: ${server.port}');
  await server.close();
  print('Closed successfully!');
}
