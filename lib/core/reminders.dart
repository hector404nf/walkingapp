import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'pipo_voice.dart';
import 'settings.dart';

/// Recordatorios locales (sin servidor). Siempre hay como máximo uno de cada tipo
/// pendiente: se reprograman al abrir la app y cada vez que se leen los pasos.
/// ponytail: si no abres la app, el aviso ya programado sale igual aunque hayas
/// cumplido la meta; reprogramar con una tarea en segundo plano si molesta.
final _plugin = FlutterLocalNotificationsPlugin();
bool _ready = false;

bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

Future<void> _init() async {
  if (_ready || !_supported) return;
  tzdata.initializeTimeZones();
  await _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_walk'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
  );
  _ready = true;
}

/// Pide el permiso de notificaciones. true si quedó concedido.
Future<bool> askReminderPermission() async {
  if (!_supported) return false;
  await _init();
  final android = _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  if (android != null) {
    return await android.requestNotificationsPermission() ?? false;
  }
  final ios = _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();
  return await ios?.requestPermissions(alert: true, sound: true) ?? false;
}

const _details = NotificationDetails(
  android: AndroidNotificationDetails(
    'recordatorios',
    'Recordatorios',
    channelDescription: 'Avisos de Pipo para cumplir tu meta',
    icon: 'ic_stat_walk',
    importance: Importance.high,
    priority: Priority.high,
  ),
  iOS: DarwinNotificationDetails(),
);

Future<void> _at(int id, DateTime when, String body) => _plugin.zonedSchedule(
  id: id,
  title: 'Pipo',
  body: body,
  // Se pasa el instante en UTC: así no hace falta conocer la zona del teléfono.
  scheduledDate: tz.TZDateTime.from(when.toUtc(), tz.UTC),
  notificationDetails: _details,
  androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
);

/// Reprograma los avisos con el estado de hoy.
/// id 1: a la hora elegida (hoy si falta, mañana si ya cumpliste o ya pasó).
/// id 2: racha en riesgo, a las 20:00 de hoy (solo con racha y sin cumplir).
Future<void> syncReminders({
  required Settings settings,
  required int today,
  required int goal,
  required int streak,
}) async {
  if (!_supported) return;
  await _init();
  await _plugin.cancel(id: 1);
  await _plugin.cancel(id: 2);
  if (!settings.remind) return;
  final now = DateTime.now();
  final reached = today >= goal;
  var t = DateTime(now.year, now.month, now.day, settings.remindHour);
  final tomorrow = reached || !t.isAfter(now);
  if (tomorrow) {
    t = DateTime(now.year, now.month, now.day + 1, settings.remindHour);
  }
  await _at(
    1,
    t,
    pipoLine(
      settings.tone,
      PipoMood.behind,
      left: tomorrow ? goal : goal - today,
      day: t,
    ),
  );
  final risk = DateTime(now.year, now.month, now.day, 20);
  if (streak > 0 && !reached && risk.isAfter(now) && settings.remindHour < 20) {
    await _at(
      2,
      risk,
      pipoLine(settings.tone, PipoMood.streakRisk, streak: streak),
    );
  }
}
