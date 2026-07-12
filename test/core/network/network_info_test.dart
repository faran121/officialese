import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/core/network/network_info.dart';

void main() {
  group('AlwaysOnlineNetworkInfo', () {
    test('reports connected and a single true value on the stream', () async {
      const info = AlwaysOnlineNetworkInfo();
      expect(await info.isConnected, isTrue);
      expect(await info.onConnectivityChanged.first, isTrue);
    });
  });
}
