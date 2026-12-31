import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';
import 'package:sembast_web/sembast_web.dart' show databaseFactoryWeb;

Future<Database> openLocalCricketDatabase() async {
  if (kIsWeb) {
    return databaseFactoryWeb.openDatabase('criclive_local_v1');
  }
  final directory = await getApplicationSupportDirectory();
  await directory.create(recursive: true);
  return databaseFactoryIo.openDatabase(
    '${directory.path}/criclive_local_v1.db',
  );
}
