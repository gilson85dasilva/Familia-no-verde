class FirebaseConfig {
  static const String apiKey = "AIzaSyA-3W9gtrxw0XXfEJsOeIPPx0qlCB_Yfzc";
  static const String authDomain = "financaspro-16756.firebaseapp.com";
  static const String projectId = "financaspro-16756";
  static const String storageBucket = "financaspro-16756.firebasestorage.app";
  static const String messagingSenderId = "398907414280";
  static const String appId = "1:398907414280:web:017034af1dd63a01dffebd";

  static bool get isConfigured {
    return apiKey.isNotEmpty &&
        authDomain.isNotEmpty &&
        projectId.isNotEmpty &&
        appId.isNotEmpty;
  }
}
