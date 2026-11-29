import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groundsense/app/theme.dart';
import 'package:groundsense/data/models/location_reading.dart';
import 'package:groundsense/features/ble/models/ble_connection_status.dart';
import 'package:groundsense/features/ble/models/ble_device_info.dart';
import 'package:groundsense/features/ble/models/esp32_sensor_data.dart';
import 'package:groundsense/features/ble/providers/ble_providers.dart';
import 'package:groundsense/features/ble/repositories/ble_repository.dart';
import 'package:groundsense/features/ble/services/ble_permission_service.dart';
import 'package:groundsense/features/ble/services/ble_service.dart';
import 'package:groundsense/features/ble/viewmodels/ble_device_viewmodel.dart';
import 'package:groundsense/features/ble/viewmodels/ble_scanner_viewmodel.dart';
import 'package:groundsense/features/ble/widgets/esp32_ble_modal.dart';
import 'package:groundsense/features/ble/widgets/esp32_quick_card.dart';
import 'package:groundsense/features/dashboard/widgets/top_home_header.dart';

/// Test Fake implementation of BleService
class FakeBleService implements BleService {
  final _isScanningController = StreamController<bool>.broadcast();
  final _scanResultsController = StreamController<List<ScanResult>>.broadcast();
  final _adapterStateController =
      StreamController<BluetoothAdapterState>.broadcast();

  final List<List<int>> writtenBytes = [];
  bool scanStarted = false;
  bool scanStopped = false;

  @override
  Stream<bool> get isScanning => _isScanningController.stream;

  @override
  Stream<List<ScanResult>> get scanResults => _scanResultsController.stream;

  @override
  Stream<BluetoothAdapterState> get adapterState =>
      _adapterStateController.stream;

  @override
  Future<bool> isSupported() async => true;

  @override
  Future<List<BluetoothDevice>> getBondedDevices() async => [];

  @override
  Future<List<BluetoothDevice>> getConnectedDevices() async => [];

  @override
  Future<void> turnOn() async {}

  @override
  Future<void> startScan({Duration timeout = const Duration(seconds: 8)}) async {
    scanStarted = true;
    _isScanningController.add(true);
  }

  @override
  Future<void> stopScan() async {
    scanStopped = true;
    _isScanningController.add(false);
  }

  @override
  Future<void> connect(
    BluetoothDevice device, {
    Duration timeout = const Duration(seconds: 15),
    bool autoConnect = false,
  }) async {}

  @override
  Future<void> disconnect(BluetoothDevice device) async {}

  @override
  Future<List<BluetoothService>> discoverServices(
    BluetoothDevice device,
  ) async =>
      [];

  @override
  Future<List<int>> readCharacteristic(
    BluetoothCharacteristic characteristic,
  ) async =>
      utf8.encode('{"ec": 1.2, "ph": 7.3, "temp": 24.0, "salinity": 768}');

  @override
  Future<void> writeCharacteristic(
    BluetoothCharacteristic characteristic,
    List<int> value, {
    bool withoutResponse = false,
  }) async {
    writtenBytes.add(value);
  }

  @override
  Future<bool> setNotifyValue(
    BluetoothCharacteristic characteristic,
    bool notify,
  ) async =>
      true;

  @override
  Stream<List<int>> getCharacteristicValueStream(
    BluetoothCharacteristic characteristic,
  ) =>
      const Stream.empty();

  @override
  Stream<BluetoothConnectionState> deviceConnectionState(
    BluetoothDevice device,
  ) =>
      const Stream.empty();
}

void main() {
  group('ESP32 Payload Parser Tests', () {
    test('parses JSON payload correctly and calculates suitability', () {
      const jsonPayload =
          '{"ec": 1.15, "ph": 7.3, "temp": 24.5, "salinity": 736}';
      final data = Esp32SensorData.fromRawString(jsonPayload);

      expect(data.ec, 1.15);
      expect(data.ph, 7.3);
      expect(data.temperature, 24.5);
      expect(data.salinity, 736);
      expect(data.status, SalinityStatus.suitable);
    });

    test('parses unsuitable water parameters from JSON', () {
      const jsonPayload = '{"ec": 3.8, "ph": 9.2, "temp": 29.0}';
      final data = Esp32SensorData.fromRawString(jsonPayload);

      expect(data.ec, 3.8);
      expect(data.ph, 9.2);
      expect(data.status, SalinityStatus.unsuitable);
      // Auto-derived TDS from EC (3.8 * 500)
      expect(data.salinity, 1900.0);
    });

    test('parses CSV sensor readings', () {
      const csvPayload = '1.85, 7.5, 25.2, 1184';
      final data = Esp32SensorData.fromRawString(csvPayload);

      expect(data.ec, 1.85);
      expect(data.ph, 7.5);
      expect(data.temperature, 25.2);
      expect(data.salinity, 1184);
      expect(data.status, SalinityStatus.marginal);
    });

    test('parses Key-Value format', () {
      const kvPayload = 'EC:0.95; PH:7.1; TEMP:23.0; SAL:608';
      final data = Esp32SensorData.fromRawString(kvPayload);

      expect(data.ec, 0.95);
      expect(data.ph, 7.1);
      expect(data.temperature, 23.0);
      expect(data.salinity, 608);
      expect(data.status, SalinityStatus.suitable);
    });

    test('fallback to raw text when unparseable', () {
      const plainText = 'GroundSense Node Ready';
      final data = Esp32SensorData.fromRawString(plainText);

      expect(data.rawText, plainText);
      expect(data.ec, isNull);
      expect(data.ph, isNull);
      expect(data.status, isNull);
    });
  });

  group('BleDeviceInfo Tests', () {
    test('correctly identifies ESP32 and GroundSense devices', () {
      const espDevice = BleDeviceInfo(
        id: '4C:75:25:AA:BB:CC',
        name: 'ESP32-GroundNode-1',
        rssi: -65,
      );
      expect(espDevice.isEsp32, isTrue);
      expect(espDevice.displayName, 'ESP32-GroundNode-1');

      const genericDevice = BleDeviceInfo(
        id: '00:11:22:33:44:55',
        name: 'Smart Watch',
        rssi: -80,
      );
      expect(genericDevice.isEsp32, isFalse);

      const unnamedDevice = BleDeviceInfo(
        id: 'AA:BB:CC:DD:EE:FF',
        name: '',
        rssi: -90,
      );
      expect(unnamedDevice.displayName, contains('Unknown Peripheral'));
    });
  });

  group('BleRepository & ViewModel Tests', () {
    test('startScan and stopScan interact with BleService', () async {
      final fakeService = FakeBleService();
      final repo = BleRepositoryImpl(fakeService);

      await repo.startScan();
      expect(fakeService.scanStarted, isTrue);

      await repo.stopScan();
      expect(fakeService.scanStopped, isTrue);

      repo.dispose();
    });

    test('sendDataToEsp32 returns false when disconnected', () async {
      final fakeService = FakeBleService();
      final repo = BleRepositoryImpl(fakeService);

      final result = await repo.sendDataToEsp32('{"cmd":"READ"}');
      expect(result, isFalse);
      expect(repo.currentSession.errorMessage, contains('No writable characteristic'));

      repo.dispose();
    });

    test(
        'startScan prompts for permissions and handles denied state with clear message',
        () async {
      final fakeService = FakeBleService();
      final repo = BleRepositoryImpl(fakeService);
      final fakePermission = FakeBlePermissionService()
        ..result = BlePermissionResult.denied;

      final vm = BleScannerViewModel(repo, permissionService: fakePermission);

      await vm.startScan();

      expect(fakePermission.requestCalled, isTrue);
      expect(vm.state.isPermissionDenied, isTrue);
      expect(
        vm.state.error,
        contains('Bluetooth and Location permissions were denied'),
      );
      expect(fakeService.scanStarted, isFalse);

      repo.dispose();
      vm.dispose();
    });

    test('startScan handles permanentlyDenied state with settings message',
        () async {
      final fakeService = FakeBleService();
      final repo = BleRepositoryImpl(fakeService);
      final fakePermission = FakeBlePermissionService()
        ..result = BlePermissionResult.permanentlyDenied;

      final vm = BleScannerViewModel(repo, permissionService: fakePermission);

      await vm.startScan();

      expect(vm.state.isPermanentlyDenied, isTrue);
      expect(
        vm.state.error,
        contains('permanently denied in system settings'),
      );

      await vm.openSettings();
      expect(fakePermission.settingsOpened, isTrue);

      repo.dispose();
      vm.dispose();
    });

    test('connect rejects invalid PIN to prevent unauthorized phone connections',
        () async {
      final fakeService = FakeBleService();
      final repo = BleRepositoryImpl(fakeService);
      final dummyDevice = BluetoothDevice.fromId('11:22:33:44:55:66');

      final success = await repo.connect(dummyDevice, pin: '999999');

      expect(success, isFalse);
      expect(repo.currentSession.isConnected, isFalse);
      expect(
        repo.currentSession.errorMessage,
        contains('Pairing rejected: Invalid PIN'),
      );

      repo.dispose();
    });

    test('connect succeeds with authorized 6-digit PIN (123456)', () async {
      final fakeService = FakeBleService();
      final repo = BleRepositoryImpl(fakeService);
      final dummyDevice = BluetoothDevice.fromId('11:22:33:44:55:66');

      final success = await repo.connect(dummyDevice, pin: '123456');

      expect(success, isTrue);
      expect(repo.currentSession.isConnected, isTrue);
      expect(repo.currentSession.errorMessage, isNull);

      repo.dispose();
    });

    test(
        'startScan prompts for permissions and handles denied state with clear message',
        () async {
      final fakeService = FakeBleService();
      final repo = BleRepositoryImpl(fakeService);
      final fakePermission = FakeBlePermissionService()
        ..result = BlePermissionResult.denied;

      final vm = BleScannerViewModel(repo, permissionService: fakePermission);

      await vm.startScan();

      expect(fakePermission.requestCalled, isTrue);
      expect(vm.state.isPermissionDenied, isTrue);
      expect(
        vm.state.error,
        contains('Bluetooth and Location permissions were denied'),
      );
      expect(fakeService.scanStarted, isFalse);

      repo.dispose();
      vm.dispose();
    });

    test('startScan handles permanentlyDenied state with settings message',
        () async {
      final fakeService = FakeBleService();
      final repo = BleRepositoryImpl(fakeService);
      final fakePermission = FakeBlePermissionService()
        ..result = BlePermissionResult.permanentlyDenied;

      final vm = BleScannerViewModel(repo, permissionService: fakePermission);

      await vm.startScan();

      expect(vm.state.isPermanentlyDenied, isTrue);
      expect(
        vm.state.error,
        contains('permanently denied in system settings'),
      );

      await vm.openSettings();
      expect(fakePermission.settingsOpened, isTrue);

      repo.dispose();
      vm.dispose();
    });

    test('connect rejects invalid PIN to prevent unauthorized phone connections',
        () async {
      final fakeService = FakeBleService();
      final repo = BleRepositoryImpl(fakeService);
      final dummyDevice = BluetoothDevice.fromId('11:22:33:44:55:66');

      final success = await repo.connect(dummyDevice, pin: '999999');

      expect(success, isFalse);
      expect(repo.currentSession.isConnected, isFalse);
      expect(
        repo.currentSession.errorMessage,
        contains('Pairing rejected: Invalid PIN'),
      );

      repo.dispose();
    });

    test('connect succeeds with authorized 6-digit PIN (123456)', () async {
      final fakeService = FakeBleService();
      final repo = BleRepositoryImpl(fakeService);
      final dummyDevice = BluetoothDevice.fromId('11:22:33:44:55:66');

      final success = await repo.connect(dummyDevice, pin: '123456');

      expect(success, isTrue);
      expect(repo.currentSession.isConnected, isTrue);
      expect(repo.currentSession.errorMessage, isNull);

      repo.dispose();
    });
  });

  group('BLE Widgets Integration Tests', () {
    Widget buildTestable(Widget child, {List<Override> overrides = const []}) {
      return ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(body: child),
        ),
      );
    }

    testWidgets('Esp32QuickCard renders disconnected state correctly',
        (tester) async {
      await tester.pumpWidget(buildTestable(const Esp32QuickCard()));

      expect(find.text('ESP32 Telemetry Link'), findsOneWidget);
      expect(find.text('Connect field node via Bluetooth'), findsOneWidget);
      expect(find.text('Scan'), findsOneWidget);
    });

    testWidgets('Esp32QuickCard renders connected state with live readings',
        (tester) async {
      final connectedState = BleSessionState(
        status: BleConnectionStatus.connected,
        deviceName: 'ESP32-GroundSense-01',
        deviceId: '4C:75:25:AA:BB:CC',
        latestData: Esp32SensorData.fromRawString('{"ec": 1.45, "ph": 7.2}'),
      );

      await tester.pumpWidget(
        buildTestable(
          const Esp32QuickCard(),
          overrides: [
            bleDeviceViewModelProvider.overrideWith(
              (ref) => _FakeBleDeviceViewModel(connectedState),
            ),
          ],
        ),
      );

      expect(find.text('ESP32-GroundSense-01'), findsOneWidget);
      expect(find.textContaining('TDS: 725 ppm • pH: 7.2'), findsOneWidget);
      expect(find.text('Manage'), findsOneWidget);
    });

    testWidgets('TopHomeHeader renders BLE action icon when isOperator is true',
        (tester) async {
      bool bleTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: TopHomeHeader(
              isOperator: true,
              isBleConnected: false,
              onBleTap: () => bleTapped = true,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.bluetooth_rounded), findsOneWidget);
      await tester.tap(find.byIcon(Icons.bluetooth_rounded));
      expect(bleTapped, isTrue);
    });

    testWidgets(
        'TopHomeHeader hides BLE action icon when isOperator is false (viewer)',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: TopHomeHeader(
              isOperator: false,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.bluetooth_rounded), findsNothing);
      expect(find.byIcon(Icons.bluetooth_connected_rounded), findsNothing);
    });

    testWidgets('Esp32BleModal renders Permissions Required card when denied',
        (tester) async {
      final fakePermission = FakeBlePermissionService()
        ..result = BlePermissionResult.denied;

      await tester.pumpWidget(
        buildTestable(
          const Esp32BleModal(),
          overrides: [
            bleServiceProvider.overrideWithValue(FakeBleService()),
            blePermissionServiceProvider.overrideWithValue(fakePermission),
          ],
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.text('Permissions Required'), findsOneWidget);
      expect(find.text('Grant Permissions'), findsOneWidget);
      expect(
        find.textContaining('Bluetooth and Location permissions were denied'),
        findsOneWidget,
      );
    });

    testWidgets(
        'Take sample button is disabled when ESP32 is not connected over BLE',
        (tester) async {
      const disconnectedState = BleSessionState(
        status: BleConnectionStatus.disconnected,
      );

      await tester.pumpWidget(
        buildTestable(
          const Esp32BleModal(),
          overrides: [
            bleServiceProvider.overrideWithValue(FakeBleService()),
            bleDeviceViewModelProvider.overrideWith(
              (ref) => _FakeBleDeviceViewModel(disconnectedState),
            ),
          ],
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Take Sample'), findsWidgets);
      // Verify the button is disabled (onPressed is null)
      final takeSampleButtons = tester.widgetList<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Take Sample'),
      );
      expect(takeSampleButtons.any((b) => b.onPressed == null), isTrue);
      expect(
        find.textContaining('Connect to ESP32 via BLE to enable sampling'),
        findsOneWidget,
      );
    });

    testWidgets('Esp32BleModal renders Permissions Required card when denied',
        (tester) async {
      final fakePermission = FakeBlePermissionService()
        ..result = BlePermissionResult.denied;

      await tester.pumpWidget(
        buildTestable(
          const Esp32BleModal(),
          overrides: [
            bleServiceProvider.overrideWithValue(FakeBleService()),
            blePermissionServiceProvider.overrideWithValue(fakePermission),
          ],
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.text('Permissions Required'), findsOneWidget);
      expect(find.text('Grant Permissions'), findsOneWidget);
      expect(
        find.textContaining('Bluetooth and Location permissions were denied'),
        findsOneWidget,
      );
    });

    testWidgets(
        'Take sample button is disabled when ESP32 is not connected over BLE',
        (tester) async {
      const disconnectedState = BleSessionState(
        status: BleConnectionStatus.disconnected,
      );

      await tester.pumpWidget(
        buildTestable(
          const Esp32BleModal(),
          overrides: [
            bleServiceProvider.overrideWithValue(FakeBleService()),
            bleDeviceViewModelProvider.overrideWith(
              (ref) => _FakeBleDeviceViewModel(disconnectedState),
            ),
          ],
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Take Sample'), findsWidgets);
      // Verify the button is disabled (onPressed is null)
      final takeSampleButtons = tester.widgetList<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Take Sample'),
      );
      expect(takeSampleButtons.any((b) => b.onPressed == null), isTrue);
      expect(
        find.textContaining('Connect to ESP32 via BLE to enable sampling'),
        findsOneWidget,
      );
    });
  });
}

class _FakeBleDeviceViewModel extends StateNotifier<BleSessionState>
    implements BleDeviceViewModel {
  _FakeBleDeviceViewModel(super.state);

  @override
  Future<void> clearHistory() async {}

  @override
  Future<bool> connect(BluetoothDevice device, {String? pin}) async => true;

  @override
  Future<bool> connectById(String deviceId, {String? pin}) async => true;

  @override
  Future<void> disconnect() async {}

  @override
  Future<Esp32SensorData?> readSensorData() async => null;

  @override
  Future<bool> sendDataToEsp32(String data) async => true;
}
