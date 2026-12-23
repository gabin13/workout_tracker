import 'dart:io';

import 'package:health/health.dart';

class HealthService {
  final Health _health = Health();

  // Types de données demandés depuis Apple Santé / Google Health Connect
  final List<HealthDataType> types = [
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
  ];

  // Permissions (Lecture seule ici selon la demande)
  List<HealthDataAccess> get permissions => types.map((e) => HealthDataAccess.READ).toList();

  Future<bool> requestPermissions() async {
    try {
      // Health Connect est intégré à Android 14+, mais sur Android 9 à 13
      // l'utilisateur doit installer l'app "Health Connect". On le redirige
      // vers le Play Store puis on retourne false (écran non autorisé).
      if (Platform.isAndroid && !await _health.isHealthConnectAvailable()) {
        await _health.installHealthConnect();
        return false;
      }
      return await _health.requestAuthorization(types, permissions: permissions);
    } catch (e) {
      print('Erreur Health Permissions: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> fetchHealthData() async {
    final now = DateTime.now();
    // On veut les données d'aujourd'hui depuis minuit
    final midnight = DateTime(now.year, now.month, now.day);

    try {
      // 1. Pas (Aujourd'hui)
      int? steps = await _health.getTotalStepsInInterval(midnight, now);

      // 2. Calories (Aujourd'hui)
      List<HealthDataPoint> caloriesData = await _health.getHealthDataFromTypes(
        types: [HealthDataType.ACTIVE_ENERGY_BURNED],
        startTime: midnight,
        endTime: now,
      );
      
      double totalCalories = 0;
      for (var p in caloriesData) {
        double val = 0.0;
        if (p.value is NumericHealthValue) {
          val = (p.value as NumericHealthValue).numericValue.toDouble();
        } else {
          val = double.tryParse(p.value.toString()) ?? 0.0;
        }
        totalCalories += val;
      }

      print('--- FETCH TODAY CALORIES : $totalCalories ---');

      return {
        'steps': steps ?? 0,
        'calories': totalCalories.toInt(),
      };
    } catch (e) {
      print('Erreur Fetch Health: $e');
      return {
        'steps': 0,
        'calories': 0,
      };
    }
  }

  // Récupération de l'historique des Pas et Calories pour les graphiques (Ex: 7 derniers jours)
  Future<Map<String, List<Map<String, dynamic>>>> fetchWeeklyHistory() async {
    try {
      final now = DateTime.now();
      final lastWeek = now.subtract(const Duration(days: 6));
      final midnightLastWeek = DateTime(lastWeek.year, lastWeek.month, lastWeek.day);

      List<HealthDataPoint> data = await _health.getHealthDataFromTypes(
        types: types,
        startTime: midnightLastWeek,
        endTime: now,
      );

      // Agréger les données par jour
      Map<String, double> dailySteps = {};
      Map<String, double> dailyCals = {};

      for (var p in data) {
        double val = 0.0;
        if (p.value is NumericHealthValue) {
          val = (p.value as NumericHealthValue).numericValue.toDouble();
        } else {
          val = double.tryParse(p.value.toString()) ?? 0.0;
        }

        final dateKey = "${p.dateFrom.year}-${p.dateFrom.month.toString().padLeft(2, '0')}-${p.dateFrom.day.toString().padLeft(2, '0')}";

        if (p.type == HealthDataType.STEPS) {
          dailySteps[dateKey] = (dailySteps[dateKey] ?? 0) + val;
        } else if (p.type == HealthDataType.ACTIVE_ENERGY_BURNED) {
          dailyCals[dateKey] = (dailyCals[dateKey] ?? 0) + val;
        }
      }

      // Convertir en format facile pour fl_chart
      List<Map<String, dynamic>> stepList = [];
      List<Map<String, dynamic>> calList = [];

      for (int i = 0; i < 7; i++) {
        final date = midnightLastWeek.add(Duration(days: i));
        final dateKey = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
        
        stepList.add({'date': date, 'value': dailySteps[dateKey] ?? 0.0});
        calList.add({'date': date, 'value': dailyCals[dateKey] ?? 0.0});
      }

      return {
        'steps': stepList,
        'calories': calList,
      };
    } catch (e) {
      return {'steps': [], 'calories': []};
    }
  }

  // --- Nouvelles Méthodes Phase 12 ---

  Future<List<Map<String, dynamic>>> getStepsForWeek(DateTime startOfWeek) async {
    return _getDataForWeek(startOfWeek, HealthDataType.STEPS);
  }

  Future<List<Map<String, dynamic>>> getCaloriesForWeek(DateTime startOfWeek) async {
    return _getDataForWeek(startOfWeek, HealthDataType.ACTIVE_ENERGY_BURNED);
  }

  Future<List<Map<String, dynamic>>> _getDataForWeek(DateTime startOfWeek, HealthDataType type) async {
    try {
      final endOfWeek = startOfWeek.add(const Duration(days: 7));
      final now = DateTime.now();
      // On s'assure d'avoir toute la journée (jusqu'à la fin de la veille de "startOfWeek + 7 jours")
      final endTime = endOfWeek.isAfter(now) ? now : endOfWeek;

      print('--- FETCH API ($type) from $startOfWeek to $endTime ---');

      List<HealthDataPoint> data = await _health.getHealthDataFromTypes(
        types: [type],
        startTime: startOfWeek,
        endTime: endTime,
      );

      Map<String, double> dailyData = {};

      for (var p in data) {
        double val = 0.0;
        if (p.value is NumericHealthValue) {
          val = (p.value as NumericHealthValue).numericValue.toDouble();
        } else {
          val = double.tryParse(p.value.toString()) ?? 0.0;
        }

        final dateKey = "${p.dateFrom.year}-${p.dateFrom.month.toString().padLeft(2, '0')}-${p.dateFrom.day.toString().padLeft(2, '0')}";
        dailyData[dateKey] = (dailyData[dateKey] ?? 0) + val;
      }
      
      print('--- RAW DATA GROUPED ($type) ---');
      print(dailyData);

      List<Map<String, dynamic>> resultList = [];
      for (int i = 0; i < 7; i++) {
        final date = startOfWeek.add(Duration(days: i));
        final dateKey = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
        resultList.add({'date': date, 'value': dailyData[dateKey] ?? 0.0});
      }

      print('--- FINAL RESULT LIST ($type) ---');
      print(resultList);

      return resultList;
    } catch (e) {
      // Retourne une liste vide de 7 jours en cas d'erreur ou d'absence de données pour éviter des crashes
      List<Map<String, dynamic>> emptyList = [];
      for (int i = 0; i < 7; i++) {
        emptyList.add({'date': startOfWeek.add(Duration(days: i)), 'value': 0.0});
      }
      return emptyList;
    }
  }
}
