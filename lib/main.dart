import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

final FlutterLocalNotificationsPlugin _notifications =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidInit);
  await _notifications.initialize(initSettings);

  runApp(const AmmanTrafficAidApp());
}

class AmmanTrafficAidApp extends StatelessWidget {
  const AmmanTrafficAidApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Amman Traffic Aid',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F172A)),
        useMaterial3: true,
      ),
      home: const PatrolHomeScreen(),
    );
  }
}

enum AlertType { accident, congestion, breakdown, closure }

class TrafficAlert {
  final String id;
  final String street;
  final AlertType type;
  final String note;
  final DateTime createdAt;

  TrafficAlert({
    required this.id,
    required this.street,
    required this.type,
    required this.note,
    required this.createdAt,
  });
}

class PatrolHomeScreen extends StatefulWidget {
  const PatrolHomeScreen({super.key});

  @override
  State<PatrolHomeScreen> createState() => _PatrolHomeScreenState();
}

class _PatrolHomeScreenState extends State<PatrolHomeScreen> {
  final List<String> _streets = const [
    'شارع الأردن',
    'شارع المدينة المنورة',
    'شارع الملك عبدالله الثاني',
    'شفا بدران - الرئيسي',
    'دوار الواحة / الجاردنز',
  ];

  String _selectedStreet = 'شارع الأردن';
  bool _radioBusy = true;
  final List<TrafficAlert> _alerts = [];

  Future<void> _sendLocalNotification(String title, String body) async {
    const androidDetails = AndroidNotificationDetails(
      'traffic_alerts_channel',
      'تنبيهات السير',
      channelDescription: 'تنبيهات فورية للحوادث والأزمات',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);
    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
    );
  }

  Future<void> _addAlert(AlertType type, String note) async {
    final alert = TrafficAlert(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      street: _selectedStreet,
      type: type,
      note: note.trim().isEmpty ? _defaultNote(type) : note.trim(),
      createdAt: DateTime.now(),
    );

    setState(() {
      _alerts.insert(0, alert);
    });

    await _sendLocalNotification(
      '${_typeLabel(type)} - $_selectedStreet',
      alert.note,
    );
  }

  String _typeLabel(AlertType type) {
    switch (type) {
      case AlertType.accident:
        return 'حادث سير';
      case AlertType.congestion:
        return 'أزمة خانقة';
      case AlertType.breakdown:
        return 'تعطل مركبة';
      case AlertType.closure:
        return 'إغلاق مسرب';
    }
  }

  String _defaultNote(AlertType type) {
    switch (type) {
      case AlertType.accident:
        return 'بلاغ فوري أثناء انشغال القناة';
      case AlertType.congestion:
        return 'تباطؤ حاد وتكدس مركبات';
      case AlertType.breakdown:
        return 'مركبة متوقفة تعيق الحركة';
      case AlertType.closure:
        return 'تحويل المسار مؤقتاً';
    }
  }

  void _openCustomAlertDialog() {
    AlertType chosenType = AlertType.accident;
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('إضافة بلاغ سريع'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<AlertType>(
                value: chosenType,
                items: AlertType.values
                    .map(
                      (t) => DropdownMenuItem(
                        value: t,
                        child: Text(_typeLabel(t)),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setDialogState(() => chosenType = val);
                },
                decoration: const InputDecoration(labelText: 'نوع البلاغ'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'ملاحظة مختصرة (اختياري)',
                  hintText: 'مثال: قرب الإشارة الضوئية',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await _addAlert(chosenType, controller.text);
              },
              child: const Text('إرسال وتنبيه'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final streetAlerts =
        _alerts.where((a) => a.street == _selectedStreet).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Amman Traffic Aid'),
          actions: [
            IconButton(
              tooltip: 'حالة اللاسلكي',
              onPressed: () => setState(() => _radioBusy = !_radioBusy),
              icon: Icon(
                _radioBusy ? Icons.wifi_tethering_error : Icons.wifi_tethering,
                color: _radioBusy ? Colors.amber : Colors.greenAccent,
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openCustomAlertDialog,
          icon: const Icon(Icons.add_alert),
          label: const Text('بلاغ جديد'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'الشارع قيد المراقبة',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Chip(
                            label: Text(
                              _radioBusy ? 'اللاسلكي مشغول' : 'القناة متاحة',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: _selectedStreet,
                        items: _streets
                            .map(
                              (s) => DropdownMenuItem(value: s, child: Text(s)),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedStreet = val);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () => _addAlert(AlertType.accident, ''),
                    icon: const Icon(Icons.car_crash),
                    label: const Text('حادث'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _addAlert(AlertType.congestion, ''),
                    icon: const Icon(Icons.traffic),
                    label: const Text('أزمة'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _addAlert(AlertType.breakdown, ''),
                    icon: const Icon(Icons.build),
                    label: const Text('تعطل'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => _addAlert(AlertType.closure, ''),
                    icon: const Icon(Icons.block),
                    label: const Text('إغلاق'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'البلاغات النشطة على $_selectedStreet (${streetAlerts.length})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: streetAlerts.isEmpty
                    ? const Center(
                        child: Text('لا توجد بلاغات مسجلة على هذا الشارع حالياً'),
                      )
                    : ListView.separated(
                        itemCount: streetAlerts.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (ctx, i) {
                          final item = streetAlerts[i];
                          final timeStr =
                              '${item.createdAt.hour.toString().padLeft(2, '0')}:${item.createdAt.minute.toString().padLeft(2, '0')}';
                          return ListTile(
                            tileColor: Theme.of(ctx)
                                .colorScheme
                                .surfaceContainerHighest,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            leading: const Icon(Icons.warning_amber_rounded),
                            title: Text('${_typeLabel(item.type)} • $timeStr'),
                            subtitle: Text(item.note),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () {
                                setState(() => _alerts.remove(item));
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
