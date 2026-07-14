import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/business_profile.dart';

class BusinessProfileService {
  static const String _profileKey = 'businessos_business_profile';

  BusinessProfile? _profile;

  BusinessProfile? get profile => _profile;

  String? get businessName => _profile?.businessName;

  Future<void> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();

    final json = prefs.getString(_profileKey);

    if (json == null) return;

    final Map<String, dynamic> data = jsonDecode(json);

    _profile = BusinessProfile(
      businessName: data['businessName'] as String,
      ownerName: data['ownerName'] as String?,
      industry: data['industry'] as String?,
      createdAt: DateTime.parse(data['createdAt'] as String),
      updatedAt: DateTime.parse(data['updatedAt'] as String),
    );
  }

  Future<void> saveProfile(BusinessProfile profile) async {
    _profile = profile;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _profileKey,
      jsonEncode({
        'businessName': profile.businessName,
        'ownerName': profile.ownerName,
        'industry': profile.industry,
        'createdAt': profile.createdAt.toIso8601String(),
        'updatedAt': profile.updatedAt.toIso8601String(),
      }),
    );
  }

  Future<void> clearProfile() async {
    _profile = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileKey);
  }
}
