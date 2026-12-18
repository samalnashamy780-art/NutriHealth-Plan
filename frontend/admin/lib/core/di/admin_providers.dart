import '../api/api_consumer.dart';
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

  factory AdminProviders.create() {
    return AdminProviders(
      apiConsumer: const UnconfiguredApiConsumer(),
      connectivity: const UnconfiguredConnectivity(),
      sessionStore: const InMemorySessionStore(),
    );
  }
}
