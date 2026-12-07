import 'database_bootstrap_stub.dart'
    if (dart.library.io) 'database_bootstrap_io.dart' as impl;

void bootstrapDesktopDatabase() => impl.bootstrapDesktopDatabase();
