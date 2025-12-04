import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../sharedPrefrenceMethods/SharedPrefrenceMethods.dart';
import '../models/UserModel.dart';

class AuthController {
  bool isLoading = false;
  final FirebaseAuth auth = FirebaseAuth.instance;
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final SharedPreferenceMethods prefs = SharedPreferenceMethods();

  // ---------------- SIGNUP -----------------
  Future<String?> signup(
      BuildContext context, String name, String mobile, String email, String password) async {
    try {
      print("🔥 Signup started...");

      // 1️⃣ Create Firebase Auth account
      UserCredential userCredential = await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      User? user = userCredential.user;
      if (user == null) return "Something went wrong! Try again.";

      String uid = user.uid;
      print("🔥 Firebase user created: $uid");

      // Update Firebase user name
      await user.updateDisplayName(name);

      // 2️⃣ Create User Model
      UserModel userModel = UserModel(
        id: uid,
        name: name,
        email: email,
        profileImage: "",
        mobileNumber: mobile,
      );

      // 3️⃣ Save user in Firestore
      await firestore.collection("users").doc(uid).set(userModel.toJson());
      print("🔥 Firestore document created");

      // 4️⃣ Save in SharedPreferences
      await prefs.saveUserLogin(true);
      await prefs.saveUserUid(uid);
      await prefs.saveUserName(name);
      await prefs.saveUserEmail(email);
      await prefs.saveUserMobile(mobile);

      print("🔥 SharedPreferences saved");

      // 5️⃣ Navigate to Home
      if (context.mounted) {
        Navigator.pushReplacementNamed(context, "/home");
      }

      return null; // success
    } catch (e) {
      print("🔥 Signup Error: $e");

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Signup failed: $e")),
        );
      }
      return "$e";
    }
  }

  // ---------------- LOGIN -----------------
  Future<String?> login(BuildContext context, String email, String password) async {
    try {
      print("qqqqqqqqqqqq 🔥 Login started with $email");

      // 1️⃣ Firebase Auth Login
      UserCredential userCredential = await auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      String uid = userCredential.user!.uid;
      print("qqqqqqqqqqqq 🔥 Firebase user logged in: $uid");

      // 2️⃣ Fetch Firestore User
      DocumentSnapshot snapshot = await firestore.collection("users").doc(uid).get();
      if (!snapshot.exists) {
        print("qqqqqqqqqqqq ❌ Firestore user not found, creating new document");

        // Optional: Create default user document (if signup didn't create it)
        UserModel newUser = UserModel(
          id: uid,
          name: userCredential.user!.displayName ?? "Unknown",
          email: email,
          profileImage: "",
          mobileNumber: "",
        );

        await firestore.collection("users").doc(uid).set(newUser.toJson());
        snapshot = await firestore.collection("users").doc(uid).get();
        print("qqqqqqqqqqqq 🔥 Firestore user created during login");
      }

      UserModel userModel = UserModel.fromJson(snapshot.data() as Map<String, dynamic>);
      print("qqqqqqqqqqqq 🔥 Firestore user loaded: ${userModel.name}");

      // 3️⃣ Save Local Storage
      await prefs.saveUserLogin(true);
      await prefs.saveUserUid(userModel.id ?? "");
      await prefs.saveUserName(userModel.name ?? "");
      await prefs.saveUserEmail(userModel.email ?? "");
      await prefs.saveUserMobile(userModel.mobileNumber ?? "");
      print("qqqqqqqqqqqq 🔥 Login data saved to SharedPreferences");

      // 4️⃣ Navigate
      if (context.mounted) {
        Navigator.pushReplacementNamed(context, "/home");
      }

      return null;
    } catch (e) {
      print("qqqqqqqqqqqq 🔥 Login Error: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Login failed: $e")),
        );
      }
      return "$e";
    }
  }



  // ---------------- LOGOUT -----------------
  Future<void> logout(BuildContext context) async {
    try {
      await auth.signOut();
      await prefs.clearUserData();

      if (context.mounted) {
        Navigator.pushNamedAndRemoveUntil(context, "/login", (route) => false);
      }
    } catch (e) {
      print("🔥 Logout Error: $e");
    }
  }
}
