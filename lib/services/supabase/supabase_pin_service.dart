import 'dart:math';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:jio_leh/models/nearby_place.dart';
import 'package:jio_leh/models/place.dart';
import 'package:jio_leh/models/user_inserted_pin.dart';
import 'package:jio_leh/services/auth_service.dart';
import 'package:jio_leh/services/pin_service.dart';
import 'package:jio_leh/services/photo_tagging_service.dart';
import 'package:jio_leh/services/sentiment_service.dart';

import 'package:jio_leh/models/point_transaction.dart';
import 'package:jio_leh/services/points_service.dart';

/// The real [PinService] used in production, backed by Supabase.
class SupabasePinService extends PinService {
  SupabasePinService({required SupabaseClient client, required this.auth, required this.points, required this.photoTagging, required this.sentiment})
    : _supabase = client;

  final AuthService auth;
  final PointsService points;
  final PhotoTaggingService photoTagging;
  final SentimentService sentiment;
  final SupabaseClient _supabase;

  static const _placesTable = 'places';
  static const _userPinsTable = 'user_pins';
  static const _photoBucket = 'pin-photos';

  static const _placeColumns =
      'id, name, latitude, longitude, pin_count, category, '
      'user_pins!inner(id, user_id, place_id, custom_name, emoji, ratings, '
      'reviews, photo_paths, ai_tags, is_private, sentiment_label, '
      'sentiment_score)';

  @override
  Future<void> saveUserInsertedPin(
    UserInsertedPin pin,
    List<XFile> photos, {
    String? existingPlaceId,
  }) async {
    if (photos.length > 3) {
      throw Exception('Cannot upload more than 3 photos per pin');
    }

    final userId = auth.getCurrentUserId();
    var placeId = existingPlaceId;
    var weCreatedThePlace = false;
    String? pinId;
    final uploadedPaths = <String>[];

    try {
      if (placeId == null && pin.provider != null) {
        final existingPlace = await _supabase
            .from(_placesTable)
            .select('id')
            .eq('provider', pin.provider!)
            .eq('provider_place_id', pin.providerPlaceId!)
            .maybeSingle();

        placeId = existingPlace?['id'] as String?;
      }

      if (placeId == null) {
        final insertedPlace = await _supabase
            .from(_placesTable)
            .insert(pin.placeToMap(userId))
            .select('id')
            .single();

        placeId = insertedPlace['id'] as String;
        weCreatedThePlace = true;
      }

      final insertedPin = await _supabase
          .from(_userPinsTable)
          .insert(pin.pinToMap(userId, placeId))
          .select('id')
          .single();

      pinId = insertedPin['id'] as String;

      final allTags = <String>{};

      for (var index = 0; index < photos.length; index++) {
        final photo = photos[index];
        final bytes = await photo.readAsBytes();
        final extension = _extensionFor(photo);
        final path = '$userId/$pinId/photo_${index + 1}.$extension';

        await _supabase.storage
            .from(_photoBucket)
            .uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(
                contentType: _contentTypeFor(photo, extension),
                upsert: false,
              ),
            );

        uploadedPaths.add(path);
        allTags.addAll(await photoTagging.tagPhoto(bytes));
      }

      if (uploadedPaths.isNotEmpty) {
        await _supabase
            .from(_userPinsTable)
            .update({'photo_paths': uploadedPaths})
            .eq('id', pinId);
      }

      if (allTags.isNotEmpty) {
        try {
          await _supabase
              .from(_userPinsTable)
              .update({'ai_tags': allTags.toList()})
              .eq('id', pinId);
        } catch (_) {
          // Tags are enrichment, not critical — the pin itself already saved.
        }
      }

      final reviewText = pin.review?.trim() ?? '';
      if (reviewText.isNotEmpty) {
        final sentimentResult = await sentiment.classify(reviewText);
        if (sentimentResult != null) {
          try {
            await _supabase
                .from(_userPinsTable)
                .update({
                  'sentiment_label': sentimentResult.label,
                  'sentiment_score': sentimentResult.score,
                })
                .eq('id', pinId);
          } catch (_) {
            // Sentiment is enrichment, not critical — the pin itself already saved.
          }
        }
      }

      await _awardPinPoints(pinId, uploadedPaths.length);
    } catch (error) {
      if (uploadedPaths.isNotEmpty) {
        try {
          await _supabase.storage.from(_photoBucket).remove(uploadedPaths);
        } catch (_) {
          // Preserve the original save error.
        }
      }

      if (pinId != null) {
        try {
          await _supabase.from(_userPinsTable).delete().eq('id', pinId);
        } catch (_) {
          // Preserve the original save error.
        }
      }

      if (placeId != null && weCreatedThePlace) {
        try {
          await _supabase.from(_placesTable).delete().eq('id', placeId);
        } catch (_) {
          // Preserve the original save error.
        }
      }

      if (error is PostgrestException &&
          isDuplicatePinError(errorCode: error.code)) {
        throw const DuplicatePinException();
      }
      rethrow;
    }
  }

  @override
  Future<List<Place>> loadPlacesNearLocation({
    required double latitude,
    required double longitude,
    double radiusKm = 1,
  }) async {
    final latDelta = radiusKm / 111.0;
    final lngDelta = radiusKm / (111.0 * cos(latitude * pi / 180));

    final rows = await _supabase
        .from(_placesTable)
        .select(_placeColumns)
        .gte('latitude', latitude - latDelta)
        .lte('latitude', latitude + latDelta)
        .gte('longitude', longitude - lngDelta)
        .lte('longitude', longitude + lngDelta);

    return rows
        .map(Place.fromMap)
        .where(
          (place) =>
              _distanceKm(
                latitude,
                longitude,
                place.latitude,
                place.longitude,
              ) <=
              radiusKm,
        )
        .toList();
  }

  @override
  Future<List<Place>> loadPlacesInBounds({
    required double west,
    required double south,
    required double east,
    required double north,
  }) async {
    final rows = await _supabase
        .from(_placesTable)
        .select(_placeColumns)
        .gte('latitude', south)
        .lte('latitude', north)
        .gte('longitude', west)
        .lte('longitude', east);

    return rows.map(Place.fromMap).toList();
  }

  @override
  Future<Place?> findPlaceByProvider({
    required String provider,
    required String providerPlaceId,
  }) async {
    final row = await _supabase
        .from(_placesTable)
        .select(_placeColumns)
        .eq('provider', provider)
        .eq('provider_place_id', providerPlaceId)
        .maybeSingle();

    return row == null ? null : Place.fromMap(row);
  }

  @override
  Future<String> getOrCreateProviderPlaceId(
    NearbyPlace place, {
    String provider = 'google',
  }) async {
    // A lean lookup on purpose: _placeColumns inner-joins user_pins, which would hide provider places that have no pins yet.
    final existing = await _supabase
        .from(_placesTable)
        .select('id')
        .eq('provider', provider)
        .eq('provider_place_id', place.placeId)
        .maybeSingle();
    if (existing != null) return existing['id'] as String;

    final inserted = await _supabase
        .from(_placesTable)
        .insert({
          'name': place.name,
          'latitude': place.latitude,
          'longitude': place.longitude,
          'created_by': auth.getCurrentUserId(),
          'source': 'provider',
          'status': 'approved',
          'provider': provider,
          'provider_place_id': place.placeId,
        })
        .select('id')
        .single();
    return inserted['id'] as String;
  }

  @override
  Future<List<String>> createPhotoUrls(List<String> photoPaths) async {
    return Future.wait(
      photoPaths.map(
        (path) =>
            _supabase.storage.from(_photoBucket).createSignedUrl(path, 3600),
      ),
    );
  }

  @override
  Future<List<Place>> loadPlacesPinnedByUser(String userId) async {
    final rows = await _supabase
        .from(_placesTable)
        .select(_placeColumns)
        .eq('user_pins.user_id', userId)
        .order('created_at', referencedTable: 'user_pins', ascending: false);

    return rows.map(Place.fromMap).toList();
  }

  @override
  Future<Place?> loadPlaceById(String placeId) async {
    // Left-joins user_pins (unlike _placeColumns' inner join), so a place with no visible pins still resolves.
    final row = await _supabase
        .from(_placesTable)
        .select(
          'id, name, latitude, longitude, pin_count, category, '
          'user_pins(id, user_id, place_id, custom_name, emoji, ratings, '
          'reviews, photo_paths, is_private, sentiment_label, '
          'sentiment_score)',
        )
        .eq('id', placeId)
        .maybeSingle();

    return row == null ? null : Place.fromMap(row);
  }

  @override
  Future<void> classifyUnclassifiedReviews() async {
    try {
      final userId = auth.getCurrentUserId();
      final rows = await _supabase
          .from(_userPinsTable)
          .select('id, reviews')
          .eq('user_id', userId)
          .not('reviews', 'is', null)
          .neq('reviews', '')
          .isFilter('sentiment_label', null);

      for (final row in rows) {
        final result = await sentiment.classify(row['reviews'] as String);
        if (result == null) return;

        await _supabase
            .from(_userPinsTable)
            .update({
              'sentiment_label': result.label,
              'sentiment_score': result.score,
            })
            .eq('id', row['id'] as String);
      }
    } catch (_) {
      // Best-effort sweep the next app open tries again.
    }
  }

  @override
  Future<void> deleteOwnPin(String pinId) async {
    final userId = auth.getCurrentUserId();

    // Read the photo paths before the row goes, or there is no way left to
    // find the files. Matching on user_id as well as id keeps the delete from
    // depending on row-level security alone.
    final row = await _supabase
        .from(_userPinsTable)
        .select('photo_paths')
        .eq('id', pinId)
        .eq('user_id', userId)
        .maybeSingle();

    if (row == null) return;

    await _supabase
        .from(_userPinsTable)
        .delete()
        .eq('id', pinId)
        .eq('user_id', userId);

    final photoPaths = ((row['photo_paths'] as List<dynamic>?) ?? const [])
        .map((path) => path.toString())
        .toList();

    if (photoPaths.isEmpty) return;

    try {
      await _supabase.storage.from(_photoBucket).remove(photoPaths);
    } catch (_) {
      // The pin is already gone, which is what the user asked for. Leftover
      // files are unreachable without the row that named them.
    }
  }

  // Points are a bonus, not a critical path — award best-effort so a
  // points-write hiccup never fails an otherwise-successful pin save.
  Future<void> _awardPinPoints(String pinId, int photoCount) async {
    try {
      await points.awardPoints(
        reason: PointReason.pinCreated,
        referenceId: pinId,
      );
      if (photoCount > 0) {
        await points.awardPoints(
          reason: PointReason.photoUploaded,
          referenceId: pinId,
          count: photoCount,
        );
      }
    } catch (_) {
      // Ignore — the pin itself already saved successfully.
    }
  }

  String _extensionFor(XFile photo) {
    final fileName = photo.name.toLowerCase();
    final dotIndex = fileName.lastIndexOf('.');

    if (dotIndex == -1) return 'jpg';

    final extension = fileName.substring(dotIndex + 1);

    const allowedExtensions = {'jpg', 'jpeg', 'png', 'webp', 'heic', 'heif'};

    return allowedExtensions.contains(extension) ? extension : 'jpg';
  }

  String _contentTypeFor(XFile photo, String extension) {
    if (photo.mimeType != null) {
      return photo.mimeType!;
    }

    return switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'heic' => 'image/heic',
      'heif' => 'image/heif',
      _ => 'image/jpeg',
    };
  }

  double _distanceKm(double lat1, double lng1, double lat2, double lng2) {
    const earthRadiusKm = 6371.0;

    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);

    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLng / 2) *
            sin(dLng / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadiusKm * c;
  }

  double _toRadians(double degrees) {
    return degrees * pi / 180;
  }
}

bool isDuplicatePinError({required String? errorCode}) {
  const duplicateCode = '23505';
  return errorCode == duplicateCode;
}
