import '../utils/api_client.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class DiscussionService {
  static const String baseUrl =
      "https://campus-helper-backend-betaedition.onrender.com";

  static const Map<String, String> _headers = {
    "Content-Type": "application/json",
  };

  static Future<List<Map<String, dynamic>>> getPosts() async {
    try {
      final response = await ApiClient.get(
        Uri.parse("$baseUrl/discussion/all"),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final List posts = decoded["posts"] ?? [];

        return posts.map<Map<String, dynamic>>((post) {
          return {
            "_id": post["_id"]?.toString() ?? "",
            "title": post["title"] ?? "No Title",
            "description": post["description"] ?? "",
            "author": post["author"] ?? "Anonymous",
            "authorEmail": post["authorEmail"] ?? "",
            "category": post["category"] ?? "General",
            "authorRealName": post["authorRealName"] ?? "",
            "phoneNumber": post["phoneNumber"] ?? "",
            "imageUrl": post["imageUrl"] ?? "",
            "linkUrl": post["linkUrl"] ?? "",
            "createdAt": post["createdAt"] ?? DateTime.now().toIso8601String(),
            "upvotes": post["upvotes"] ?? 0,
            "downvotes": post["downvotes"] ?? 0,
            "views": post["views"] ?? 0,
            "votes": post["votes"] ?? [],
            "comments": (post["comments"] as List? ?? []).map((c) => {
              "_id": c["_id"]?.toString() ?? "",
              "user": c["user"] ?? "Anonymous",
              "authorEmail": c["authorEmail"] ?? "",
              "comment": c["comment"] ?? "",
              "isDeleted": c["isDeleted"] ?? false,
              "imageUrl": c["imageUrl"] ?? "",
              "linkUrl": c["linkUrl"] ?? "",
              "upvotes": c["upvotes"] ?? 0,
              "downvotes": c["downvotes"] ?? 0,
              "votes": c["votes"] ?? [],
              "createdAt": c["createdAt"] ?? DateTime.now().toIso8601String(),
              "replies": (c["replies"] as List? ?? []).map((r) => {
                "_id": r["_id"]?.toString() ?? "",
                "user": r["user"] ?? "Anonymous",
                "authorEmail": r["authorEmail"] ?? "",
                "comment": r["comment"] ?? "",
                "isDeleted": r["isDeleted"] ?? false,
                "imageUrl": r["imageUrl"] ?? "",
                "linkUrl": r["linkUrl"] ?? "",
                "replyToId": r["replyToId"] ?? null,
                "upvotes": r["upvotes"] ?? 0,
                "downvotes": r["downvotes"] ?? 0,
                "votes": r["votes"] ?? [],
                "createdAt": r["createdAt"] ?? DateTime.now().toIso8601String(),
              }).toList(),
            }).toList(),
          };
        }).toList();
      } else {
        throw Exception("Server returned ${response.statusCode}: Unable to load discussions");
      }
    } catch (e) {
      throw Exception("Network Error: $e");
    }
  }

  static Future<void> deletePost(String postId, String email) async {
    final response = await ApiClient.post(
      Uri.parse("$baseUrl/discussion/delete-post/$postId"),
      headers: _headers,
      body: jsonEncode({"email": email}),
    );
    if (response.statusCode != 200) throw Exception("Delete failed");
  }

  static Future<void> deleteComment(String postId, String commentId, String email) async {
    final response = await ApiClient.post(
      Uri.parse("$baseUrl/discussion/delete-comment"),
      headers: _headers,
      body: jsonEncode({"postId": postId, "commentId": commentId, "email": email}),
    );
    if (response.statusCode != 200) throw Exception("Delete failed");
  }

  static Future<void> deleteReply(String postId, String commentId, String replyId, String email) async {
    final response = await ApiClient.post(
      Uri.parse("$baseUrl/discussion/delete-reply"),
      headers: _headers,
      body: jsonEncode({
        "postId": postId,
        "commentId": commentId,
        "replyId": replyId,
        "email": email
      }),
    );
    if (response.statusCode != 200) throw Exception("Delete failed");
  }

  static Future<void> incrementViews(String postId) async {
    await ApiClient.post(
      Uri.parse("$baseUrl/discussion/increment-views/$postId"),
      headers: _headers,
    );
  }

  static Future<void> reportPost({required String postId, required String email, required String reason}) async {
    final response = await ApiClient.post(
      Uri.parse("$baseUrl/discussion/report/$postId"),
      headers: _headers,
      body: jsonEncode({"email": email, "reason": reason}),
    );
    if (response.statusCode != 200) throw Exception("Report failed");
  }

  static Future<void> createPost({
    required String title,
    required String description,
    required String email,
    required String category,
    String? authorRealName,
    String? phoneNumber,
    String? imageUrl,
    String? linkUrl,
  }) async {
    final response = await ApiClient.post(
      Uri.parse("$baseUrl/discussion/create"),
      headers: _headers,
      body: jsonEncode({
        "title": title,
        "description": description,
        "email": email,
        "category": category,
        "authorRealName": authorRealName,
        "phoneNumber": phoneNumber,
        "imageUrl": imageUrl,
        "linkUrl": linkUrl,
      }),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception("Failed to create post. Status: ${response.statusCode}");
    }
  }

  static Future<Map<String, dynamic>> votePost({
    required String postId,
    required String email,
    required int vote,
  }) async {
    final response = await ApiClient.post(
      Uri.parse("$baseUrl/discussion/vote/$postId"),
      headers: _headers,
      body: jsonEncode({
        "email": email,
        "vote": vote,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Vote registration failed");
    }
  }

  static Future<Map<String, dynamic>> addComment({
    required String postId,
    required String email,
    required String comment,
    String? imageUrl,
    String? linkUrl,
  }) async {
    final response = await ApiClient.post(
      Uri.parse("$baseUrl/discussion/comment"),
      headers: _headers,
      body: jsonEncode({
        "postId": postId,
        "email": email,
        "comment": comment,
        "imageUrl": imageUrl,
        "linkUrl": linkUrl,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      return _mapPost(decoded["post"]);
    } else {
      throw Exception("Failed to add comment");
    }
  }

  static Future<Map<String, dynamic>> voteComment({
    required String postId,
    required String commentId,
    required String email,
    required int vote,
  }) async {
    final response = await ApiClient.post(
      Uri.parse("$baseUrl/discussion/comment/vote"),
      headers: _headers,
      body: jsonEncode({
        "postId": postId,
        "commentId": commentId,
        "email": email,
        "vote": vote,
      }),
    );

    if (response.statusCode == 200) {
      final postRes = await ApiClient.get(Uri.parse("$baseUrl/discussion/all"));
      final postDecoded = jsonDecode(postRes.body);
      final List posts = postDecoded["posts"] ?? [];
      final post = posts.firstWhere((p) => p["_id"] == postId);
      return _mapPost(post);
    } else {
      throw Exception("Failed to vote on comment");
    }
  }

  static Future<Map<String, dynamic>> addReply({
    required String postId,
    required String commentId,
    required String email,
    required String comment,
    String? imageUrl,
    String? linkUrl,
    String? replyToId,
  }) async {
    final response = await ApiClient.post(
      Uri.parse("$baseUrl/discussion/reply"),
      headers: _headers,
      body: jsonEncode({
        "postId": postId,
        "commentId": commentId,
        "replyToId": replyToId,
        "email": email,
        "comment": comment,
        "imageUrl": imageUrl,
        "linkUrl": linkUrl,
      }),
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      return _mapPost(decoded["post"]);
    } else {
      throw Exception("Failed to add reply");
    }
  }

  static Future<Map<String, dynamic>> voteReply({
    required String postId,
    required String commentId,
    required String replyId,
    required String email,
    required int vote,
  }) async {
    final response = await ApiClient.post(
      Uri.parse("$baseUrl/discussion/reply/vote"),
      headers: _headers,
      body: jsonEncode({
        "postId": postId,
        "commentId": commentId,
        "replyId": replyId,
        "email": email,
        "vote": vote,
      }),
    );

    if (response.statusCode == 200) {
      final postRes = await ApiClient.get(Uri.parse("$baseUrl/discussion/all"));
      final postDecoded = jsonDecode(postRes.body);
      final List posts = postDecoded["posts"] ?? [];
      final post = posts.firstWhere((p) => p["_id"] == postId);
      return _mapPost(post);
    } else {
      throw Exception("Failed to vote on reply");
    }
  }

  static Future<Map<String, dynamic>> checkUsername(String email) async {
    final response = await ApiClient.get(
      Uri.parse("$baseUrl/user/check-username?email=$email"),
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    } else {
      throw Exception("Error verifying username");
    }
  }

  static Future<bool> createUsername(String email, String username) async {
    final response = await ApiClient.post(
      Uri.parse("$baseUrl/user/create-username"),
      headers: _headers,
      body: jsonEncode({
        "email": email,
        "username": username,
      }),
    );

    return response.statusCode == 200;
  }

  static Map<String, dynamic> _mapPost(dynamic post) {
    return {
      "_id": post["_id"]?.toString() ?? "",
      "title": post["title"] ?? "No Title",
      "description": post["description"] ?? "",
      "author": post["author"] ?? "Anonymous",
      "authorEmail": post["authorEmail"] ?? "",
      "category": post["category"] ?? "General",
      "authorRealName": post["authorRealName"] ?? "",
      "phoneNumber": post["phoneNumber"] ?? "",
      "imageUrl": post["imageUrl"] ?? "",
      "linkUrl": post["linkUrl"] ?? "",
      "createdAt": post["createdAt"] ?? DateTime.now().toIso8601String(),
      "upvotes": post["upvotes"] ?? 0,
      "downvotes": post["downvotes"] ?? 0,
      "views": post["views"] ?? 0,
      "votes": post["votes"] ?? [],
      "comments": (post["comments"] as List? ?? []).map((c) => {
        "_id": c["_id"]?.toString() ?? "",
        "user": c["user"] ?? "Anonymous",
        "authorEmail": c["authorEmail"] ?? "",
        "comment": c["comment"] ?? "",
        "isDeleted": c["isDeleted"] ?? false,
        "imageUrl": c["imageUrl"] ?? "",
        "linkUrl": c["linkUrl"] ?? "",
        "upvotes": c["upvotes"] ?? 0,
        "downvotes": c["downvotes"] ?? 0,
        "votes": c["votes"] ?? [],
        "createdAt": c["createdAt"] ?? DateTime.now().toIso8601String(),
        "replies": (c["replies"] as List? ?? []).map((r) => {
          "_id": r["_id"]?.toString() ?? "",
          "user": r["user"] ?? "Anonymous",
          "authorEmail": r["authorEmail"] ?? "",
          "comment": r["comment"] ?? "",
          "isDeleted": r["isDeleted"] ?? false,
          "imageUrl": r["imageUrl"] ?? "",
          "linkUrl": r["linkUrl"] ?? "",
          "replyToId": r["replyToId"] ?? null,
          "upvotes": r["upvotes"] ?? 0,
          "downvotes": r["downvotes"] ?? 0,
          "votes": r["votes"] ?? [],
          "createdAt": r["createdAt"] ?? DateTime.now().toIso8601String(),
        }).toList(),
      }).toList(),
    };
  }
}
