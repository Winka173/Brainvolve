import 'package:flutter/widgets.dart';

import 'app/cognivia_app.dart';
import 'core/storage/memory_sql_store.dart';
import 'core/storage/progress_database_native.dart'
    if (dart.library.js_interop) 'core/storage/progress_database_web.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(CogniviaApp(sessionStore: MemorySqlStore.open(openProgressDatabase)));
}
