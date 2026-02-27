import 'dart:io';
import 'dart:async';

/// Simple file watcher utility that triggers hot reload when files change
///
/// Usage: dart auto_reload_watcher.dart [--wait] [--pid-file=<path>]
///
/// This script should be run after starting Flutter with:
/// flutter run --hot --pid-file=/tmp/flutter-app.pid
///
/// Options:
///   --wait            Wait for the PID file to appear instead of exiting
///   --pid-file=<path> Use a specific PID file path (default: /tmp/flutter-app.pid)
void main(List<String> args) async {
  final waitForPidFile = args.contains('--wait');

  // Parse PID file path from arguments
  String pidFilePath = '/tmp/flutter-app.pid'; // default
  for (final arg in args) {
    if (arg.startsWith('--pid-file=')) {
      pidFilePath = arg.substring('--pid-file='.length);
      break;
    }
  }

  // Check if pid file exists
  final pidFile = File(pidFilePath);

  if (!pidFile.existsSync()) {
    if (waitForPidFile) {
      print('PID file not found at ${pidFile.path}. Waiting for it to appear...');
      await _waitForPidFile(pidFile);
      print('PID file found!');
    } else {
      print('Error: PID file not found at ${pidFile.path}');
      print('Please start Flutter first with:');
      print('flutter run --hot --pid-file=$pidFilePath');
      print('Or run this script with --wait to wait for the PID file.');
      exit(1);
    }
  }

  // Read the PID
  final pid = pidFile.readAsStringSync().trim();
  print('Watching for changes. Flutter app running with PID: $pid');

  // Watch lib directory for .dart files
  final libDir = Directory('lib');
  if (!libDir.existsSync()) {
    print('Error: lib directory not found');
    exit(1);
  }

  // Watch pubspec.yaml for dependency changes
  final pubspecFile = File('pubspec.yaml');
  if (!pubspecFile.existsSync()) {
    print('Error: pubspec.yaml not found');
    exit(1);
  }

  print('Watching for changes in:');
  print('- ${libDir.path} (.dart files)');
  print('- ${pubspecFile.path}');
  print('\nPress Ctrl+C to stop watching');

  // Watch the lib directory for changes to .dart files
  libDir.watch(recursive: true).listen((event) {
    final path = event.path;
    if (path.endsWith('.dart')) {
      print('📁 Change detected in $path');
      print('🔥 Hot reloading...');
      triggerHotReload(pid);
    }
  });

  // Watch the pubspec.yaml file for changes
  pubspecFile.parent.watch(recursive: false).listen((event) {
    final path = event.path;
    if (path.endsWith('pubspec.yaml') || path.endsWith('pubspec.lock')) {
      print('📦 Change detected in $path');
      print('🔄 Hot restarting...');
      triggerHotRestart(pid);
    }
  });

  // Keep script running
  // ignore: avoid_print
  print('\nWatcher is active. Making file changes will trigger automatic reloads.');
}

Future<void> _waitForPidFile(File pidFile) async {
  final completer = Completer<void>();
  late StreamSubscription<FileSystemEvent> subscription;

  // Check every second if the file exists
  final timer = Timer.periodic(Duration(seconds: 1), (timer) {
    if (pidFile.existsSync()) {
      timer.cancel();
      if (!completer.isCompleted) {
        completer.complete();
      }
    }
  });

  // Also watch the directory for file creation events
  final dir = pidFile.parent;
  try {
    subscription = dir.watch().listen((event) {
      if (event.path == pidFile.path && pidFile.existsSync()) {
        if (!completer.isCompleted) {
          completer.complete();
        }
      }
    });
  } catch (e) {
    // If we can't watch the directory, rely on the timer only
    print('Could not watch directory: $e');
  }

  // Wait for either the timer or the watcher to detect the file
  await completer.future;

  // Clean up
  timer.cancel();
  await subscription.cancel();
}

void triggerHotReload(String pid) {
  try {
    Process.runSync('kill', ['-SIGUSR1', pid]);
  } catch (e) {
    print('❌ Error triggering hot reload: $e');
  }
}

void triggerHotRestart(String pid) {
  try {
    Process.runSync('kill', ['-SIGUSR2', pid]);
  } catch (e) {
    print('❌ Error triggering hot restart: $e');
  }
}
