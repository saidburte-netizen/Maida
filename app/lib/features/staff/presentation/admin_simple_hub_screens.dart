import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AdminCertificatesScreen extends StatelessWidget {
  const AdminCertificatesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Certificates')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Share purchase certificates: select an approved share purchase to generate a PDF certificate. (Coming in next patch.)',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class AdminCourseFilesScreen extends StatelessWidget {
  const AdminCourseFilesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Course files')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Upload and manage course materials (PDF/audio/video). Members download via signed URL.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Course materials table/RPCs are deployed; UI upload wiring is pending.',
          ),
        ],
      ),
    );
  }
}

class AdminApprovalsKycScreen extends StatelessWidget {
  const AdminApprovalsKycScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Approvals / KYC')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Review KYC submissions and approvals. Admin-only.'),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => context.push('/staff'),
            icon: const Icon(Icons.verified_user_outlined),
            label: const Text('Open KYC / approvals queue'),
          ),
        ],
      ),
    );
  }
}

class AdminStaffRolesScreen extends StatelessWidget {
  const AdminStaffRolesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Staff & roles')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Manage staff roles and multi-role assignments. Admin-only.',
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => context.push('/staff'),
            icon: const Icon(Icons.groups_outlined),
            label: const Text('Open staff & roles management'),
          ),
        ],
      ),
    );
  }
}
