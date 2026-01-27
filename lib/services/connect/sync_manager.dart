import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:harmonymusic/models/connect_models.dart';
import 'package:harmonymusic/ui/player/player_controller.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:nsd/nsd.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class SyncManager extends GetxController {
  final PlayerController _playerController = Get.find<PlayerController>();
  final NetworkInfo _networkInfo = NetworkInfo();

  // Settings
  final RxBool isMultiDeviceModeEnabled = false.obs;
  final RxBool isHost = false.obs;

  // Host State
  HttpServer? _server;
  Registration? _registration;
  final String _serviceType = '_harmony_music._tcp';
  String? hostIp;
  int hostPort = 4545;
  String? sessionToken;
  final List<WebSocketChannel> _clients = [];

  // Client State
  Discovery? _discovery;
  final RxList<Service> foundServices = <Service>[].obs;
  WebSocketChannel? _clientChannel;
  final RxBool isConnectedToHost = false.obs;
  String? _connectedToken;

  @override
  void onClose() {
    stopEverything();
    super.onClose();
  }

  void toggleMultiDeviceMode(bool enable) {
    isMultiDeviceModeEnabled.value = enable;
    if (!enable) {
      stopEverything();
    }
  }

  Future<void> stopEverything() async {
    // Host cleanup
    if (_registration != null) {
      await unregister(_registration!);
      _registration = null;
    }

    _server?.close(force: true);
    _server = null;

    for (var client in _clients) {
      client.sink.close();
    }
    _clients.clear();

    // Client cleanup
    if (_discovery != null) {
      await stopDiscovery(_discovery!);
      _discovery = null;
    }

    foundServices.clear();
    _clientChannel?.sink.close();
    _clientChannel = null;
    isConnectedToHost.value = false;
    _connectedToken = null;
  }

  // ================== HOST LOGIC ==================

  Future<void> startHost() async {
    if (!isMultiDeviceModeEnabled.value) return;
    isHost.value = true;

    // 1. Get IP
    hostIp = await _networkInfo.getWifiIP();
    if (hostIp == null) {
      print("Could not get IP");
      return;
    }

    // 2. Generate Token
    sessionToken = _generateToken();

    // 3. Start WebSocket Server
    var handler = webSocketHandler((WebSocketChannel webSocket) {
      webSocket.stream.listen((message) {
        _handleHostMessage(webSocket, message);
      }, onDone: () {
        _clients.remove(webSocket);
      });

      _clients.add(webSocket);
    });

    try {
      _server = await shelf_io.serve(handler, hostIp!, hostPort);
      print('Serving at ws://${_server!.address.host}:${_server!.port}');

      // 4. Register mDNS
      _registration = await register(
        Service(
            name: 'HarmonyMusic-${Random().nextInt(1000)}',
            type: _serviceType,
            port: hostPort,
            txt: {
              'info': Uint8List.fromList(utf8.encode('Harmony Music Host'))
            }),
      );
    } catch (e) {
      print("Error starting host: $e");
    }

    // Start broadcasting state
    _startStateBroadcast();
  }

  String _generateToken() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rnd = Random();
    return String.fromCharCodes(Iterable.generate(
        8, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))));
  }

  void _handleHostMessage(WebSocketChannel client, dynamic message) {
    try {
      final json = jsonDecode(message);

      if (json['token'] != sessionToken) {
        // Reject
        client.sink.close();
        return;
      }

      final command = SyncCommand.fromJson(json);
      _executeCommand(command);
    } catch (e) {
      print("Host error handling message: $e");
    }
  }

  void _executeCommand(SyncCommand command) {
    if (command.type == CommandType.play) {
      _playerController.play();
    } else if (command.type == CommandType.pause) {
      _playerController.pause();
    } else if (command.type == CommandType.next) {
      _playerController.next();
    } else if (command.type == CommandType.previous) {
      _playerController.prev();
    } else if (command.type == CommandType.seek) {
      final ms = command.payload as int;
      _playerController.seek(Duration(milliseconds: ms));
    }
  }

  void _startStateBroadcast() {
    _playerController.buttonState.listen((state) {
      _broadcastState();
    });
  }

  void _broadcastState() {
    // Implementation would send current player state to all clients
  }

  // ================== CLIENT LOGIC ==================

  Future<void> startClientDiscovery() async {
    if (!isMultiDeviceModeEnabled.value) return;
    isHost.value = false;

    _discovery = await startDiscovery(_serviceType);
    _discovery!.addServiceListener((service, status) {
      if (status == ServiceStatus.found) {
        if (!foundServices.any((s) => s.name == service.name)) {
          foundServices.add(service);
        }
      } else {
        foundServices.removeWhere((s) => s.name == service.name);
      }
    });
  }

  Future<void> connectToHost(String ip, int port, String token) async {
    try {
      _connectedToken = token;
      final wsUrl = Uri.parse('ws://$ip:$port');
      _clientChannel = WebSocketChannel.connect(wsUrl);

      await _clientChannel!.ready;
      isConnectedToHost.value = true;

      // Send initial Auth
      final authMap = {
        'token': token,
        'type': 'metadata',
        'payload': 'handshake'
      };
      _clientChannel!.sink.add(jsonEncode(authMap));

      _clientChannel!.stream.listen((message) {
        print("Client received: $message");
      }, onDone: () {
        isConnectedToHost.value = false;
        _connectedToken = null;
      });
    } catch (e) {
      print("Connection failed: $e");
      isConnectedToHost.value = false;
      _connectedToken = null;
    }
  }

  void sendCommand(CommandType type, [dynamic payload]) {
    if (_clientChannel == null ||
        !isConnectedToHost.value ||
        _connectedToken == null) return;

    final cmd = SyncCommand(type: type, payload: payload).toJson();
    cmd['token'] = _connectedToken;

    _clientChannel!.sink.add(jsonEncode(cmd));
  }
}
