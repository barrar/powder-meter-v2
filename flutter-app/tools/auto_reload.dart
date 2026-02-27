import 'dart:async';
import 'dart:io';

void main(List<String> args) async {
  // Default pid file location
  final pidFile = '/tmp/flutter-app.pid';

  // Flutter run command with hot reload enabled
  final flutterRunCommand = 'flutter';
  final flutterRunArgs = [
    'run',
    '--hot',
    '--pid-file=$pidFile',
  ];

  // Add any passed arguments to the flutter run command
  flutterRunArgs.addAll(args);

  // Start the Flutter process
  final process = await Process.start(
    flutterRunCommand,
    flutterRunArgs,
    mode: ProcessStartMode.inheritStdio,
  );

  // Wait for PID file to be created
  while (!File(pidFile).existsSync()) {
    await Future.delayed(Duration(milliseconds: 100));
  }

  // Read the PID file
  final pid = File(pidFile).readAsStringSync().trim();
  print('Flutter app running with PID: $pid');

  // Set up a file watcher for the lib directory
  final libDir = Directory('lib');
  final pubspecFile = File('pubspec.yaml');

  print('Watching for changes in ${libDir.path} and ${pubspecFile.path}');

  // Watch the lib directory for changes to .dart files
  final libWatcher = libDir.watch(recursive: true);
  final libWatcherSubscription = libWatcher.listen((event) {
    final path = event.path;
    if (path.endsWith('.dart')) {
      print('Detected change in $path');
      // Hot reload on .dart file changes
      triggerHotReload(pid);
    }
  });

  // Watch the pubspec.yaml file for changes
  final pubspecWatcher = pubspecFile.parent.watch(recursive: false);
  final pubspecWatcherSubscription = pubspecWatcher.listen((event) {
    final path = event.path;
    if (path.endsWith('pubspec.yaml') || path.endsWith('pubspec.lock')) {
      print('Detected change in $path');
      // Hot restart on pubspec changes
      triggerHotRestart(pid);
    }
  });

  // Set up the stdin subscription
  late final StreamSubscription<List<int>> stdinSubscription;

  // Forward stdin to the Flutter process for interaction
  try {
    stdin.echoMode = false;
    stdin.lineMode = false;
  } catch (e) {
    // It's okay if we can't modify the terminal settings
    print('Note: Could not configure terminal settings: $e');
  }

  stdinSubscription = stdin.listen((data) {
    final input = String.fromCharCodes(data);

    // Handle 'q' to quit both processes
    if (input.contains('q')) {
      print('Exiting...');
      cleanup(libWatcherSubscription, pubspecWatcherSubscription, stdinSubscription, process);
    }
  });

  // Wait for the Flutter process to exit
  final exitCode = await process.exitCode;
  print('Flutter process exited with code $exitCode');

  // Cleanup
  cleanup(libWatcherSubscription, pubspecWatcherSubscription, stdinSubscription, null);
  exit(exitCode);
}

void triggerHotReload(String pid) {
  print('Hot reloading...');
  try {
    Process.runSync('kill', ['-SIGUSR1', pid]);
  } catch (e) {
    print('Error triggering hot reload: $e');
  }
}

void triggerHotRestart(String pid) {
  print('Hot restarting...');
  try {
    Process.runSync('kill', ['-SIGUSR2', pid]);
  } catch (e) {
    print('Error triggering hot restart: $e');
  }
}

void cleanup(
  StreamSubscription<FileSystemEvent>? libWatcherSubscription,
  StreamSubscription<FileSystemEvent>? pubspecWatcherSubscription,
  StreamSubscription<List<int>>? stdinSubscription,
  Process? process,
) {
  libWatcherSubscription?.cancel();
  pubspecWatcherSubscription?.cancel();
  stdinSubscription?.cancel();
  process?.kill();

  // Try to remove the pid file
  final pidFile = File('/tmp/flutter-app.pid');
  if (pidFile.existsSync()) {
    try {
      pidFile.deleteSync();
    } catch (e) {
      // Ignore if we can't delete it
    }
  }
}
