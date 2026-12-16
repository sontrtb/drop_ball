# Keep RoomDatabase generated implementations (e.g. androidx.work.impl.WorkDatabase_Impl)
# and their no-arg constructors. Older room-runtime (2.2.5) pulled in by work-runtime
# omits `<init>()` from its consumer ProGuard rules, causing R8 full mode (AGP 8+/9+)
# to strip the constructor and crash at startup.
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}

# Keep WorkManager InputMerger constructors under R8 full mode.
-keep class * extends androidx.work.InputMerger {
    <init>();
}
