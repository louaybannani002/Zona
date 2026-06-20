/// Data models mirroring the Supabase tables in supabase/schema.sql.
/// Only fields the client cares about are mapped.

/// A nearby person as returned by the `discover_nearby` RPC.
/// Deliberately photo-only — NO name, NO socials. Privacy by design.
class NearbyUser {
  final String id;
  final String? photoUrl;
  final bool photoVerified;
  final String? gender;
  final double distanceMeters;

  NearbyUser({
    required this.id,
    required this.photoUrl,
    required this.photoVerified,
    required this.gender,
    required this.distanceMeters,
  });

  factory NearbyUser.fromMap(Map<String, dynamic> m) => NearbyUser(
        id: m['id'] as String,
        photoUrl: m['photo_url'] as String?,
        photoVerified: (m['photo_verified'] as bool?) ?? false,
        gender: m['gender'] as String?,
        distanceMeters: (m['distance_m'] as num?)?.toDouble() ?? 0,
      );

  String get distanceLabel {
    if (distanceMeters < 1000) return '${distanceMeters.round()} m away';
    return '${(distanceMeters / 1000).toStringAsFixed(1)} km away';
  }
}

/// The signed-in user's own full profile.
class MyProfile {
  final String id;
  final String displayName;
  final String? gender;
  final String? photoUrl;
  final bool photoVerified;
  final String? bio;
  final String allowRequestsFrom; // 'anyone' | 'male' | 'female' | 'none'

  MyProfile({
    required this.id,
    required this.displayName,
    required this.gender,
    required this.photoUrl,
    required this.photoVerified,
    required this.bio,
    required this.allowRequestsFrom,
  });

  factory MyProfile.fromMap(Map<String, dynamic> m) => MyProfile(
        id: m['id'] as String,
        displayName: (m['display_name'] as String?) ?? '',
        gender: m['gender'] as String?,
        photoUrl: m['photo_url'] as String?,
        photoVerified: (m['photo_verified'] as bool?) ?? false,
        bio: m['bio'] as String?,
        allowRequestsFrom: (m['allow_requests_from'] as String?) ?? 'anyone',
      );
}

/// One of the current user's social accounts (private until revealed).
class Social {
  final String id;
  final String platform;
  final String handle;

  Social({required this.id, required this.platform, required this.handle});

  factory Social.fromMap(Map<String, dynamic> m) => Social(
        id: m['id'] as String,
        platform: m['platform'] as String,
        handle: m['handle'] as String,
      );
}

/// A connection request between two users.
class ConnectionRequest {
  final String id;
  final String senderId;
  final String receiverId;
  final String status; // pending | accepted | declined

  ConnectionRequest({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.status,
  });

  factory ConnectionRequest.fromMap(Map<String, dynamic> m) =>
      ConnectionRequest(
        id: m['id'] as String,
        senderId: m['sender_id'] as String,
        receiverId: m['receiver_id'] as String,
        status: m['status'] as String,
      );
}

/// What the receiver chose to share when accepting (the reveal).
class Reveal {
  final String id;
  final String requestId;
  final String receiverId;
  final String senderId;
  final bool revealName;
  final bool greenCard; // chat opened
  final bool revoked;

  Reveal({
    required this.id,
    required this.requestId,
    required this.receiverId,
    required this.senderId,
    required this.revealName,
    required this.greenCard,
    required this.revoked,
  });

  factory Reveal.fromMap(Map<String, dynamic> m) => Reveal(
        id: m['id'] as String,
        requestId: m['request_id'] as String,
        receiverId: m['receiver_id'] as String,
        senderId: m['sender_id'] as String,
        revealName: (m['reveal_name'] as bool?) ?? false,
        greenCard: (m['green_card'] as bool?) ?? false,
        revoked: m['revoked_at'] != null,
      );
}

/// A chat message (only exists when greenCard is granted).
class Message {
  final String id;
  final String revealId;
  final String senderId;
  final String body;
  final DateTime createdAt;

  Message({
    required this.id,
    required this.revealId,
    required this.senderId,
    required this.body,
    required this.createdAt,
  });

  factory Message.fromMap(Map<String, dynamic> m) => Message(
        id: m['id'] as String,
        revealId: m['reveal_id'] as String,
        senderId: m['sender_id'] as String,
        body: m['body'] as String,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}
