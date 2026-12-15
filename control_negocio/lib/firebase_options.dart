// IMPORTANTE:
// Este archivo es una plantilla. Cuando configures Firebase con el comando:
//   flutterfire configure
// FlutterFire lo reemplazará automáticamente con las llaves reales de tu proyecto.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions no está configurado para esta plataforma. '
          'Ejecuta "flutterfire configure" para generarlo.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBECiZfb21GPsRd5C9H0fYUN9OnYnXVX6g',
    appId: '1:1037548648414:web:215ca1da7ad22802044f4f',
    messagingSenderId: '1037548648414',
    projectId: 'gen-lang-client-0943327964',
    authDomain: 'gen-lang-client-0943327964.firebaseapp.com',
    storageBucket: 'gen-lang-client-0943327964.firebasestorage.app',
    measurementId: 'G-3QBMHMRPWY',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC5rrArrdjhVzOLlFa9MSRPJQD_HgKALQY',
    appId: '1:1037548648414:android:879190b55b89f9ab044f4f',
    messagingSenderId: '1037548648414',
    projectId: 'gen-lang-client-0943327964',
    storageBucket: 'gen-lang-client-0943327964.firebasestorage.app',
  );
}
