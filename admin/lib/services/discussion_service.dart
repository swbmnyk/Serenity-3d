import 'dart:convert';
import 'package:http/http.dart' as http;

class DiscussionService {
  static const String baseUrl = "https://campus-helper-backend-betaedition.onrender.com";

  static const Map<String, String> _headers = {
    "Content-Type": "application/json",
  };

  static Future<List<Map<String, dynamic>>> getPosts() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/discussion/all"));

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
                "replyToId": r["replyToId"],
                "upvotes": r["upvotes"] ?? 0,
                "downvotes": r["downvotes"] ?? 0,
                "votes": r["votes"] ?? [],
                "createdAt": r["createdAt"] ?? DateTime.now().toIso8601String(),
              }).toList(),
            }).toList(),
          };
        }).toList();
      }
      return [];
    } catch (e) {
      throw Exception("Network Error: $e");
    }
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
    final response = await http.post(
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
      throw Exception("Failed to create post");
    }
  }

  static Future<Map<String, dynamic>> votePost({
    required String postId,
    required String email,
    required int vote,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/discussion/vote/$postId"),
      headers: _headers,
      body: jsonEncode({"email": email, "vote": vote}),
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception("Vote failed");
  }

  static Future<void> addComment({
    required String postId,
    required String email,
    required String comment,
    String? imageUrl,
    String? linkUrl,
  }) async {
    final response = await http.post(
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
    if (response.statusCode != 200 && response.statusCode != 201) throw Exception("Comment failed");
  }

  static Future<void> addReply({
    required String postId,
    required String commentId,
    required String email,
    required String comment,
    String? imageUrl,
    String? linkUrl,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/discussion/reply"),
      headers: _headers,
      body: jsonEncode({
        "postId": postId,
        "commentId": commentId,
        "email": email,
        "comment": comment,
        "imageUrl": imageUrl,
        "linkUrl": linkUrl,
      }),
    );
    if (response.statusCode != 200) throw Exception("Reply failed");
  }

  static Future<void> voteComment({
    required String postId,
    required String commentId,
    required String email,
    required int vote,
  }) async {
    await http.post(
      Uri.parse("$baseUrl/discussion/comment/vote"),
      headers: _headers,
      body: jsonEncode({"postId": postId, "commentId": commentId, "email": email, "vote": vote}),
    );
  }

  static Future<void> voteReply({
    required String postId,
    required String commentId,
    required String replyId,
    required String email,
    required int vote,
  }) async {
    await http.post(
      Uri.parse("$baseUrl/discussion/reply/vote"),
      headers: _headers,
      body: jsonEncode({"postId": postId, "commentId": commentId, "replyId": replyId, "email": email, "vote": vote}),
    );
  }

  static Future<void> adminDeletePost(String postId) async {
    await http.post(Uri.parse("$baseUrl/discussion/admin/delete-post/$postId"), headers: _headers);
  }

  static Future<void> adminDeleteComment(String postId, String commentId) async {
    await http.post(
      Uri.parse("$baseUrl/discussion/admin/delete-comment"),
      headers: _headers,
      body: jsonEncode({"postId": postId, "commentId": commentId}),
    );
  }

  static Future<void> adminDeleteReply(String postId, String commentId, String replyId) async {
    await http.post(
      Uri.parse("$baseUrl/discussion/admin/delete-reply"),
      headers: _headers,
      body: jsonEncode({"postId": postId, "commentId": commentId, "replyId": replyId}),
    );
  }
}
