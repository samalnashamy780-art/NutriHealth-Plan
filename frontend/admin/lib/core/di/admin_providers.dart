import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../api/api_consumer.dart';
import '../api/http_api_consumer.dart';
import '../network/connectivity_contract.dart';
import '../session/session_ports.dart';

class AdminProviders {
  const AdminProviders({
    required this.apiConsumer,
    required this.connectivity,
    required this.sessionStore,
  });

  final ApiConsumer apiConsumer;
  final ConnectivityContract connectivity;
  final SessionStore sessionStore;

  factory AdminProviders.create({
    String apiBaseUrl = '',
    String accessToken = '',
  }) {
    return AdminProviders(
      apiConsumer: apiBaseUrl.isEmpty
          ? const UnconfiguredApiConsumer()
          : HttpApiConsumer(baseUrl: apiBaseUrl, accessToken: accessToken),
      connectivity: const UnconfiguredConnectivity(),
      sessionStore: SecureSessionStore(storage: const FlutterSecureStorage()),
    );
  }
}
