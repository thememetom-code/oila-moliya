// The Telegram Mini App's database worker. build-miniapp compiles this to
// drift_worker.js beside the web build's index.html.
import 'package:drift/wasm.dart';

void main() => WasmDatabase.workerMainForOpen();
