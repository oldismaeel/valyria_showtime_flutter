import 'dart:convert';

import 'package:flutter/services.dart'; // ADD THIS IMPORT
import 'package:shared_preferences/shared_preferences.dart';

import 'Home.dart';
import 'main.dart';

class WidgetDataService {
  static const String _widgetDataKey = 'widget_data';
  static const String _lastUpdateKey = 'last_update';

  // Method channel to communicate with Android
  static const platform = MethodChannel('com.example.valyriashow/widget');

  static Future<void> updateWidgetDataInPrefs(List<WidgetItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Clear previous widget data
      for (int i = 0; i < 8; i++) {
        await prefs.remove('item_${i}_title');
        await prefs.remove('item_${i}_subtitle'); // NEW
        await prefs.remove('item_${i}_image');
      }

      // Save items
      for (int i = 0; i < items.length && i < 8; i++) {
        await prefs.setString('item_${i}_title', items[i].text);
        await prefs.setString('item_${i}_subtitle', items[i].desc); // NEW

        String imageUrl = items[i].imageUrl;
        if (imageUrl.isEmpty) {
          imageUrl = DEF_POSTER;
        }
        await prefs.setString('item_${i}_image', imageUrl);
      }

      await prefs.setString('widget_item_count',
          (items.length > 8 ? 8 : items.length).toString());
      await prefs.setString('widget_last_update',
          DateTime.now().millisecondsSinceEpoch.toString());

      print(
          '✅ Widget data updated with ${items.length} items, subtitles and images');
    } catch (e) {
      print('❌ Error updating widget data in prefs: $e');
    }
  }

  static Future<void> initializeDefaultData() async {
    final prefs = await SharedPreferences.getInstance();
    final existingData = prefs.getStringList(_widgetDataKey);

    if (existingData == null || existingData.isEmpty) {
      final defaultItems = [
        WidgetItem(
          text: 'Valyria Showtime',
          imageUrl: DEF_POSTER,
          desc: '',
        ),
        WidgetItem(
          text: 'Trending Now',
          imageUrl: PREPOSTER300 + '/default_trending.jpg',
          desc: '',
        ),
        WidgetItem(
          text: 'Top Rated',
          imageUrl: PREPOSTER300 + '/default_top.jpg',
          desc: '',
        ),
      ];
      await saveWidgetData(defaultItems);
      await updateWidgetDataInPrefs(defaultItems);
    }
  }

  static Future<void> saveWidgetData(List<WidgetItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final List<String> jsonList = items.map((WidgetItem item) {
        return json.encode(item.toJson());
      }).toList();

      await prefs.setStringList(_widgetDataKey, jsonList);
      await prefs.setString(_lastUpdateKey, DateTime.now().toString());

      print('✅ Saved ${items.length} items to SharedPreferences');
    } catch (e) {
      print('❌ Error saving widget data: $e');
    }
  }

  // FIXED: Make this method static
  static Future<void> addWidgetItem(List<WidgetItem> widgetitems) async {
    await WidgetDataService.saveWidgetData(widgetitems);
    await WidgetDataService.updateWidgetDataInPrefs(widgetitems);

    // TRIGGER WIDGET UPDATE
    await _triggerWidgetUpdate();

    print("✅ Item added to widget and update triggered!");
  }

  static Future<List<WidgetItem>> getWidgetData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String>? jsonList = prefs.getStringList(_widgetDataKey);

      if (jsonList == null || jsonList.isEmpty) {
        return [
          WidgetItem(
            text: 'Valyria Showtime',
            imageUrl: DEF_POSTER,
            desc: "no Description",
          ),
          WidgetItem(
            text: 'Add your favorites',
            imageUrl: '$PREPOSTER300/default1.jpg',
            desc: 'no Description',
          ),
        ];
      }

      return jsonList.map((jsonString) {
        try {
          final Map<String, dynamic> jsonMap = json.decode(jsonString);
          return WidgetItem.fromJson(jsonMap);
        } catch (e) {
          print('❌ Error parsing item: $e');
          return WidgetItem(text: 'Error loading', imageUrl: '', desc: '');
        }
      }).toList();
    } catch (e) {
      print('❌ Error loading widget data: $e');
      return [];
    }
  }

  // NEW METHOD: Trigger widget update via MethodChannel
  static Future<void> _triggerWidgetUpdate() async {
    try {
      await platform.invokeMethod('updateWidget');
      print('✅ Widget update triggered');
    } on PlatformException catch (e) {
      print('❌ Failed to trigger widget update: ${e.message}');
    } catch (e) {
      print('❌ Error triggering widget update: $e');
    }
  }

// NEW METHOD: Manual refresh that can be called from UI
}
