abstract interface class ConnectivityContract {
  Future<bool> get isConnected;
}

class UnconfiguredConnectivity implements ConnectivityContract {
  const UnconfiguredConnectivity();

  @override
  Future<bool> get isConnected async => true;
}
