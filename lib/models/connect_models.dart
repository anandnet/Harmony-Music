class HostSession {
  final String ip;
  final int port;
  final String token;

  HostSession({required this.ip, required this.port, required this.token});

  Map<String, dynamic> toJson() => {
        'ip': ip,
        'port': port,
        'token': token,
      };

  factory HostSession.fromJson(Map<String, dynamic> json) => HostSession(
        ip: json['ip'],
        port: json['port'],
        token: json['token'],
      );
}

enum CommandType { play, pause, next, previous, seek, metadata }

class SyncCommand {
  final CommandType type;
  final dynamic payload;

  SyncCommand({required this.type, this.payload});

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'payload': payload,
      };

  factory SyncCommand.fromJson(Map<String, dynamic> json) {
    return SyncCommand(
      type: CommandType.values.firstWhere((e) => e.name == json['type']),
      payload: json['payload'],
    );
  }
}
