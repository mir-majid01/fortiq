import 'package:dio/dio.dart';

/// Whether the device can currently reach the internet.
enum ConnectionStatus {
  /// A request completed, so the device has a working connection.
  online,

  /// The request could not leave the device.
  offline,

  /// The probe could not tell — the failure was not a connection failure.
  unknown,
}

/// A short, honest reachability probe.
///
/// Fortiq does not ship a connectivity plugin, so this performs one small
/// HTTPS request and reads the result. The probe only distinguishes
/// "the request never reached the network" from "something else went wrong";
/// it never claims more than that.
class ConnectivityProbe {
  ConnectivityProbe({Dio? dio}) : _dio = dio ?? Dio();

  /// The host Fortiq already talks to for release checks.
  static const probeUrl = 'https://api.github.com';

  static const _timeout = Duration(seconds: 8);

  final Dio _dio;

  /// Checks whether the device can reach the network right now.
  Future<ConnectionStatus> check() async {
    try {
      final response = await _dio.get<dynamic>(
        probeUrl,
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: false,
          sendTimeout: _timeout,
          receiveTimeout: _timeout,
          headers: const {'User-Agent': 'Fortiq-Connectivity-Probe'},
        ),
      );
      // Any HTTP response proves the connection worked, including a 403.
      final statusCode = response.statusCode;
      return statusCode != null && statusCode > 0
          ? ConnectionStatus.online
          : ConnectionStatus.unknown;
    } on DioException catch (error) {
      if (error.response != null) return ConnectionStatus.online;
      return switch (error.type) {
        DioExceptionType.connectionError ||
        DioExceptionType.connectionTimeout =>
          ConnectionStatus.offline,
        _ => ConnectionStatus.unknown,
      };
    } catch (_) {
      return ConnectionStatus.unknown;
    }
  }
}
