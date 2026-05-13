// ble_service.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class BleService {
  // Replace this with your Raspberry Pi BLE advertised name
  final String targetDeviceName = "Smart Glasses";

  final Guid glassesServiceUuid =
      Guid("12345678-1234-1234-1234-123456789012");

  final Guid textCharacteristicUuid =
      Guid("12345678-1234-1234-1234-123456789013");

  BluetoothDevice? _connectedDevice;
  BluetoothCharacteristic? _textCharacteristic;

  String? _lastSentText;

  bool get isConnected =>
      _connectedDevice != null && _textCharacteristic != null;

  Future<void> _requestPermissions() async {
    if (!Platform.isAndroid) return;

    await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();
  }

  Future<void> scanForDevices() async {
    await _requestPermissions();

    await FlutterBluePlus.adapterState
        .where((state) => state == BluetoothAdapterState.on)
        .first;

    BluetoothDevice? foundDevice;

    final subscription = FlutterBluePlus.onScanResults.listen((results) {
      for (final result in results) {
        final advName = result.advertisementData.advName;
        final platformName = result.device.platformName;

        debugPrint(
          "[BLE] Found device: advName=$advName, platformName=$platformName",
        );

        if (advName == targetDeviceName || platformName == targetDeviceName) {
          foundDevice = result.device;
          break;
        }
      }
    });

    try {
      debugPrint("[BLE] Scanning for $targetDeviceName...");

      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 8),
      );

      await Future.delayed(const Duration(seconds: 8));
      await FlutterBluePlus.stopScan();

      if (foundDevice == null) {
        throw Exception("Could not find $targetDeviceName");
      }

      final device = foundDevice!;

      debugPrint("[BLE] Connecting to ${device.platformName}...");

      await device.connect(
        license: License.free,
        autoConnect: false,
        timeout: const Duration(seconds: 10),
      );

      _connectedDevice = device;

      if (!kIsWeb && Platform.isAndroid) {
        try {
          await device.requestMtu(512);
          debugPrint("[BLE] MTU requested. Current MTU: ${device.mtuNow}");
        } catch (e) {
          debugPrint("[BLE] MTU request failed: $e");
        }
      }

      await _findTextCharacteristic(device);

      debugPrint("[BLE] Connected and ready to send UTF-8 text.");
    } finally {
      await subscription.cancel();
    }
  }

  Future<void> _findTextCharacteristic(BluetoothDevice device) async {
    final services = await device.discoverServices();

    for (final service in services) {
      debugPrint("[BLE] Service: ${service.uuid}");

      if (service.uuid.toString().toLowerCase() ==
          glassesServiceUuid.toString().toLowerCase()) {
        for (final characteristic in service.characteristics) {
          debugPrint("[BLE] Characteristic: ${characteristic.uuid}");

          if (characteristic.uuid.toString().toLowerCase() ==
              textCharacteristicUuid.toString().toLowerCase()) {
            final canWrite = characteristic.properties.write ||
                characteristic.properties.writeWithoutResponse;

            if (!canWrite) {
              throw Exception("Text characteristic exists but is not writable.");
            }

            _textCharacteristic = characteristic;
            return;
          }
        }
      }
    }

    throw Exception("Could not find writable text characteristic on Pi.");
  }

  Future<void> sendTextBytesToGlasses(String text) async {
    final cleanedText = text.trim();

    if (cleanedText.isEmpty) return;
    if (cleanedText == _lastSentText) return;

    final device = _connectedDevice;
    final characteristic = _textCharacteristic;

    if (device == null || characteristic == null) {
      throw Exception("Raspberry Pi is not connected over BLE.");
    }

    final List<int> bytes = utf8.encode("$cleanedText\n");

    final int mtu = device.mtuNow;
    final int chunkSize = max(20, min(mtu - 3, 180));

    final bool withoutResponse =
        characteristic.properties.writeWithoutResponse &&
            !characteristic.properties.write;

    for (int i = 0; i < bytes.length; i += chunkSize) {
      final chunk = bytes.sublist(
        i,
        min(i + chunkSize, bytes.length),
      );

      await characteristic.write(
        chunk,
        withoutResponse: withoutResponse,
      );
    }

    _lastSentText = cleanedText;

    debugPrint("[BLE] Sent UTF-8 to Pi: $cleanedText");
  }

  Future<void> disconnect() async {
    await _connectedDevice?.disconnect();
    _connectedDevice = null;
    _textCharacteristic = null;
    _lastSentText = null;

    debugPrint("[BLE] Disconnected.");
  }
}