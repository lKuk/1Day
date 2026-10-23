# WorkManager создаёт свою Room-базу через рефлексию (WorkDatabase_Impl) —
# без этих правил R8 вырезает её и release-сборка падает при запуске.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class androidx.work.** { *; }

# flutter_local_notifications сериализует запланированные уведомления через Gson.
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
