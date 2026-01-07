class Device {
  /// Unique identifier (entity_id for HA, custom for Google)
  final String entityId;

  /// Display name
  final String name;

  /// Current on/off state
  bool isOn;

  /// Type/domain (light, switch, thermostat, ...)
  final String domain;

  /// Room/area (from HA attributes or Google structure)
  final String? room;

  /// Source backend ('home_assistant', 'google_home', ...)
  final String source;

  Device({
    required this.entityId,
    required this.name,
    this.isOn = false,
    required this.domain,
    this.room,
    required this.source,
  });

  factory Device.fromHAState(Map<String, dynamic> state) {
    final entityId = state['entity_id'] as String;
    final domain = entityId.split('.').first;
    final attributes = state['attributes'] as Map<String, dynamic>? ?? {};

    final friendlyName = attributes['friendly_name'] as String?;
    final name =
        friendlyName ??
        entityId
            .split('.')
            .last
            .replaceAll('_', ' ')
            .split(' ')
            .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
            .join(' ');

    return Device(
      entityId: entityId,
      name: name,
      isOn: state['state'] == 'on',
      domain: domain,
      room: attributes['area'] as String?,
      source: 'home_assistant',
    );
  }

  String get serviceDomain => domain; // HA uses domain for services

  @override
  String toString() =>
      'Device($entityId - $name - $source - ${room ?? "No room"} - ${isOn ? "ON" : "OFF"})';
}
