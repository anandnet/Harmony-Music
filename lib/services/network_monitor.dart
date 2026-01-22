import 'dart:async';
import 'dart:io';

import 'package:get/get.dart';
import 'package:hive/hive.dart';
import '../utils/helper.dart';

/// Service that monitors network changes and invalidates URL cache when IP changes.
/// This prevents playback issues after WiFi network switches.
class NetworkMonitor extends GetxService {
  static NetworkMonitor get instance => Get.find<NetworkMonitor>();

  String? _lastKnownIp;
  Timer? _periodicCheckTimer;
  bool _isInitialized = false;

  /// Initialize the network monitor and start periodic IP checks
  Future<NetworkMonitor> init() async {
    if (_isInitialized) return this;

    _lastKnownIp = await _getCurrentIp();
    if (_lastKnownIp != null) {
      await _storeIp(_lastKnownIp!);
    }
    printINFO("NetworkMonitor initialized with IP: $_lastKnownIp");

    // Check IP every 30 seconds when app is active
    _periodicCheckTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => checkForNetworkChange(),
    );

    _isInitialized = true;
    return this;
  }

  /// Check if network/IP has changed and invalidate cache if needed
  Future<void> checkForNetworkChange() async {
    try {
      final currentIp = await _getCurrentIp();

      if (currentIp == null) {
        printINFO("NetworkMonitor: No network connection detected");
        return;
      }

      if (_lastKnownIp != null && _lastKnownIp != currentIp) {
        printINFO("NetworkMonitor: IP changed from $_lastKnownIp to $currentIp");
        await invalidateUrlCache();
        _lastKnownIp = currentIp;
        await _storeIp(currentIp);
      } else if (_lastKnownIp == null) {
        _lastKnownIp = currentIp;
        await _storeIp(currentIp);
        printINFO("NetworkMonitor: Network restored with IP: $currentIp");
      }
    } catch (e) {
      printERROR("NetworkMonitor: Error checking network: $e");
    }
  }

  /// Get current external IP by checking network interfaces
  Future<String?> _getCurrentIp() async {
    try {
      // Get all network interfaces
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: false,
      );

      for (var interface in interfaces) {
        // Skip loopback and docker interfaces
        if (interface.name.contains('lo') ||
            interface.name.contains('docker') ||
            interface.name.contains('veth')) {
          continue;
        }

        for (var addr in interface.addresses) {
          if (!addr.isLoopback && !addr.address.startsWith('127.')) {
            return addr.address;
          }
        }
      }
      return null;
    } catch (e) {
      printERROR("NetworkMonitor: Error getting IP: $e");
      return null;
    }
  }

  /// Invalidate the URL cache to force fresh URL fetching
  Future<void> invalidateUrlCache() async {
    try {
      final songsUrlCacheBox = Hive.box("SongsUrlCache");
      final count = songsUrlCacheBox.length;
      await songsUrlCacheBox.clear();
      printINFO("NetworkMonitor: Cleared $count cached song URLs due to network change");

      // Also clear home screen data cache as it may contain stale URLs
      try {
        final homeScreenDataBox = await Hive.openBox("HomeScreenData");
        await homeScreenDataBox.clear();
        await homeScreenDataBox.close();
        printINFO("NetworkMonitor: Cleared home screen data cache");
      } catch (e) {
        // Box might not exist or be open elsewhere, ignore
      }
    } catch (e) {
      printERROR("NetworkMonitor: Error invalidating cache: $e");
    }
  }

  /// Force a network check (called when app resumes)
  Future<void> forceCheck() async {
    await checkForNetworkChange();
  }

  @override
  void onClose() {
    _periodicCheckTimer?.cancel();
    super.onClose();
  }

  /// Store IP in AppPrefs for use by isExpired() function
  Future<void> _storeIp(String ip) async {
    try {
      final box = Hive.box("AppPrefs");
      await box.put("lastKnownIp", ip);
    } catch (e) {
      printERROR("NetworkMonitor: Error storing IP: $e");
    }
  }
}
