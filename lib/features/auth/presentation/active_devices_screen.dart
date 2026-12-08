import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/auth_controller.dart';
import '../domain/user.dart';
import 'widgets.dart';

/// Every logged-in device, with a way to sign any of them out.
class ActiveDevicesScreen extends ConsumerStatefulWidget {
  const ActiveDevicesScreen({super.key});

  @override
  ConsumerState<ActiveDevicesScreen> createState() =>
      _ActiveDevicesScreenState();
}

class _ActiveDevicesScreenState extends ConsumerState<ActiveDevicesScreen> {
  late Future<List<DeviceSession>> _devices;

  @override
  void initState() {
    super.initState();
    _devices = ref.read(authControllerProvider.notifier).devices();
  }

  Future<void> _signOut(DeviceSession device) async {
    final auth = ref.read(authControllerProvider.notifier);
    try {
      await auth.signOutDevice(device);
      if (!mounted) return;
      // Block body: setState must not be given a callback that returns a Future.
      setState(() {
        _devices = auth.devices();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(messageFor(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Active devices')),
      body: FutureBuilder<List<DeviceSession>>(
        future: _devices,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(messageFor(snapshot.error!)));
          }
          final devices = snapshot.data!;
          return ListView(
            children: [
              for (final d in devices)
                ListTile(
                  leading: const Icon(Icons.smartphone),
                  title: Text(d.isCurrent ? '${d.name} (this one)' : d.name),
                  subtitle: Text('Last active ${_ago(d.lastActive)}'),
                  trailing: TextButton(
                    onPressed: () => _signOut(d),
                    child: const Text('Sign out'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'just now';
    if (d.inHours < 1) return '${d.inMinutes} min ago';
    if (d.inDays < 1) return '${d.inHours} h ago';
    return '${d.inDays} d ago';
  }
}
