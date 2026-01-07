// lib/services/api_service.dart
import 'dart:convert';
import 'package:flutter/foundation.dart'; // for debugPrint
import 'package:http/http.dart' as http;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/device.dart';

class ApiService {
  // ── Home Assistant Configuration ───────────────────────────────────────
  static String haBaseUrl = 'http://192.168.1.100:8123'; // Default fallback
  static String? haAccessToken;

  static Future<void> loadHAConfig() async {
    final prefs = await SharedPreferences.getInstance();
    haBaseUrl = prefs.getString('ha_base_url') ?? haBaseUrl;
    haAccessToken = prefs.getString('ha_access_token');
  }

  static Future<void> saveHAConfig(String url, String? token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ha_base_url', url.trim());
    if (token != null && token.trim().isNotEmpty) {
      await prefs.setString('ha_access_token', token.trim());
    } else {
      await prefs.remove('ha_access_token');
    }
    haBaseUrl = url.trim();
    haAccessToken = token?.trim();
  }

  static Map<String, String> get haHeaders => {
        if (haAccessToken != null && haAccessToken!.trim().isNotEmpty)
          'Authorization': 'Bearer $haAccessToken',
        'Content-Type': 'application/json',
      };

  static Future<List<Device>> fetchHADevices() async {
    if (haAccessToken == null || haAccessToken!.trim().isEmpty) {
      throw Exception('Home Assistant access token is not configured');
    }

    final uri = Uri.parse('$haBaseUrl/api/states');
    final response = await http
        .get(uri, headers: haHeaders)
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception(
        'Home Assistant API error: ${response.statusCode} - ${response.reasonPhrase}',
      );
    }

    final List<dynamic> states = jsonDecode(response.body);
    const supportedDomains = {'light', 'switch', 'fan', 'cover'};

    return states
        .where((state) {
          final entityId = state['entity_id'] as String?;
          if (entityId == null) return false;
          final domain = entityId.split('.').first;
          return supportedDomains.contains(domain);
        })
        .map((state) => Device.fromHAState(state as Map<String, dynamic>))
        .toList();
  }

  static Future<void> toggleHADevice(Device device) async {
    final service = device.isOn ? 'turn_off' : 'turn_on';
    final payload = jsonEncode({'entity_id': device.entityId});

    final uri = Uri.parse('$haBaseUrl/api/services/${device.serviceDomain}/$service');
    final response = await http.post(
      uri,
      headers: haHeaders,
      body: payload,
    );

    if (response.statusCode >= 300) {
      throw Exception(
        'HA service call failed: ${response.statusCode} - ${response.reasonPhrase}',
      );
    }
  }

  // ── Google Home (updated for google_sign_in ^7.0.0+) ────────────────────
  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  static String? googleAccessToken;

  static bool _isGoogleInitialized = false;

  static Future<void> initGoogleSignIn() async {
    if (_isGoogleInitialized) return;

    try {
      await _googleSignIn.initialize();
      _isGoogleInitialized = true;
      debugPrint('GoogleSignIn initialized successfully');
    } catch (e) {
      debugPrint('GoogleSignIn initialization failed: $e');
      rethrow;
    }
  }

  static Future<bool> googleSignIn() async {
    try {
      await initGoogleSignIn();

      // Interactive sign-in (user must trigger this, e.g. button press)
      final bool signedIn = await _googleSignIn.authenticate();

      if (!signedIn) {
        debugPrint('Google sign-in cancelled or failed');
        return false;
      }

      // Get account and authentication details
      final GoogleSignInAccount? account = await _googleSignIn.signInSilently();
      if (account == null) {
        debugPrint('No signed-in account found after authenticate');
        return false;
      }

      final GoogleSignInAuthentication auth = await account.authentication;
      googleAccessToken = auth.accessToken;

      if (googleAccessToken == null || googleAccessToken!.isEmpty) {
        debugPrint('No access token received');
        return false;
      }

      debugPrint('Google Sign-In successful - token acquired');
      return true;
    } catch (e) {
      debugPrint('Google Sign-In error: $e');
      return false;
    }
  }

  static Future<List<Device>> fetchGoogleDevices() async {
    if (googleAccessToken == null || googleAccessToken!.isEmpty) {
      throw Exception('Not signed in to Google');
    }

    // Placeholder demo data
    await Future.delayed(const Duration(milliseconds: 800));
    return [
      Device(
        entityId: 'google.nest_thermostat.living',
        name: 'Nest Thermostat (Demo)',
        isOn: true,
        domain: 'thermostat',
        room: 'Living Room',
        source: 'google_home',
      ),
      Device(
        entityId: 'google.light.kitchen_main',
        name: 'Kitchen Main Light (Demo)',
        isOn: false,
        domain: 'light',
        room: 'Kitchen',
        source: 'google_home',
      ),
    ];
  }

  static Future<void> toggleGoogleDevice(Device device) async {
    debugPrint('Google Home toggle placeholder: ${device.name} → ${!device.isOn ? "ON" : "OFF"}');
    device.isOn = !device.isOn;
  }
}