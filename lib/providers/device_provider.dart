// lib/providers/device_provider.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../models/device.dart';
import '../services/api_service.dart';

class DeviceProvider with ChangeNotifier {
  List<Device> _devices = [];
  bool _isLoading = true;
  String? _errorMessage;

  Timer? _refreshTimer;

  List<Device> get devices => List.unmodifiable(_devices);
  bool get isLoading => _isLoading;
  String? get error => _errorMessage;

  Map<String, List<Device>> get devicesByRoom {
    final map = <String, List<Device>>{};
    for (final d in _devices) {
      final key = d.room ?? 'Unassigned';
      map.putIfAbsent(key, () => []).add(d);
    }
    return map;
  }

  DeviceProvider() {
    _initApp();
  }

  Future<void> _initApp() async {
    await ApiService.loadHAConfig(); // Load persisted HA config
    await _reloadDevices();
  }

  Future<void> _reloadDevices() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _devices = await ApiService.fetchHADevices();
      _startPolling();
    } catch (e) {
      _errorMessage = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  void _startPolling() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) async {
      try {
        final fresh = await ApiService.fetchHADevices();
        bool changed = false;
        for (int i = 0; i < _devices.length; i++) {
          final match = fresh.firstWhere(
            (f) => f.entityId == _devices[i].entityId,
            orElse: () => _devices[i],
          );
          if (match.isOn != _devices[i].isOn) {
            _devices[i].isOn = match.isOn;
            changed = true;
          }
        }
        if (changed) notifyListeners();
      } catch (_) {}
    });
  }

  Future<void> toggleDevice(String entityId) async {
    final index = _devices.indexWhere((d) => d.entityId == entityId);
    if (index == -1) return;

    final device = _devices[index];
    final oldState = device.isOn;
    device.isOn = !oldState;
    notifyListeners();

    try {
      if (device.source == 'home_assistant') {
        await ApiService.toggleHADevice(device);
      } else if (device.source == 'google_home') {
        await ApiService.toggleGoogleDevice(device);
      }
    } catch (e) {
      device.isOn = oldState;
      _errorMessage = 'Toggle failed: $e';
      notifyListeners();
    }
  }

  Future<bool> connectGoogleHome() async {
    final success = await ApiService.googleSignIn();
    if (!success) return false;

    try {
      final googleDevices = await ApiService.fetchGoogleDevices();
      _devices.addAll(googleDevices);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Google load failed: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> reloadAfterSettingsChange() async {
    await _reloadDevices();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}
