import 'package:sembast_web/sembast_web.dart';

Future<Database> openProviderDatabase() =>
    databaseFactoryWeb.openDatabase('provider_frontend_v1');
