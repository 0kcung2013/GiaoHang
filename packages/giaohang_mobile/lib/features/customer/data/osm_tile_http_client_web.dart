import 'package:http/http.dart' as http;
import 'package:http/retry.dart';

http.BaseClient createOsmTileHttpClient() => RetryClient(http.Client());
