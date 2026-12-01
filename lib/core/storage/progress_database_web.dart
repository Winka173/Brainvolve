import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

Future<QueryExecutor> openProgressDatabase() async {
  final result = await WasmDatabase.open(
    databaseName: 'cognivia_progress',
    sqlite3Uri: Uri.parse('sqlite3.wasm'),
    driftWorkerUri: Uri.parse('drift_worker.js'),
  );
  if (result.chosenImplementation == WasmStorageImplementation.inMemory ||
      result.chosenImplementation ==
          WasmStorageImplementation.unsafeIndexedDb) {
    await result.resolvedExecutor.close();
    throw StateError('Safe browser progress storage is unavailable.');
  }
  return result.resolvedExecutor;
}
