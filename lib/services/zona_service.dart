import 'dart:typed_data';

import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../models/models.dart';

/// All backend calls live here. Methods map 1:1 onto the schema in
/// supabase/schema.sql. Remember: the privacy rules are enforced by RLS on
/// the database — this layer is just the convenient client API.
class ZonaService {
  ZonaService._();
  static final ZonaService instance = ZonaService._();

  SupabaseClient get _db => Supabase.instance.client;
  String? get currentUserId => _db.auth.currentUser?.id;

  // ---- Auth ----------------------------------------------------------------

  Future<void> signInWithGoogle() async {
    // Native Google sign-in flow feeding Supabase. See google_sign_in setup.
    await _db.auth.signInWithOAuth(
      OAuthProvider.google,
      // For mobile deep-linking; configure the redirect in Supabase + native.
      redirectTo: 'io.zona.app://login-callback',
    );
  }

  Future<void> signOut() => _db.auth.signOut();

  // ---- Profile -------------------------------------------------------------

  Future<MyProfile?> myProfile() async {
    final id = currentUserId;
    if (id == null) return null;
    final row =
        await _db.from('profiles').select().eq('id', id).maybeSingle();
    return row == null ? null : MyProfile.fromMap(row);
  }

  Future<void> upsertProfile({
    required String displayName,
    String? gender,
    String? bio,
    String allowRequestsFrom = 'anyone',
  }) async {
    final id = currentUserId!;
    await _db.from('profiles').upsert({
      'id': id,
      'display_name': displayName,
      'gender': gender,
      'bio': bio,
      'allow_requests_from': allowRequestsFrom,
    });
  }

  /// Uploads a profile photo to Storage and saves its public URL.
  Future<String> uploadPhoto(Uint8List bytes) async {
    final id = currentUserId!;
    final path = '$id/profile.jpg';
    await _db.storage.from('photos').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'),
        );
    final url = _db.storage.from('photos').getPublicUrl(path);
    await _db.from('profiles').update({'photo_url': url}).eq('id', id);
    return url;
  }

  // ---- Location ------------------------------------------------------------

  /// Saves the user's current GPS position so others can discover them nearby.
  Future<void> updateMyLocation() async {
    final pos = await Geolocator.getCurrentPosition();
    // PostGIS expects a geography point: POINT(lon lat).
    await _db.rpc('set_my_location', params: {
      'lon': pos.longitude,
      'lat': pos.latitude,
    });
  }

  // ---- Discovery -----------------------------------------------------------

  Future<List<NearbyUser>> discoverNearby({double radiusMeters = 5000}) async {
    final rows = await _db.rpc('discover_nearby', params: {
      'radius_m': radiusMeters,
    }) as List<dynamic>;
    return rows
        .map((r) => NearbyUser.fromMap(r as Map<String, dynamic>))
        .toList();
  }

  // ---- Requests ------------------------------------------------------------

  Future<void> sendRequest(String receiverId) async {
    await _db.from('requests').insert({
      'sender_id': currentUserId,
      'receiver_id': receiverId,
    });
  }

  /// Requests I have received and not yet answered.
  Future<List<ConnectionRequest>> incomingRequests() async {
    final rows = await _db
        .from('requests')
        .select()
        .eq('receiver_id', currentUserId!)
        .eq('status', 'pending') as List<dynamic>;
    return rows
        .map((r) => ConnectionRequest.fromMap(r as Map<String, dynamic>))
        .toList();
  }

  /// Decline a request (sender gets nothing).
  Future<void> declineRequest(String requestId) async {
    await _db.from('requests').update({
      'status': 'declined',
      'responded_at': DateTime.now().toIso8601String(),
    }).eq('id', requestId);
  }

  /// Accept a request and reveal the chosen fields. This is the consent step:
  /// the receiver picks [revealName], which [socialIds], and whether to grant
  /// the [greenCard] (open chat).
  Future<Reveal> acceptRequest({
    required ConnectionRequest request,
    required bool revealName,
    required List<String> socialIds,
    required bool greenCard,
  }) async {
    // 1. mark request accepted
    await _db.from('requests').update({
      'status': 'accepted',
      'responded_at': DateTime.now().toIso8601String(),
    }).eq('id', request.id);

    // 2. create the reveal (receiver is the one accepting)
    final revealRow = await _db
        .from('reveals')
        .insert({
          'request_id': request.id,
          'receiver_id': request.receiverId,
          'sender_id': request.senderId,
          'reveal_name': revealName,
          'green_card': greenCard,
        })
        .select()
        .single();

    final reveal = Reveal.fromMap(revealRow);

    // 3. attach the specific socials she chose to share
    if (socialIds.isNotEmpty) {
      await _db.from('reveal_socials').insert([
        for (final sid in socialIds)
          {'reveal_id': reveal.id, 'social_id': sid},
      ]);
    }
    return reveal;
  }

  /// Receiver edits/revokes a reveal later (e.g. unmatch).
  Future<void> revokeReveal(String revealId) async {
    await _db.from('reveals').update({
      'revoked_at': DateTime.now().toIso8601String(),
    }).eq('id', revealId);
  }

  // ---- Socials -------------------------------------------------------------

  Future<List<Social>> mySocials() async {
    final rows = await _db
        .from('socials')
        .select()
        .eq('profile_id', currentUserId!) as List<dynamic>;
    return rows.map((r) => Social.fromMap(r as Map<String, dynamic>)).toList();
  }

  Future<void> addSocial(String platform, String handle) async {
    await _db.from('socials').insert({
      'profile_id': currentUserId,
      'platform': platform,
      'handle': handle,
    });
  }

  // ---- Chat (only works when green_card granted; enforced by RLS) ----------

  Stream<List<Message>> messageStream(String revealId) {
    return _db
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('reveal_id', revealId)
        .order('created_at')
        .map((rows) =>
            rows.map((r) => Message.fromMap(r)).toList());
  }

  Future<void> sendMessage(String revealId, String body) async {
    await _db.from('messages').insert({
      'reveal_id': revealId,
      'sender_id': currentUserId,
      'body': body,
    });
  }

  // ---- Safety --------------------------------------------------------------

  Future<void> blockUser(String userId) async {
    await _db.from('blocks').insert({
      'blocker_id': currentUserId,
      'blocked_id': userId,
    });
  }

  Future<void> reportUser({
    required String reportedId,
    String? requestId,
    String? reason,
  }) async {
    await _db.from('reports').insert({
      'reporter_id': currentUserId,
      'reported_id': reportedId,
      'request_id': requestId,
      'reason': reason,
    });
  }
}
