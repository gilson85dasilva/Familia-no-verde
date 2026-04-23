export const localFirebaseConfig = {
    apiKey: "AIzaSyA-3W9gtrxw0XXfEJsOeIPPx0qlCB_Yfzc",
    authDomain: "financaspro-16756.firebaseapp.com",
    projectId: "financaspro-16756",
    storageBucket: "financaspro-16756.firebasestorage.app",
    messagingSenderId: "398907414280",
    appId: "1:398907414280:web:017034af1dd63a01dffebd"
};

export function hasLocalFirebaseConfig() {
    return Boolean(
        localFirebaseConfig.apiKey &&
        localFirebaseConfig.authDomain &&
        localFirebaseConfig.projectId &&
        localFirebaseConfig.appId
    );
}
