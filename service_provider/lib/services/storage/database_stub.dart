import 'package:sembast/sembast_memory.dart';

Future<Database> openProviderDatabase() =>
    databaseFactoryMemory.openDatabase('provider');
