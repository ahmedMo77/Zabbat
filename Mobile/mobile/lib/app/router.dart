import 'dart:async';

import 'package:domain_shared/domain_shared.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/auth_cubit.dart';
import '../features/auth/presentation/change_password_page.dart';
import '../features/auth/presentation/email_code_page.dart';
import '../features/auth/presentation/forgot_password_page.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/auth/presentation/register_page.dart';
import '../features/customer_requests/presentation/create_request_page.dart';
import '../features/customer_requests/presentation/addresses_page.dart';
import '../features/customer_requests/presentation/edit_profile_page.dart';
import '../features/customer_requests/presentation/phones_page.dart';
import '../features/customer_requests/presentation/customer_shell.dart';
import '../features/customer_requests/presentation/request_details_page.dart';
import '../features/customer_requests/presentation/saved_technicians_page.dart';
import '../features/customer_requests/presentation/technician_profile_page.dart';
import '../features/onboarding/onboarding_page.dart';
import '../features/onboarding/splash_page.dart';
import '../features/technician_jobs/presentation/job_details_page.dart';
import '../features/technician_jobs/presentation/technician_shell.dart';
import 'di.dart';

/// Role router: after login we send the user to the customer or technician UI based on role.
GoRouter buildRouter() {
  final auth = sl<AuthCubit>();
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: _StreamListenable(auth.stream),
    redirect: (context, state) {
      final s = auth.state;
      final loc = state.matchedLocation;
      const publicRoutes = ['/splash', '/onboarding', '/login', '/register', '/forgot-password', '/verify-email'];
      if (s.status == AuthStatus.authenticated) {
        final home = s.user!.role == UserRole.customer ? '/customer' : '/technician';
        if (publicRoutes.contains(loc)) return home;
        if (s.user!.role == UserRole.customer && loc.startsWith('/technician')) return home;
        if (s.user!.role == UserRole.technician && loc.startsWith('/customer')) return home;
        return null;
      }
      return publicRoutes.contains(loc) ? null : '/login';
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingPage()),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
      GoRoute(path: '/forgot-password', builder: (_, _) => const ForgotPasswordPage()),
      GoRoute(path: '/verify-email', builder: (_, s) => EmailCodePage(email: s.uri.queryParameters['email'] ?? '')),
      // Protected: anyone not signed in is redirected to the login screen.
      GoRoute(path: '/change-password', builder: (_, _) => const ChangePasswordPage()),
      GoRoute(path: '/customer', builder: (_, _) => const CustomerShell(), routes: [
        GoRoute(path: 'new', builder: (_, s) => CreateRequestPage(initialService: s.uri.queryParameters['service'])),
        GoRoute(path: 'request/:id', builder: (_, s) => RequestDetailsPage(requestId: s.pathParameters['id']!)),
        GoRoute(path: 'profile', builder: (_, _) => const EditProfilePage()),
        GoRoute(path: 'addresses', builder: (_, _) => const AddressesPage()),
        GoRoute(path: 'phones', builder: (_, _) => const PhonesPage()),
        GoRoute(path: 'saved', builder: (_, _) => const SavedTechniciansPage()),
        GoRoute(path: 'technician/:id', builder: (_, s) => TechnicianProfilePage(technicianId: s.pathParameters['id']!)),
      ]),
      GoRoute(path: '/technician', builder: (_, _) => const TechnicianShell(), routes: [
        GoRoute(path: 'job/:id', builder: (_, s) => JobDetailsPage(requestId: s.pathParameters['id']!)),
      ]),
    ],
  );
}

class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<dynamic> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }
  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
