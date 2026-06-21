import 'dart:math' as math;
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'services/api_client.dart';
import 'services/admin_service.dart';
import 'services/auth_session.dart';
import 'services/auth_service.dart';
import 'services/invoice_service.dart';
import 'services/notification_service.dart';
import 'services/room_service.dart';
import 'services/support_service.dart';
import 'services/tenant_service.dart';
import 'models/models.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RoomTroApp());
}

AdminReport _adminReportFromJson(Map<String, dynamic> json) =>
    AdminReport.fromJson(json);

AdminAccount _adminAccountFromJson(Map<String, dynamic> json) =>
    AdminAccount.fromJson(json);

int _adminToInt(dynamic value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

String _adminReportStatusLabel(String status) {
  switch (status) {
    case 'cho_xu_ly':
      return 'Chờ xử lý';
    case 'da_xu_ly':
      return 'Đã xử lý';
    default:
      return status;
  }
}

String _adminReportStatusValue(String label) {
  switch (label) {
    case 'Chờ xử lý':
      return 'cho_xu_ly';
    case 'Đã xử lý':
      return 'da_xu_ly';
    default:
      return label;
  }
}

class RoomTroApp extends StatefulWidget {
  const RoomTroApp({super.key});

  @override
  State<RoomTroApp> createState() => _RoomTroAppState();
}

class _RoomTroAppState extends State<RoomTroApp> {
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  final ApiClient _apiClient = ApiClient();
  final AuthService _authService = AuthService(ApiClient());

  bool _isLoading = true;
  bool _showSignUp = false;
  bool _isLoggedIn = false;
  String _userRole = 'owner';

  @override
  void initState() {
    super.initState();
    AuthSession.forceLogin.addListener(_handleForcedLogin);
    _restoreSession();
  }

  @override
  void dispose() {
    AuthSession.forceLogin.removeListener(_handleForcedLogin);
    super.dispose();
  }

  Future<void> _restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) {
      return;
    }

    setState(() {
      _isLoggedIn = prefs.getBool('is_logged_in') ?? false;
      _userRole = prefs.getString('user_role') ?? 'owner';
      _isLoading = false;
    });
  }

  void _handleForcedLogin() {
    if (!AuthSession.forceLogin.value) {
      return;
    }
    _logout(clearNotification: false);
  }

  Future<void> _login(String email, String password, String role) async {
    final response = await _authService.login(
      email: email,
      password: password,
      role: role,
    );
    final token = response['token']?.toString();

    if (token == null || token.isEmpty) {
      throw Exception('Login failed');
    }

    await _apiClient.saveToken(token, role: role);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_logged_in', true);
    await prefs.setString('user_role', role);
    AuthSession.reset();

    if (!mounted) {
      return;
    }

    setState(() {
      _userRole = role;
      _isLoggedIn = true;
      _showSignUp = false;
    });
  }

  Future<void> _logout({bool clearNotification = true}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_logged_in', false);
    await prefs.setString('user_role', 'owner');

    if (clearNotification) {
      AuthSession.reset();
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _isLoggedIn = false;
      _userRole = 'owner';
      _showSignUp = false;
    });
  }

  void _showForgotPasswordMessage() {
    _messengerKey.currentState?.showSnackBar(
      const SnackBar(content: Text('Chức năng quên mật khẩu đang được phát triển')),
    );
  }

  Widget _buildHome() {
    switch (_userRole) {
      case 'tenant':
      case 'nguoi_thue':
        return TenantHomePage(onLogout: () => _logout());
      case 'admin':
        return const AdminDashboardScreen();
      default:
        return HomePage(onLogout: () => _logout());
    }
  }

  Widget _buildLoginFlow() {
    if (_showSignUp) {
      return SignUpScreen(
        onBackToLogin: () => setState(() => _showSignUp = false),
      );
    }

    return LoginScreen(
      onLogin: _login,
      onSwitchToSignUp: () => setState(() => _showSignUp = true),
      onForgotPassword: _showForgotPasswordMessage,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: _isLoading
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : _isLoggedIn
              ? _buildHome()
              : _buildLoginFlow(),
    );
  }
}
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    required this.onLogin,
    required this.onSwitchToSignUp,
    required this.onForgotPassword,
    super.key,
  });

  final Future<void> Function(String email, String password, String role)
  onLogin;
  final VoidCallback onSwitchToSignUp;
  final VoidCallback onForgotPassword;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'chutro1@roomtro.com');
  final _passwordController = TextEditingController(text: 'Chutro@123');
  bool _isLoading = false;
  bool _obscurePassword = true;
  String _selectedRole = 'chu_tro';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      final message = AuthSession.consumePendingSnackBarMessage();
      if (message == null) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await widget.onLogin(
        _emailController.text.trim(),
        _passwordController.text,
        _selectedRole,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email hoặc mật khẩu không đúng')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFECFEF6), Color(0xFFF8FAFC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Quản lý phòng trọ',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF12333B),
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Đăng nhập để tiếp tục',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: Colors.grey.shade700),
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _emailController,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.email_outlined),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Vui lòng nhập email';
                            }
                            if (!value.contains('@')) {
                              return 'Email không hợp lệ';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Mật khẩu',
                            prefixIcon: const Icon(Icons.lock_outline),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Vui lòng nhập mật khẩu';
                            }
                            if (value.length < 6) {
                              return 'Mật khẩu ít nhất 6 ký tự';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                              value: 'chu_tro',
                              label: Text('Chủ trọ'),
                            ),
                            ButtonSegment(
                              value: 'nguoi_thue',
                              label: Text('Người thuê'),
                            ),
                          ],
                          selected: {_selectedRole},
                          onSelectionChanged: (selection) {
                            setState(() {
                              _selectedRole = selection.first;
                            });
                          },
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const AdminLoginScreen(),
                              ),
                            );
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.grey,
                            textStyle: const TextStyle(fontSize: 12),
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Đăng nhập với tư cách quản trị viên',
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _isLoading ? null : _submit,
                          icon: _isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.login),
                          label: const Text('Đăng nhập'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: widget.onSwitchToSignUp,
                          child: const Text('Chưa có tài khoản? Đăng ký'),
                        ),
                        TextButton(
                          onPressed: widget.onForgotPassword,
                          child: const Text('Quên mật khẩu?'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'admin@roomtro.com');
  final _passwordController = TextEditingController(text: 'Admin@123');
  final ApiClient _apiClient = ApiClient();
  late final AuthService _authService = AuthService(_apiClient);
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await _authService.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        role: 'admin',
      );
      final token = response['token']?.toString();
      final user = response['user'];

      if (token == null ||
          token.isEmpty ||
          user is! Map ||
          user['role']?.toString() != 'admin') {
        throw Exception('Login failed');
      }

      await _apiClient.saveToken(token, role: 'admin');

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
      );
    } on ApiException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email hoặc mật khẩu không đúng')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email hoặc mật khẩu không đúng')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đăng nhập quản trị viên')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.admin_panel_settings_outlined,
                      size: 64,
                      color: Colors.teal.shade700,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Khu vực quản trị',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF12333B),
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Chỉ dành cho người quản trị hệ thống',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Vui lòng nhập email';
                        }
                        if (!value.contains('@')) {
                          return 'Email không hợp lệ';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Mật khẩu',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Vui lòng nhập mật khẩu';
                        }
                        if (value.length < 6) {
                          return 'Mật khẩu ít nhất 6 ký tự';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _isLoading ? null : _submit,
                      icon: _isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.verified_user_outlined),
                      label: const Text('Đăng nhập'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Quay lại đăng nhập'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late final AdminService _adminService = AdminService(ApiClient());
  Map<String, dynamic>? _stats;
  bool _isLoading = true;
  String? _errorMessage;
  final List<Map<String, dynamic>> _adminNotifications = const [];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _adminService.getStats();
      final data = response['data'];
      final stats = data is Map<String, dynamic>
          ? data
          : Map<String, dynamic>.from(data as Map);

      if (!mounted) {
        return;
      }

      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = 'Không thể tải thống kê admin';
        _isLoading = false;
      });
    }
  }

  int _stat(String key) => _adminToInt(_stats?[key]);

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin Dashboard')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin Dashboard')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_errorMessage!),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _loadStats,
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final totalOwners = _stat('total_owners');
    final totalTenants = _stat('total_tenants');
    final totalRooms = _stat('total_rooms');
    final monthlyTransactions = _stat('total_transactions_this_month');
    final newAccountsThisWeek = _stat('new_accounts_this_week');
    final pendingReports = _stat('pending_violation_reports');

    final stats = [
      _StatCard(
        title: 'Tổng chủ trọ',
        value: '$totalOwners',
        icon: Icons.apartment_outlined,
        color: Colors.blue,
      ),
      _StatCard(
        title: 'Tổng người thuê',
        value: '$totalTenants',
        icon: Icons.people_outline,
        color: Colors.green,
      ),
      _StatCard(
        title: 'Tổng phòng',
        value: '$totalRooms',
        icon: Icons.home_work_outlined,
        color: Colors.orange,
      ),
      _StatCard(
        title: 'Giao dịch tháng này',
        value: '$monthlyTransactions',
        icon: Icons.receipt_long_outlined,
        color: Colors.teal,
      ),
      _StatCard(
        title: 'Tài khoản mới tuần này',
        value: '$newAccountsThisWeek',
        icon: Icons.person_add_alt_1_outlined,
        color: Colors.indigo,
      ),
      _StatCard(
        title: 'Báo cáo chờ xử lý',
        value: '$pendingReports',
        icon: Icons.report_gmailerrorred_outlined,
        color: Colors.red,
      ),
    ];

    final revenueValues = List<int>.generate(
      12,
      (index) => math.max(8, (monthlyTransactions ~/ 12) + (index % 4) * 3),
    );
    final monthLabels = [
      'T1',
      'T2',
      'T3',
      'T4',
      'T5',
      'T6',
      'T7',
      'T8',
      'T9',
      'T10',
      'T11',
      'T12',
    ];

    final activities = [
      {
        'title': 'Có $newAccountsThisWeek tài khoản mới trong tuần này',
        'time': 'Đồng bộ từ API',
      },
      {
        'title': '$monthlyTransactions giao dịch thành công trong tháng này',
        'time': 'Đồng bộ từ API',
      },
      {
        'title': '$pendingReports báo cáo vi phạm đang chờ xử lý',
        'time': 'Đồng bộ từ API',
      },
      {
        'title': '$totalRooms phòng đang được quản lý trên hệ thống',
        'time': 'Đồng bộ từ API',
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => NotificationListScreen(
                    title: 'Danh sách thông báo',
                    notifications: _adminNotifications,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.notifications_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dashboard quản trị',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Tổng quan hoạt động toàn hệ thống nhà trọ',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _loadStats,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Làm mới'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AdminAccountsScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.manage_accounts_outlined),
                    label: const Text('Tài khoản'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AdminReportsScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.report_outlined),
                    label: const Text('Báo cáo'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AdminFinanceScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.payments_outlined),
                    label: const Text('Tài chính'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AdminPushNotificationsScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.notifications_active_outlined),
                    label: const Text('Thông báo'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AdminSettingsScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.settings_outlined),
                    label: const Text('Cài đặt'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Giao dịch tháng này',
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$monthlyTransactions',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tài khoản mới tuần này: $newAccountsThisWeek',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Colors.white,
                  size: 40,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            key: const ValueKey('finance_fee_section'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Biểu đồ giao dịch theo tháng',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 180,
                    child: Row(
                      children: [
                        for (
                          var index = 0;
                          index < revenueValues.length;
                          index++
                        )
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Container(
                                    height: revenueValues[index] * 1.6,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF14B8A6),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    monthLabels[index],
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            physics: const NeverScrollableScrollPhysics(),
            children: stats.map((stat) => _StatCardWidget(stat: stat)).toList(),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.manage_accounts_outlined),
              title: const Text('Danh sách tài khoản'),
              subtitle: const Text('Xem và quản lý Chủ trọ, Người thuê'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AdminAccountsScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.report_outlined),
              title: const Text('Danh sách báo cáo vi phạm'),
              subtitle: const Text('Xử lý các tố cáo từ người dùng'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdminReportsScreen()),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: const Text('Tài chính hệ thống'),
              subtitle: const Text(
                'Theo dõi giao dịch, phí nền tảng và xuất báo cáo',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdminFinanceScreen()),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.notifications_active_outlined),
              title: const Text('Gửi thông báo đẩy'),
              subtitle: const Text('Soạn nội dung và xem lịch sử thông báo'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AdminPushNotificationsScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Cài đặt admin'),
              subtitle: const Text(
                'Quản lý admin phụ, hỗ trợ, điều khoản và log',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AdminSettingsScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hoạt động gần đây',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...activities.map(
                    (activity) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.circle,
                            size: 10,
                            color: Colors.teal,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(activity['title']!)),
                          Text(
                            activity['time']!,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tổng quan hệ thống',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Tất cả chủ trọ đang hoạt động trên hệ thống được đồng bộ realtime.',
                  ),
                  const Text(
                    '• Giao dịch tháng này bao gồm các hóa đơn đã thanh toán thành công.',
                  ),
                  const Text(
                    '• Số phòng được tổng hợp từ toàn bộ các tài khoản quản lý.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  late final AdminService _adminService = AdminService(ApiClient());
  final List<AdminReport> _reports = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _statusFilter = 'Tất cả';

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _adminService.getReports();
      final data = response['data'];
      final items = data is List ? data : <dynamic>[];

      if (!mounted) {
        return;
      }

      setState(() {
        _reports
          ..clear()
          ..addAll(
            items.whereType<Map>().map(
              (item) => _adminReportFromJson(Map<String, dynamic>.from(item)),
            ),
          );
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = 'Không thể tải báo cáo vi phạm';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Danh sách báo cáo vi phạm')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Danh sách báo cáo vi phạm')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_errorMessage!),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _loadReports,
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final reports = _reports.where((report) {
      return _statusFilter == 'Tất cả' || report.status == _statusFilter;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Danh sách báo cáo vi phạm')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Quản lý báo cáo vi phạm',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Hiển thị các báo cáo từ người dùng để xử lý nhanh',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['Tất cả', 'Chờ xử lý', 'Đã xử lý'].map((status) {
              return FilterChip(
                label: Text(status),
                selected: _statusFilter == status,
                onSelected: (_) => setState(() => _statusFilter = status),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          ...reports.map((report) {
            final isPending = report.status == 'Chờ xử lý';
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isPending
                      ? Colors.orange.shade50
                      : Colors.green.shade50,
                  child: Icon(
                    Icons.report_outlined,
                    color: isPending ? Colors.orange : Colors.green,
                  ),
                ),
                title: Text(report.sender),
                subtitle: Text(report.content),
                trailing: Chip(
                  label: Text(report.status),
                  backgroundColor: isPending
                      ? Colors.orange.shade50
                      : Colors.green.shade50,
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AdminReportDetailScreen(
                        report: report,
                        onReportUpdated: () => setState(() {}),
                      ),
                    ),
                  );
                },
              ),
            );
          }),
          if (reports.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Center(
                child: Text(
                  'Không có báo cáo phù hợp',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AdminReportDetailScreen extends StatefulWidget {
  const AdminReportDetailScreen({
    required this.report,
    this.onReportUpdated,
    super.key,
  });

  final AdminReport report;
  final VoidCallback? onReportUpdated;

  @override
  State<AdminReportDetailScreen> createState() =>
      _AdminReportDetailScreenState();
}

class _AdminReportDetailScreenState extends State<AdminReportDetailScreen> {
  late final AdminService _adminService = AdminService(ApiClient());
  bool _isResolving = false;

  void _hidePost() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đã ẩn bài đăng: ${widget.report.postTitle}')),
    );
  }

  void _lockViolatingAccount() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Đã khoá tài khoản vi phạm: ${widget.report.reportedUser}',
        ),
      ),
    );
  }

  Future<void> _markHandled() async {
    final reportId = int.tryParse(widget.report.id);
    if (reportId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể xử lý báo cáo này')),
      );
      return;
    }

    final previousStatus = widget.report.status;
    setState(() {
      widget.report.status = 'Đã xử lý';
      _isResolving = true;
    });

    try {
      await _adminService.resolveReport(reportId);
      widget.onReportUpdated?.call();
      if (!mounted) {
        return;
      }
      setState(() {
        _isResolving = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        widget.report.status = previousStatus;
        _isResolving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể xử lý báo cáo: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPending = widget.report.status == 'Chờ xử lý';

    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết báo cáo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.report.sender,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Bài đăng bị tố cáo: ${widget.report.postTitle}',
                            ),
                          ],
                        ),
                      ),
                      Chip(
                        label: Text(widget.report.status),
                        backgroundColor: isPending
                            ? Colors.orange.shade50
                            : Colors.green.shade50,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Nội dung tố cáo',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(widget.report.content),
                  const SizedBox(height: 16),
                  Text('Người bị báo cáo: ${widget.report.reportedUser}'),
                  const SizedBox(height: 6),
                  Text('Mã báo cáo: ${widget.report.id}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: _hidePost,
                    icon: const Icon(Icons.visibility_off_outlined),
                    label: const Text('Ẩn bài đăng'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _lockViolatingAccount,
                    icon: const Icon(Icons.lock_outline),
                    label: const Text('Khoá tài khoản vi phạm'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: _isResolving ? null : _markHandled,
                    icon: _isResolving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: const Text('Đánh dấu đã xử lý'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Thông tin xử lý',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('• Ghi nhận lại log xử lý để kiểm tra sau này.'),
                  const Text(
                    '• Có thể đồng bộ trạng thái báo cáo với hệ thống nội bộ.',
                  ),
                  Text('• Trạng thái hiện tại: ${widget.report.status}'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AdminFinanceScreen extends StatefulWidget {
  const AdminFinanceScreen({super.key});

  @override
  State<AdminFinanceScreen> createState() => _AdminFinanceScreenState();
}

class _AdminFinanceScreenState extends State<AdminFinanceScreen> {
  final _dateController = TextEditingController();
  final _platformFeeController = TextEditingController(text: '5');
  String _ownerFilter = 'Tất cả';
  final List<AdminTransaction> _transactions = [];

  @override
  void dispose() {
    _dateController.dispose();
    _platformFeeController.dispose();
    super.dispose();
  }

  void _exportReport(String format) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Đã tạo file báo cáo $format')));
  }

  @override
  Widget build(BuildContext context) {
    final owners = <String>{
      'Tất cả',
      ..._transactions.map((item) => item.owner),
    }.toList();
    final filteredTransactions = _transactions.where((transaction) {
      final matchesDate =
          _dateController.text.trim().isEmpty ||
          transaction.date.contains(_dateController.text.trim());
      final matchesOwner =
          _ownerFilter == 'Tất cả' || transaction.owner == _ownerFilter;
      return matchesDate && matchesOwner;
    }).toList();
    final totalAmount = filteredTransactions.fold<int>(
      0,
      (sum, transaction) => sum + transaction.amount,
    );
    final feePercent =
        double.tryParse(_platformFeeController.text.replaceAll(',', '.')) ?? 0;
    final feeAmount = (totalAmount * feePercent / 100).round();

    return Scaffold(
      appBar: AppBar(title: const Text('Tài chính hệ thống')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Quản lý tài chính Admin',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Toàn bộ giao dịch trên hệ thống, phí nền tảng và xuất báo cáo',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    key: const ValueKey('finance_export_excel'),
                    onPressed: () => _exportReport('Excel'),
                    icon: const Icon(Icons.table_chart_outlined),
                    label: const Text('Xuất báo cáo Excel'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    key: const ValueKey('finance_export_pdf'),
                    onPressed: () => _exportReport('PDF'),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('Xuất báo cáo PDF'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bộ lọc giao dịch',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Ngày giao dịch'),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    key: const ValueKey('finance_date_filter'),
                    controller: _dateController,
                    decoration: const InputDecoration(
                      hintText: 'dd/mm/yyyy',
                      prefixIcon: Icon(Icons.date_range_outlined),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Chủ trọ'),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    key: const ValueKey('finance_owner_filter'),
                    value: _ownerFilter,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    items: owners
                        .map(
                          (owner) => DropdownMenuItem<String>(
                            value: owner,
                            child: Text(owner),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _ownerFilter = value;
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tổng giao dịch đã lọc',
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${(totalAmount / 1000000).toStringAsFixed(1)}M',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Phí nền tảng ước tính: ${(feeAmount / 1000000).toStringAsFixed(1)}M',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.account_balance_outlined,
                  color: Colors.white,
                  size: 40,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _StatCard(
                title: 'Số giao dịch',
                value: '${filteredTransactions.length}',
                icon: Icons.receipt_long_outlined,
                color: Colors.blue,
              ),
              _StatCard(
                title: 'Tổng giá trị',
                value: '${(totalAmount / 1000000).toStringAsFixed(1)}M',
                icon: Icons.payments_outlined,
                color: Colors.green,
              ),
              _StatCard(
                title: 'Phí nền tảng',
                value: '${feePercent.toStringAsFixed(1)}%',
                icon: Icons.percent_outlined,
                color: Colors.orange,
              ),
              _StatCard(
                title: 'Phí ước tính',
                value: '${(feeAmount / 1000000).toStringAsFixed(1)}M',
                icon: Icons.account_balance_outlined,
                color: Colors.teal,
              ),
            ].map((stat) => _StatCardWidget(stat: stat)).toList(),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cấu hình phí nền tảng',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Phí nền tảng (%)'),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    key: const ValueKey('finance_platform_fee'),
                    controller: _platformFeeController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      suffixText: '%',
                      prefixIcon: Icon(Icons.percent_outlined),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Phí này được áp dụng trên tổng giá trị giao dịch đã lọc.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Giao dịch hệ thống',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text('${filteredTransactions.length} giao dịch'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...filteredTransactions.map((transaction) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.payments_outlined),
                        ),
                        title: Text(
                          '${transaction.amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',')}đ',
                        ),
                        subtitle: Text(
                          '${transaction.date} • ${transaction.owner} • ${transaction.tenant}\n${transaction.description}',
                        ),
                        isThreeLine: true,
                      ),
                    );
                  }),
                  if (filteredTransactions.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Center(
                        child: Text(
                          'Không có giao dịch phù hợp',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class AdminPushNotificationsScreen extends StatefulWidget {
  const AdminPushNotificationsScreen({super.key});

  @override
  State<AdminPushNotificationsScreen> createState() =>
      _AdminPushNotificationsScreenState();
}

class _AdminPushNotificationsScreenState
    extends State<AdminPushNotificationsScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  String _audience = 'Tất cả';
  final List<AdminNotification> _history = [];
  late final AdminService _adminService = AdminService(ApiClient());
  bool _isSending = false;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _sendNotification() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty || content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập tiêu đề và nội dung thông báo'),
        ),
      );
      return;
    }

    final targetRole = switch (_audience) {
      'Chỉ Chủ trọ' => 'chu_tro',
      'Chỉ Người thuê' => 'nguoi_thue',
      _ => null,
    };

    setState(() {
      _isSending = true;
    });

    try {
      await _adminService.sendNotification(
        title: title,
        message: content,
        targetRole: targetRole,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _history.insert(
          0,
          AdminNotification(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            title: title,
            content: content,
            audience: _audience,
            sentAt: 'Vừa gửi',
          ),
        );
        _titleController.clear();
        _contentController.clear();
        _audience = 'Tất cả';
        _isSending = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã gửi thông báo')));
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isSending = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể gửi thông báo: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gửi thông báo đẩy')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Soạn và gửi thông báo đến người dùng',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Chọn đối tượng nhận và theo dõi lịch sử các thông báo đã gửi',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Nội dung thông báo',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Tổng thông báo đã gửi: ${_history.length}',
                    key: const ValueKey('push_history_count'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('push_title_field'),
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Tiêu đề',
                      prefixIcon: Icon(Icons.title_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('push_content_field'),
                    controller: _contentController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Nội dung thông báo',
                      prefixIcon: Icon(Icons.message_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Đối tượng nhận'),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    key: const ValueKey('push_audience_selector'),
                    segments: const [
                      ButtonSegment(value: 'Tất cả', label: Text('Tất cả')),
                      ButtonSegment(
                        value: 'Chỉ Chủ trọ',
                        label: Text('Chỉ Chủ trọ'),
                      ),
                      ButtonSegment(
                        value: 'Chỉ Người thuê',
                        label: Text('Chỉ Người thuê'),
                      ),
                    ],
                    selected: {_audience},
                    onSelectionChanged: (selection) {
                      setState(() {
                        _audience = selection.first;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const ValueKey('push_send_now_button'),
                    onPressed: _isSending ? null : _sendNotification,
                    icon: _isSending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_outlined),
                    label: const Text('Gửi ngay'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lịch sử thông báo đã gửi (${_history.length})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._history.map((item) {
                    return Card(
                      key: ValueKey('admin_notification_${item.id}'),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.notifications_outlined),
                        ),
                        title: Text(item.title),
                        subtitle: Text(
                          '${item.audience} • ${item.sentAt}\n${item.content}',
                        ),
                        isThreeLine: true,
                      ),
                    );
                  }),
                  if (_history.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Center(
                        child: Text(
                          'Chưa có thông báo nào',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  final _supportPhoneController = TextEditingController(text: '0909 111 222');
  final _supportEmailController = TextEditingController(
    text: 'support@roomtro.com',
  );
  final _newAdminNameController = TextEditingController();
  final _newAdminEmailController = TextEditingController();
  final List<AdminSubAccount> _subAdmins = [];
  final List<AdminActivityLog> _activityLogs = [];

  @override
  void dispose() {
    _supportPhoneController.dispose();
    _supportEmailController.dispose();
    _newAdminNameController.dispose();
    _newAdminEmailController.dispose();
    super.dispose();
  }

  void _addSubAdmin() {
    final name = _newAdminNameController.text.trim();
    final email = _newAdminEmailController.text.trim();

    if (name.isEmpty || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập tên và email admin phụ')),
      );
      return;
    }

    setState(() {
      _subAdmins.insert(
        0,
        AdminSubAccount(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: name,
          email: email,
          role: 'Admin phụ',
        ),
      );
      _activityLogs.insert(
        0,
        AdminActivityLog(
          title: 'Thêm admin phụ',
          detail: '$name đã được cấp quyền admin phụ',
          time: 'Vừa xong',
        ),
      );
      _newAdminNameController.clear();
      _newAdminEmailController.clear();
    });
  }

  void _removeSubAdmin(AdminSubAccount admin) {
    setState(() {
      _subAdmins.removeWhere((item) => item.id == admin.id);
      _activityLogs.insert(
        0,
        AdminActivityLog(
          title: 'Xoá admin phụ',
          detail: '${admin.name} đã bị xoá khỏi danh sách',
          time: 'Vừa xong',
        ),
      );
    });
  }

  void _saveSupportConfig() {
    setState(() {
      _activityLogs.insert(
        0,
        AdminActivityLog(
          title: 'Cập nhật liên hệ hỗ trợ',
          detail:
              'Số ${_supportPhoneController.text} • Email ${_supportEmailController.text}',
          time: 'Vừa xong',
        ),
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã lưu thông tin liên hệ hỗ trợ')),
    );
  }

  void _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_logged_in', false);
    await prefs.setString('user_role', 'owner');
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const RoomTroApp()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt Admin')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Cấu hình hệ thống quản trị',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Quản lý admin phụ, liên hệ hỗ trợ, điều khoản và log hoạt động',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const ValueKey('admin_settings_logout_button'),
            onPressed: _logout,
            icon: const Icon(Icons.logout_outlined),
            label: const Text('Đăng xuất'),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Danh sách tài khoản Admin',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('admin_settings_new_admin_name'),
                    controller: _newAdminNameController,
                    decoration: const InputDecoration(
                      labelText: 'Tên admin phụ',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('admin_settings_new_admin_email'),
                    controller: _newAdminEmailController,
                    decoration: const InputDecoration(
                      labelText: 'Email admin phụ',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const ValueKey('admin_settings_add_admin_button'),
                    onPressed: _addSubAdmin,
                    icon: const Icon(Icons.person_add_alt_1_outlined),
                    label: const Text('Thêm admin phụ'),
                  ),
                  const SizedBox(height: 16),
                  ..._subAdmins.map((admin) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.admin_panel_settings_outlined),
                        ),
                        title: Text(admin.name),
                        subtitle: Text('${admin.email} • ${admin.role}'),
                        trailing: IconButton(
                          key: ValueKey('admin_settings_delete_${admin.id}'),
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _removeSubAdmin(admin),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Thông tin liên hệ hỗ trợ',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('admin_settings_support_phone'),
                    controller: _supportPhoneController,
                    decoration: const InputDecoration(
                      labelText: 'Số điện thoại hỗ trợ',
                      prefixIcon: Icon(Icons.call_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('admin_settings_support_email'),
                    controller: _supportEmailController,
                    decoration: const InputDecoration(
                      labelText: 'Email hỗ trợ',
                      prefixIcon: Icon(Icons.mail_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    key: const ValueKey('admin_settings_save_support_button'),
                    onPressed: _saveSupportConfig,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Lưu thông tin hỗ trợ'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Điều khoản sử dụng',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Tài khoản admin phụ chỉ được cấp bởi admin chính.',
                  ),
                  const Text(
                    '• Thông tin hỗ trợ phải được cập nhật chính xác trước khi công bố.',
                  ),
                  const Text(
                    '• Mọi thao tác quản trị đều được ghi lại trong log hệ thống.',
                  ),
                  const Text(
                    '• Không chia sẻ quyền quản trị cho bên thứ ba trái phép.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Log hoạt động hệ thống',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._activityLogs.map((log) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.history_outlined),
                        ),
                        title: Text(log.title),
                        subtitle: Text('${log.detail}\n${log.time}'),
                        isThreeLine: true,
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AdminAccountsScreen extends StatefulWidget {
  const AdminAccountsScreen({super.key});

  @override
  State<AdminAccountsScreen> createState() => _AdminAccountsScreenState();
}

class _AdminAccountsScreenState extends State<AdminAccountsScreen> {
  late final AdminService _adminService = AdminService(ApiClient());
  final List<AdminAccount> _accounts = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _roleFilter = 'Tất cả';

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _adminService.getUsers();
      final data = response['data'];
      final items = data is List ? data : <dynamic>[];

      if (!mounted) {
        return;
      }

      setState(() {
        _accounts
          ..clear()
          ..addAll(
            items.whereType<Map>().map(
              (item) => _adminAccountFromJson(Map<String, dynamic>.from(item)),
            ),
          );
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = 'Không thể tải danh sách tài khoản';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Danh sách tài khoản')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Danh sách tài khoản')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_errorMessage!),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _loadAccounts,
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final accounts = _accounts.where((account) {
      return _roleFilter == 'Tất cả' || account.role == _roleFilter;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Danh sách tài khoản')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Quản lý tài khoản hệ thống',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Danh sách gồm cả Chủ trọ và Người thuê',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['Tất cả', 'Chủ trọ', 'Người thuê'].map((role) {
              return FilterChip(
                label: Text(role),
                selected: _roleFilter == role,
                onSelected: (_) => setState(() => _roleFilter = role),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          ...accounts.map((account) {
            final isLocked = account.status == 'Bị khoá';
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isLocked
                      ? Colors.red.shade50
                      : Colors.teal.shade50,
                  child: Icon(
                    account.role == 'Chủ trọ'
                        ? Icons.apartment_outlined
                        : Icons.person_outline,
                    color: isLocked ? Colors.red : Colors.teal,
                  ),
                ),
                title: Text(account.name),
                subtitle: Text('${account.email} • ${account.role}'),
                trailing: Chip(
                  label: Text(account.status),
                  backgroundColor: isLocked
                      ? Colors.red.shade50
                      : Colors.green.shade50,
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AdminAccountDetailScreen(
                        account: account,
                        onAccountUpdated: () => setState(() {}),
                      ),
                    ),
                  );
                },
              ),
            );
          }),
          if (accounts.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Center(
                child: Text(
                  'Không có tài khoản phù hợp',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AdminAccountDetailScreen extends StatefulWidget {
  const AdminAccountDetailScreen({
    required this.account,
    this.onAccountUpdated,
    super.key,
  });

  final AdminAccount account;
  final VoidCallback? onAccountUpdated;

  @override
  State<AdminAccountDetailScreen> createState() =>
      _AdminAccountDetailScreenState();
}

class _AdminAccountDetailScreenState extends State<AdminAccountDetailScreen> {
  late final AdminService _adminService = AdminService(ApiClient());
  bool _isTogglingLock = false;
  bool _isResettingPassword = false;

  Future<void> _toggleLock() async {
    final userId = int.tryParse(widget.account.id);
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể thay đổi trạng thái tài khoản này'),
        ),
      );
      return;
    }

    final previousStatus = widget.account.status;
    final nextStatus = previousStatus == 'Hoạt động' ? 'Bị khoá' : 'Hoạt động';

    setState(() {
      widget.account.status = nextStatus;
      _isTogglingLock = true;
    });

    try {
      await _adminService.toggleLockUser(userId);
      widget.onAccountUpdated?.call();
      if (!mounted) {
        return;
      }
      setState(() {
        _isTogglingLock = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        widget.account.status = previousStatus;
        _isTogglingLock = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể khoá/mở khoá tài khoản: $error')),
      );
    }
  }

  Future<void> _resetPassword() async {
    final userId = int.tryParse(widget.account.id);
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể reset mật khẩu cho tài khoản này'),
        ),
      );
      return;
    }

    setState(() {
      _isResettingPassword = true;
    });

    try {
      await _adminService.resetPassword(userId);
      if (!mounted) {
        return;
      }

      setState(() {
        _isResettingPassword = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã reset mật khẩu thành công')),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isResettingPassword = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể reset mật khẩu: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLocked = widget.account.status == 'Bị khoá';

    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết tài khoản')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: isLocked
                            ? Colors.red.shade50
                            : Colors.teal.shade50,
                        child: Icon(
                          widget.account.role == 'Chủ trọ'
                              ? Icons.apartment_outlined
                              : Icons.person_outline,
                          color: isLocked ? Colors.red : Colors.teal,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.account.name,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(widget.account.role),
                          ],
                        ),
                      ),
                      Chip(
                        label: Text(widget.account.status),
                        backgroundColor: isLocked
                            ? Colors.red.shade50
                            : Colors.green.shade50,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Email: ${widget.account.email}'),
                  const SizedBox(height: 6),
                  Text('Mã tài khoản: ${widget.account.id}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: _isTogglingLock ? null : _toggleLock,
                    icon: _isTogglingLock
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            isLocked
                                ? Icons.lock_open_outlined
                                : Icons.lock_outline,
                          ),
                    label: Text(
                      isLocked ? 'Mở khoá tài khoản' : 'Khoá tài khoản',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _isResettingPassword ? null : _resetPassword,
                    icon: _isResettingPassword
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.restart_alt_outlined),
                    label: const Text('Reset mật khẩu'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hoạt động gần đây',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('• Đăng nhập hệ thống 2 giờ trước'),
                  const Text('• Cập nhật hồ sơ 1 ngày trước'),
                  const Text('• Thay đổi mật khẩu 3 ngày trước'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({required this.onBackToLogin, super.key});

  final VoidCallback onBackToLogin;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã gửi hướng dẫn khôi phục mật khẩu!')),
      );
      widget.onBackToLogin();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFECFEF6), Color(0xFFF8FAFC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.lock_reset_outlined,
                          size: 64,
                          color: Colors.teal.shade700,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Khôi phục mật khẩu',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Nhập email để nhận hướng dẫn đổi mật khẩu',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _emailController,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.email_outlined),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Vui lòng nhập email';
                            }
                            if (!value.contains('@')) {
                              return 'Email không hợp lệ';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _submit,
                          icon: const Icon(Icons.send_outlined),
                          label: const Text('Gửi liên kết'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: widget.onBackToLogin,
                          child: const Text('Quay lại đăng nhập'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({required this.onBackToLogin, super.key});

  final VoidCallback onBackToLogin;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đăng ký thành công!')));
      widget.onBackToLogin();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFECFEF6), Color(0xFFF8FAFC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.person_add_alt_1_outlined,
                          size: 64,
                          color: Colors.teal.shade700,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Đăng ký tài khoản',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tạo tài khoản để quản lý nhà trọ',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Họ và tên',
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Vui lòng nhập họ tên';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _emailController,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.email_outlined),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Vui lòng nhập email';
                            }
                            if (!value.contains('@')) {
                              return 'Email không hợp lệ';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Mật khẩu',
                            prefixIcon: const Icon(Icons.lock_outline),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Vui lòng nhập mật khẩu';
                            }
                            if (value.length < 6) {
                              return 'Mật khẩu ít nhất 6 ký tự';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirmPassword,
                          decoration: InputDecoration(
                            labelText: 'Xác nhận mật khẩu',
                            prefixIcon: const Icon(Icons.lock_outline),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirmPassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscureConfirmPassword =
                                      !_obscureConfirmPassword;
                                });
                              },
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Vui lòng xác nhận mật khẩu';
                            }
                            if (value != _passwordController.text) {
                              return 'Mật khẩu không khớp';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _submit,
                          icon: const Icon(Icons.person_add_alt_1),
                          label: const Text('Đăng ký'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: widget.onBackToLogin,
                          child: const Text('Đã có tài khoản? Đăng nhập'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({required this.onLogout, super.key});

  final Future<void> Function() onLogout;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ApiClient _apiClient = ApiClient();
  late final RoomService _roomService = RoomService(_apiClient);
  late final InvoiceService _invoiceService = InvoiceService(_apiClient);

  int _selectedIndex = 0;
  String _searchQuery = '';
  String _statusFilter = 'Tất cả';
  bool _isLoading = true;
  String? _errorMessage;
  List<Room> _rooms = const [];
  List<Map<String, dynamic>> _invoices = const [];
  List<RevenueMonthPoint> _revenueSeries = const [];

  int get _totalRooms => _rooms.length;
  int get _occupiedRooms =>
      _rooms.where((room) => room.status == 'da_thue').length;
  int get _vacantRooms => _rooms.where((room) => room.status == 'trong').length;
  int get _maintenanceRooms =>
      _rooms.where((room) => room.status == 'bao_tri').length;

  double get _monthlyRevenue => _monthlyRevenueFor(DateTime.now());

  double _monthlyRevenueFor(DateTime month) {
    final target = _monthKey(month);
    return _invoices.fold<double>(0, (sum, invoice) {
      final invoiceMonth = invoice['month']?.toString() ?? '';
      final status = invoice['status']?.toString() ?? '';
      final amount = _asDouble(invoice['amount']);
      if (invoiceMonth == target && status == 'da_thu') {
        return sum + amount;
      }
      return sum;
    });
  }

  String _monthKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  DateTime _parseMonthKey(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length != 2) {
      return DateTime.now();
    }
    return DateTime(int.parse(parts[0]), int.parse(parts[1]));
  }

  double _asDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  int _createdAtMillis(Map<String, dynamic> invoice) {
    final raw = invoice['created_at']?.toString();
    if (raw == null || raw.isEmpty) {
      return 0;
    }
    return DateTime.tryParse(raw)?.millisecondsSinceEpoch ?? 0;
  }

  String _recentInvoiceTitle(Map<String, dynamic> invoice) {
    final roomName = invoice['room_name']?.toString() ?? 'Phòng';
    final status = invoice['status']?.toString() ?? '';
    final amount = _asDouble(invoice['amount']);
    final month = invoice['month']?.toString() ?? '';
    final amountText = '${(amount / 1000000).toStringAsFixed(1)}M';

    if (status == 'da_thu') {
      return 'Đã thu $amountText cho $roomName ($month)';
    }

    return 'Tạo hóa đơn $amountText cho $roomName ($month)';
  }

  List<Room> _mapRooms(List<dynamic> data) {
    return data.map((item) {
      final map = item as Map<String, dynamic>;
      return Room(
        id: map['id']?.toString() ?? '',
        name: map['name']?.toString() ?? '',
        floor: map['floor']?.toString() ?? '',
        price: _asDouble(map['price']) == 0
            ? '0'
            : '${_asDouble(map['price']) / 1000000}M',
        status: _mapRoomStatus(map['status']?.toString()),
        tenant: '-',
        description: map['description']?.toString() ?? '',
      );
    }).toList();
  }

  Future<void> _handleSaveRoom(Room room, Room? originalRoom) async {
    setState(() {
      final existingIndex = _rooms.indexWhere((item) => item.id == room.id);
      if (existingIndex >= 0) {
        _rooms[existingIndex] = room;
      } else {
        _rooms = [room, ..._rooms];
      }
    });
  }

  void _handleDeleteRoom(Room room) {
    setState(() {
      _rooms = _rooms.where((item) => item.id != room.id).toList();
    });
  }

  void _toggleBillStatus(Bill bill) {
    setState(() {
      bill.isPaid = !bill.isPaid;
    });
  }

  String _mapRoomStatus(String? status) {
    switch (status) {
      case 'da_thue':
        return 'Đã thuê';
      case 'bao_tri':
        return 'Bảo trì';
      default:
        return 'Còn trống';
    }
  }

  List<RevenueMonthPoint> _buildRevenueSeries() {
    final now = DateTime.now();
    final points = <RevenueMonthPoint>[];
    for (var i = 5; i >= 0; i--) {
      final date = DateTime(now.year, now.month - i, 1);
      final revenue = _invoices.fold<double>(0, (sum, invoice) {
        final invoiceMonth = invoice['month']?.toString() ?? '';
        final status = invoice['status']?.toString() ?? '';
        final amount = _asDouble(invoice['amount']);
        if (status == 'da_thu' && invoiceMonth == _monthKey(date)) {
          return sum + amount;
        }
        return sum;
      });
      points.add(RevenueMonthPoint(label: 'T${date.month}', amount: revenue));
    }
    return points;
  }

  List<Map<String, String>> _buildRecentActivity() {
    final sorted = List<Map<String, dynamic>>.from(_invoices)
      ..sort((a, b) => _createdAtMillis(b).compareTo(_createdAtMillis(a)));

    return sorted.take(5).map((invoice) {
      return {
        'title': _recentInvoiceTitle(invoice),
        'time': _relativeTime(invoice['created_at']?.toString()),
      };
    }).toList();
  }

  String _relativeTime(String? raw) {
    if (raw == null || raw.isEmpty) {
      return 'Vừa xong';
    }

    final createdAt = DateTime.tryParse(raw);
    if (createdAt == null) {
      return 'Vừa xong';
    }

    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) {
      return 'Vừa xong';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} phút trước';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours} giờ trước';
    }
    return '${diff.inDays} ngày trước';
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _roomService.getRooms(),
        _invoiceService.getInvoices(),
      ]);

      final roomsResponse = results[0];
      final invoicesResponse = results[1];

      final roomsData = roomsResponse['data'];
      final invoicesData = invoicesResponse['data'];

      final rooms = roomsData is List ? _mapRooms(roomsData) : <Room>[];
      final invoices = invoicesData is List
          ? List<Map<String, dynamic>>.from(
              invoicesData.map(
                (item) => Map<String, dynamic>.from(item as Map),
              ),
            )
          : <Map<String, dynamic>>[];

      if (!mounted) {
        return;
      }

      setState(() {
        _rooms = rooms;
        _invoices = invoices;
        _revenueSeries = _buildRevenueSeries();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Không thể tải dữ liệu dashboard. Vui lòng thử lại.';
        _isLoading = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  void _openRoomDetail(Room room) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            RoomDetailScreen(room: room, onSaveRoom: _handleSaveRoom),
      ),
    );
  }

  void _openRoomForm({Room? room}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoomFormScreen(room: room, onSave: _handleSaveRoom),
      ),
    );
  }

  void _openOwnerNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationListScreen(
          title: 'Danh sách thông báo',
          notifications: const [],
        ),
      ),
    );
  }

  Widget _buildCurrentTab() {
    switch (_selectedIndex) {
      case 0:
        return _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_errorMessage!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _loadDashboardData,
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),
              )
            : OverviewTab(
                rooms: _rooms,
                revenueSeries: _revenueSeries,
                recentActivities: _buildRecentActivity(),
                totalRevenueThisMonth: _monthlyRevenue,
                onAddRoom: _openRoomForm,
              );
      case 1:
        return RoomsTab();
      case 2:
        return const TenantsTab();
      case 3:
        return BillsTab();
      case 4:
      default:
        return SettingsTab(onLogout: widget.onLogout);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý phòng trọ'),
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: _openOwnerNotifications,
            icon: const Icon(Icons.notifications_outlined),
          ),
        ],
      ),
      body: _buildCurrentTab(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Tổng quan',
          ),
          NavigationDestination(
            icon: Icon(Icons.meeting_room_outlined),
            label: 'Phòng',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: 'Khách',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Hóa đơn',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Cài đặt',
          ),
        ],
      ),
      floatingActionButton: _selectedIndex == 1
          ? FloatingActionButton.extended(
              onPressed: () => _openRoomForm(),
              icon: const Icon(Icons.add),
              label: const Text('Thêm phòng'),
            )
          : null,
    );
  }
}

class TenantHomePage extends StatefulWidget {
  const TenantHomePage({required this.onLogout, super.key});

  final Future<void> Function() onLogout;

  @override
  State<TenantHomePage> createState() => _TenantHomePageState();
}

class _TenantHomePageState extends State<TenantHomePage> {
  int _selectedIndex = 0;

  Widget _buildCurrentTab() {
    switch (_selectedIndex) {
      case 0:
        return const TenantOverviewTab();
      case 1:
        return const TenantBillsTab();
      case 2:
        return const TenantNotificationsTab();
      case 3:
        return const TenantSupportTab();
      case 4:
        return const TenantProfileTab();
      case 5:
      default:
        return TenantSettingsTab(onLogout: widget.onLogout);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cổng thông tin người thuê'),
        centerTitle: false,
      ),
      body: _buildCurrentTab(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (value) =>
            setState(() => _selectedIndex = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Tổng quan',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Hóa đơn',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            label: 'Thông báo',
          ),
          NavigationDestination(
            icon: Icon(Icons.support_agent_outlined),
            label: 'Hỗ trợ',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Hồ sơ',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Cài đặt',
          ),
        ],
      ),
    );
  }
}

class TenantOverviewTab extends StatefulWidget {
  const TenantOverviewTab({super.key});

  @override
  State<TenantOverviewTab> createState() => _TenantOverviewTabState();
}

class _TenantOverviewTabState extends State<TenantOverviewTab> {
  final ApiClient _apiClient = ApiClient();
  late final TenantService _tenantService = TenantService(_apiClient);
  late final RoomService _roomService = RoomService(_apiClient);
  late final NotificationService _notificationService = NotificationService(
    _apiClient,
  );

  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _room;
  Map<String, dynamic>? _contract;
  List<TenantNotificationItem> _notifications = [];
  List<Map<String, dynamic>> _suggestions = [];

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  String _mapStatus(String? status) {
    switch (status) {
      case 'da_thue':
        return 'Đã thuê';
      case 'bao_tri':
        return 'Bảo trì';
      case 'trong':
        return 'Trống';
      default:
        return status ?? '-';
    }
  }

  String _formatDate(dynamic value) {
    final raw = value?.toString() ?? '';
    if (raw.isEmpty) {
      return '-';
    }

    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return raw;
    }

    return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  }

  String _formatPrice(dynamic value) {
    final amount = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '') ?? 0;
    if (amount == 0) {
      return '0';
    }

    return '${(amount / 1000000).toStringAsFixed(1)}M';
  }

  String _formatTime(dynamic value) {
    final raw = value?.toString() ?? '';
    if (raw.isEmpty) {
      return '-';
    }

    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return raw;
    }

    final diff = DateTime.now().difference(parsed);
    if (diff.inMinutes < 1) {
      return 'Vừa xong';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} phút trước';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours} giờ trước';
    }
    return '${diff.inDays} ngày trước';
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final role = await _apiClient.readRole();
      final isLandlord = role == 'chu_tro';

      final futures = <Future<Map<String, dynamic>>>[
        _tenantService.getMyRoom(),
        _tenantService.getMyContract(),
        _notificationService.getNotifications(),
      ];

      if (isLandlord) {
        futures.add(_roomService.getRooms());
      }

      final results = await Future.wait(futures);

      final roomResponse = results[0];
      final contractResponse = results[1];
      final notificationsResponse = results[2];
      final roomsResponse = isLandlord ? results[3] : roomResponse;

      final notificationsData = notificationsResponse['data'];
      final notifications = notificationsData is List
          ? notificationsData.take(3).map((item) {
              final map = Map<String, dynamic>.from(item as Map);
              return TenantNotificationItem(
                id: map['id']?.toString() ?? '',
                title: map['title']?.toString() ?? '',
                message: map['message']?.toString() ?? '',
                time: _formatTime(map['created_at']),
                isRead: map['is_read'] == 1 || map['is_read'] == true,
              );
            }).toList()
          : <TenantNotificationItem>[];

        final suggestions = isLandlord
          ? roomsResponse['data'] is List
            ? (roomsResponse['data'] as List)
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .where((room) => room['status']?.toString() == 'trong')
              .take(4)
              .toList()
            : <Map<String, dynamic>>[]
          : roomResponse['data'] is Map
            ? [Map<String, dynamic>.from(roomResponse['data'] as Map)]
            : <Map<String, dynamic>>[];

      if (!mounted) {
        return;
      }

      setState(() {
        _room = roomResponse['data'] is Map
            ? Map<String, dynamic>.from(roomResponse['data'] as Map)
            : null;
        _contract = contractResponse['data'] is Map
            ? Map<String, dynamic>.from(contractResponse['data'] as Map)
            : null;
        _notifications = notifications;
        _suggestions = suggestions;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Không thể tải tổng quan người thuê. Vui lòng thử lại.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loadDashboard,
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    final roomName = _room?['name']?.toString() ?? '-';
    final roomPrice = _room?['price'] != null
        ? _formatPrice(_room!['price'])
        : '-';
    final roomStatus = _mapStatus(_room?['status']?.toString());
    final contractEnd = _formatDate(_contract?['contract_end']);
    final ownerPhone = _room?['owner_phone']?.toString() ?? '-';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFFECFEF6),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Phòng của bạn',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text('$roomName • Giá $roomPrice/tháng'),
                const SizedBox(height: 8),
                Text(
                  'Trạng thái: $roomStatus • Hợp đồng còn hiệu lực đến $contractEnd',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Thông báo nhanh',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                if (_notifications.isEmpty)
                  const Text('Chưa có thông báo mới')
                else
                  ..._notifications.map(
                    (notification) => Text('• ${notification.title}'),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hỗ trợ',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text('Liên hệ quản lý: $ownerPhone'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Gợi ý vài phòng',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: _suggestions.map((suggestion) {
            final suggestionRoom = Room(
              id:
                  suggestion['id']?.toString() ??
                  suggestion['name']?.toString() ??
                  '',
              name: suggestion['name']?.toString() ?? '',
              floor: suggestion['floor']?.toString() ?? '',
              price: suggestion['price'] is num
                  ? _formatPrice(suggestion['price'])
                  : suggestion['price']?.toString() ?? '',
              status: _mapStatus(suggestion['status']?.toString()),
              tenant: '-',
              description:
                  suggestion['description']?.toString() ??
                  'Thông tin phòng đang được cập nhật.',
            );
            return SizedBox(
              width: 160,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.home_work_outlined, color: Colors.teal),
                      const SizedBox(height: 8),
                      Text(
                        suggestion['name']!,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${suggestion['floor']} • ${suggestion['price']}/tháng',
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                TenantRoomDetailScreen(room: suggestionRoom),
                          ),
                        ),
                        child: const Text('Xem phòng'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class TenantBillsTab extends StatefulWidget {
  const TenantBillsTab({super.key});

  @override
  State<TenantBillsTab> createState() => _TenantBillsTabState();
}

class _TenantBillsTabState extends State<TenantBillsTab> {
  final ApiClient _apiClient = ApiClient();
  late final InvoiceService _invoiceService = InvoiceService(_apiClient);

  bool _isLoading = true;
  String? _errorMessage;
  List<TenantInvoiceItem> _bills = [];

  @override
  void initState() {
    super.initState();
    _loadBills();
  }

  String _formatAmount(dynamic value) {
    final amount = value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '') ?? 0;
    return amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );
  }

  String _displayMonth(String month) {
    if (month.length == 7 && month.contains('-')) {
      final parts = month.split('-');
      return 'Tháng ${parts[1]}/${parts[0]}';
    }
    return month;
  }

  Future<void> _loadBills() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _invoiceService.getMyInvoices();
      final data = response['data'];
      final bills = data is List
          ? data.map((item) {
              final map = Map<String, dynamic>.from(item as Map);
              return TenantInvoiceItem(
                id: map['id']?.toString() ?? '',
                month: _displayMonth(map['month']?.toString() ?? ''),
                amount: _formatAmount(map['amount']),
                detail: map['room_name']?.toString().isNotEmpty == true
                    ? 'Phòng: ${map['room_name']}'
                    : 'Tiền phòng',
                status: map['status']?.toString() ?? 'chua_thu',
              );
            }).toList()
          : <TenantInvoiceItem>[];

      if (!mounted) {
        return;
      }

      setState(() {
        _bills = bills;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Không thể tải danh sách hóa đơn. Vui lòng thử lại.';
        _isLoading = false;
      });
    }
  }

  void _markPaidLocally(String invoiceId) {
    setState(() {
      final index = _bills.indexWhere((item) => item.id == invoiceId);
      if (index >= 0) {
        _bills[index] = TenantInvoiceItem(
          id: _bills[index].id,
          month: _bills[index].month,
          amount: _bills[index].amount,
          detail: _bills[index].detail,
          status: 'da_thu',
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _loadBills, child: const Text('Thử lại')),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _bills.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final bill = _bills[index];
        final isPaid = bill.isPaid;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        bill.month,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Chip(
                      label: Text(isPaid ? 'Đã thanh toán' : 'Chưa thanh toán'),
                      backgroundColor: isPaid
                          ? Colors.green.shade50
                          : Colors.orange.shade50,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Số tiền: ${bill.amount}'),
                const SizedBox(height: 4),
                Text(bill.detail),
                const SizedBox(height: 8),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => TenantBillDetailScreen(
                              invoice: bill,
                              onPaid: _markPaidLocally,
                            ),
                          ),
                        );
                      },
                      child: const Text('Xem chi tiết'),
                    ),
                    const SizedBox(width: 8),
                    if (!isPaid)
                      FilledButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => TenantBillDetailScreen(
                                invoice: bill,
                                onPaid: _markPaidLocally,
                              ),
                            ),
                          );
                        },
                        child: const Text('Thanh toán'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class TenantNotificationsTab extends StatefulWidget {
  const TenantNotificationsTab({super.key});

  @override
  State<TenantNotificationsTab> createState() => _TenantNotificationsTabState();
}

class _TenantNotificationsTabState extends State<TenantNotificationsTab> {
  final ApiClient _apiClient = ApiClient();
  late final NotificationService _notificationService = NotificationService(
    _apiClient,
  );

  bool _isLoading = true;
  String? _errorMessage;
  List<TenantNotificationItem> _notifications = [];

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  String _formatTime(dynamic value) {
    final raw = value?.toString() ?? '';
    if (raw.isEmpty) {
      return '-';
    }

    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return raw;
    }

    final diff = DateTime.now().difference(parsed);
    if (diff.inMinutes < 1) {
      return 'Vừa xong';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} phút trước';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours} giờ trước';
    }
    return '${diff.inDays} ngày trước';
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _notificationService.getNotifications();
      final data = response['data'];
      final notifications = data is List
          ? data.map((item) {
              final map = Map<String, dynamic>.from(item as Map);
              return TenantNotificationItem(
                id: map['id']?.toString() ?? '',
                title: map['title']?.toString() ?? '',
                message: map['message']?.toString() ?? '',
                time: _formatTime(map['created_at']),
                isRead: map['is_read'] == 1 || map['is_read'] == true,
              );
            }).toList()
          : <TenantNotificationItem>[];

      if (!mounted) {
        return;
      }

      setState(() {
        _notifications = notifications;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Không thể tải danh sách thông báo. Vui lòng thử lại.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openNotification(TenantNotificationItem item) async {
    if (!item.isRead) {
      try {
        await _notificationService.markAsRead(int.parse(item.id));
        if (!mounted) {
          return;
        }
        setState(() {
          item.isRead = true;
        });
      } catch (error) {
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
        return;
      }
    }

    if (!mounted) {
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TenantNotificationDetailScreen(
          title: item.title,
          desc: item.message,
          time: item.time,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loadNotifications,
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _notifications.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = _notifications[index];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: item.isRead
                  ? Colors.grey.shade200
                  : Colors.teal.shade50,
              child: const Icon(Icons.notifications_active_outlined),
            ),
            title: Text(
              item.title,
              style: TextStyle(
                fontWeight: item.isRead ? FontWeight.normal : FontWeight.bold,
              ),
            ),
            subtitle: Text(item.message),
            trailing: Text(
              item.time,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            onTap: () => _openNotification(item),
          ),
        );
      },
    );
  }
}

class TenantSupportTab extends StatefulWidget {
  const TenantSupportTab({super.key});

  @override
  State<TenantSupportTab> createState() => _TenantSupportTabState();
}

class _TenantSupportTabState extends State<TenantSupportTab> {
  final ApiClient _apiClient = ApiClient();
  late final SupportService _supportService = SupportService(_apiClient);

  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _showContactSheet(BuildContext context) async {
    const phoneNumber = '0909 111 222';
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Liên hệ chủ trọ',
                style: Theme.of(
                  sheetContext,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text('Số điện thoại liên hệ nhanh:'),
              const SizedBox(height: 8),
              SelectableText(
                phoneNumber,
                style: Theme.of(sheetContext).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () async {
                  final phoneUri = Uri.parse('tel:$phoneNumber');
                  if (await canLaunchUrl(phoneUri)) {
                    await launchUrl(
                      phoneUri,
                      mode: LaunchMode.externalApplication,
                    );
                  }
                },
                icon: const Icon(Icons.call_outlined),
                label: const Text('Gọi điện'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _sendSupportRequest() async {
    if (_isSubmitting) {
      return;
    }

    final title = _titleController.text.trim();
    final message = _messageController.text.trim();
    if (title.isEmpty || message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập tiêu đề và nội dung hỗ trợ'),
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await _supportService.sendRequest(title: title, message: message);
      if (!mounted) {
        return;
      }
      _titleController.clear();
      _messageController.clear();
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const TenantSupportResultScreen()),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Yêu cầu hỗ trợ',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Tiêu đề',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _messageController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Nội dung',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _isSubmitting ? null : _sendSupportRequest,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_outlined),
                  label: Text(_isSubmitting ? 'Đang gửi...' : 'Gửi yêu cầu'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(Icons.call_outlined),
            title: const Text('Liên hệ chủ trọ'),
            subtitle: const Text('0909 111 222'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showContactSheet(context),
          ),
        ),
      ],
    );
  }
}

class TenantProfileTab extends StatefulWidget {
  const TenantProfileTab({super.key});

  @override
  State<TenantProfileTab> createState() => _TenantProfileTabState();
}

class _TenantProfileTabState extends State<TenantProfileTab> {
  final ApiClient _apiClient = ApiClient();
  late final TenantService _tenantService = TenantService(_apiClient);
  late final InvoiceService _invoiceService = InvoiceService(_apiClient);

  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _room;
  Map<String, dynamic>? _contract;
  List<TenantInvoiceItem> _invoices = [];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  String _formatDate(dynamic value) {
    final raw = value?.toString() ?? '';
    if (raw.isEmpty) {
      return '-';
    }

    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return raw;
    }

    return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  }

  String _formatMonth(String month) {
    if (month.length == 7 && month.contains('-')) {
      final parts = month.split('-');
      return 'Tháng ${parts[1]}/${parts[0]}';
    }
    return month;
  }

  String _formatStatus(String? status) {
    switch (status) {
      case 'da_thue':
        return 'Đã thuê';
      case 'bao_tri':
        return 'Bảo trì';
      case 'trong':
        return 'Trống';
      default:
        return status ?? '-';
    }
  }

  String _formatAmount(dynamic value) {
    final amount = value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '') ?? 0;
    return amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _tenantService.getMyProfile(),
        _tenantService.getMyRoom(),
        _tenantService.getMyContract(),
        _invoiceService.getMyInvoices(),
      ]);

      final profileResponse = results[0];
      final roomResponse = results[1];
      final contractResponse = results[2];
      final invoicesResponse = results[3];

      final invoicesData = invoicesResponse['data'];
      final invoices = invoicesData is List
          ? invoicesData.map((item) {
              final map = Map<String, dynamic>.from(item as Map);
              return TenantInvoiceItem(
                id: map['id']?.toString() ?? '',
                month: _formatMonth(map['month']?.toString() ?? ''),
                amount: _formatAmount(map['amount']),
                detail: map['room_name']?.toString().isNotEmpty == true
                    ? 'Phòng: ${map['room_name']}'
                    : 'Tiền phòng',
                status: map['status']?.toString() ?? 'chua_thu',
              );
            }).toList()
          : <TenantInvoiceItem>[];

      if (!mounted) {
        return;
      }

      setState(() {
        _profile = profileResponse['data'] is Map
            ? Map<String, dynamic>.from(profileResponse['data'] as Map)
            : null;
        _room = roomResponse['data'] is Map
            ? Map<String, dynamic>.from(roomResponse['data'] as Map)
            : null;
        _contract = contractResponse['data'] is Map
            ? Map<String, dynamic>.from(contractResponse['data'] as Map)
            : null;
        _invoices = invoices;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Không thể tải hồ sơ người thuê. Vui lòng thử lại.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loadProfile,
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    final profileName = _profile?['name']?.toString() ?? '-';
    final profilePhone = _profile?['phone']?.toString() ?? '-';
    final roomName = _room?['name']?.toString() ?? '-';
    final roomStatus = _room?['status']?.toString() ?? '-';
    final contractEnd = _formatDate(_contract?['contract_end']);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(profileName),
            subtitle: Text('SĐT: $profilePhone'),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.home_outlined),
            title: const Text('Phòng đang ở'),
            subtitle: Text('$roomName - ${_formatStatus(roomStatus)}'),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Thông tin hợp đồng'),
            subtitle: Text('Hợp đồng còn hiệu lực đến $contractEnd'),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.history_outlined),
            title: const Text('Lịch sử thanh toán'),
            subtitle: Text(
              'Xem toàn bộ giao dịch đã thực hiện (${_invoices.length})',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const TenantPaymentHistoryScreen(),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Đổi mật khẩu'),
            subtitle: const Text('Thay đổi mật khẩu đăng nhập'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const TenantChangePasswordScreen(),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class TenantSettingsTab extends StatefulWidget {
  const TenantSettingsTab({required this.onLogout, super.key});

  final Future<void> Function() onLogout;

  @override
  State<TenantSettingsTab> createState() => _TenantSettingsTabState();
}

class _TenantSettingsTabState extends State<TenantSettingsTab> {
  bool _pushEnabled = true;
  String _localeCode = 'vi';

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) {
      return;
    }
    setState(() {
      _pushEnabled = prefs.getBool('tenant_push_enabled') ?? true;
      _localeCode = prefs.getString('tenant_locale') ?? 'vi';
    });
  }

  Future<void> _savePushEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tenant_push_enabled', value);
    if (!mounted) {
      return;
    }
    setState(() {
      _pushEnabled = value;
    });
  }

  Future<void> _showLanguageSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<String>(
                value: 'vi',
                groupValue: _localeCode,
                title: const Text('Tiếng Việt'),
                onChanged: (value) async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setString('tenant_locale', value ?? 'vi');
                  if (!mounted) {
                    return;
                  }
                  setState(() {
                    _localeCode = value ?? 'vi';
                  });
                  if (sheetContext.mounted) {
                    Navigator.of(sheetContext).pop();
                  }
                },
              ),
              RadioListTile<String>(
                value: 'en',
                groupValue: _localeCode,
                title: const Text('English'),
                onChanged: (value) async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setString('tenant_locale', value ?? 'vi');
                  if (!mounted) {
                    return;
                  }
                  setState(() {
                    _localeCode = value ?? 'vi';
                  });
                  if (sheetContext.mounted) {
                    Navigator.of(sheetContext).pop();
                  }
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  String get _localeLabel => _localeCode == 'en' ? 'English' : 'Tiếng Việt';

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: SwitchListTile(
            secondary: const Icon(Icons.notifications_active_outlined),
            title: const Text('Thông báo đẩy'),
            subtitle: const Text(
              'Nhận thông báo nhắc đóng tiền và tin tức mới',
            ),
            value: _pushEnabled,
            onChanged: _savePushEnabled,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.language_outlined),
            title: const Text('Ngôn ngữ'),
            subtitle: Text(_localeLabel),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showLanguageSheet,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.logout_outlined),
            title: const Text('Đăng xuất'),
            subtitle: const Text('Thoát khỏi tài khoản người thuê'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TenantLogoutScreen(onLogout: widget.onLogout),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class TenantBillDetailScreen extends StatefulWidget {
  const TenantBillDetailScreen({required this.invoice, this.onPaid, super.key});

  final TenantInvoiceItem invoice;
  final ValueChanged<String>? onPaid;

  @override
  State<TenantBillDetailScreen> createState() => _TenantBillDetailScreenState();
}

class _TenantBillDetailScreenState extends State<TenantBillDetailScreen> {
  final ApiClient _apiClient = ApiClient();
  late final InvoiceService _invoiceService = InvoiceService(_apiClient);
  bool _isSubmitting = false;

  Future<void> _payNow() async {
    if (_isSubmitting || widget.invoice.isPaid) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await _invoiceService.payInvoice(int.parse(widget.invoice.id));
      widget.onPaid?.call(widget.invoice.id);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Thanh toán thành công')));
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TenantPaymentScreen(invoice: widget.invoice),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoice = widget.invoice;
    final isPaid = invoice.isPaid;

    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết hóa đơn')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    invoice.month,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Số tiền: ${invoice.amount}'),
                  const SizedBox(height: 8),
                  Text('Chi tiết: ${invoice.detail}'),
                  const SizedBox(height: 8),
                  Text(
                    'Trạng thái: ${isPaid ? 'Đã thanh toán' : 'Chưa thanh toán'}',
                  ),
                  const SizedBox(height: 8),
                  const Text('Hạn thanh toán: 20/06/2026'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (!isPaid)
            FilledButton.icon(
              onPressed: _isSubmitting ? null : _payNow,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.payment_outlined),
              label: Text(
                _isSubmitting ? 'Đang thanh toán...' : 'Thanh toán ngay',
              ),
            ),
        ],
      ),
    );
  }
}

class TenantRoomDetailScreen extends StatelessWidget {
  const TenantRoomDetailScreen({required this.room, super.key});

  final Room room;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết phòng')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Tầng: ${room.floor}'),
                  Text('Giá thuê: ${room.price}/tháng'),
                  Text('Trạng thái: ${room.status}'),
                  Text('Khách thuê: ${room.tenant}'),
                  const SizedBox(height: 12),
                  Text(room.description),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Thông tin bổ sung',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Có thể xem phòng trực tiếp trong giờ hành chính.',
                  ),
                  const Text('• Phí điện nước tính theo công tơ thực tế.'),
                  const Text('• Liên hệ chủ trọ để giữ chỗ.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TenantNotificationDetailScreen extends StatelessWidget {
  const TenantNotificationDetailScreen({
    required this.title,
    required this.desc,
    required this.time,
    super.key,
  });

  final String title;
  final String desc;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết thông báo')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text('Thời gian: $time'),
                const SizedBox(height: 16),
                Text(desc, style: Theme.of(context).textTheme.bodyLarge),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TenantSupportResultScreen extends StatelessWidget {
  const TenantSupportResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yêu cầu đã gửi')),
      body: Center(
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  size: 64,
                  color: Colors.teal,
                ),
                const SizedBox(height: 12),
                Text(
                  'Yêu cầu hỗ trợ đã được gửi',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text('Chủ trọ sẽ phản hồi trong vòng 24 giờ.'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Quay lại'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TenantChangePasswordScreen extends StatefulWidget {
  const TenantChangePasswordScreen({super.key});

  @override
  State<TenantChangePasswordScreen> createState() =>
      _TenantChangePasswordScreenState();
}

class _TenantChangePasswordScreenState
    extends State<TenantChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSubmitting) {
      return;
    }
    setState(() {
      _isSubmitting = true;
    });
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) {
      return;
    }
    setState(() {
      _isSubmitting = false;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Đổi mật khẩu thành công')));
    _currentPasswordController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đổi mật khẩu')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _currentPasswordController,
                    decoration: const InputDecoration(
                      labelText: 'Mật khẩu cũ',
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Vui lòng nhập mật khẩu cũ'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _newPasswordController,
                    decoration: const InputDecoration(
                      labelText: 'Mật khẩu mới',
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Vui lòng nhập mật khẩu mới';
                      }
                      if (value.trim().length < 6) {
                        return 'Mật khẩu mới ít nhất 6 ký tự';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _confirmPasswordController,
                    decoration: const InputDecoration(
                      labelText: 'Xác nhận mật khẩu mới',
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Vui lòng xác nhận mật khẩu mới';
                      }
                      if (value.trim() != _newPasswordController.text.trim()) {
                        return 'Mật khẩu xác nhận không khớp';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _isSubmitting ? null : _submit,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_isSubmitting ? 'Đang lưu...' : 'Lưu thay đổi'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TenantPaymentScreen extends StatelessWidget {
  const TenantPaymentScreen({this.invoice, super.key});

  final TenantInvoiceItem? invoice;

  @override
  Widget build(BuildContext context) {
    final currentInvoice = invoice;

    return Scaffold(
      appBar: AppBar(title: const Text('Xác nhận thanh toán')),
      body: Center(
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  size: 64,
                  color: Colors.teal,
                ),
                const SizedBox(height: 12),
                Text(
                  'Thanh toán thành công',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  currentInvoice == null
                      ? 'Giao dịch đã được ghi nhận.'
                      : '${currentInvoice.month} • ${currentInvoice.amount}',
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Đóng'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TenantPaymentHistoryScreen extends StatefulWidget {
  const TenantPaymentHistoryScreen({super.key});

  @override
  State<TenantPaymentHistoryScreen> createState() =>
      _TenantPaymentHistoryScreenState();
}

class _TenantPaymentHistoryScreenState
    extends State<TenantPaymentHistoryScreen> {
  final ApiClient _apiClient = ApiClient();
  late final InvoiceService _invoiceService = InvoiceService(_apiClient);

  bool _isLoading = true;
  String? _errorMessage;
  List<TenantInvoiceItem> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  String _displayMonth(String month) {
    if (month.length == 7 && month.contains('-')) {
      final parts = month.split('-');
      return 'Tháng ${parts[1]}/${parts[0]}';
    }
    return month;
  }

  String _formatAmount(dynamic value) {
    final amount = value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '') ?? 0;
    return amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _invoiceService.getMyInvoices();
      final data = response['data'];
      final history = data is List
          ? data.map((item) {
              final map = Map<String, dynamic>.from(item as Map);
              return TenantInvoiceItem(
                id: map['id']?.toString() ?? '',
                month: _displayMonth(map['month']?.toString() ?? ''),
                amount: _formatAmount(map['amount']),
                detail: map['room_name']?.toString().isNotEmpty == true
                    ? 'Phòng: ${map['room_name']}'
                    : 'Tiền phòng',
                status: map['status']?.toString() ?? 'chua_thu',
              );
            }).toList()
          : <TenantInvoiceItem>[];

      if (!mounted) {
        return;
      }

      setState(() {
        _history = history;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Không thể tải lịch sử thanh toán. Vui lòng thử lại.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lịch sử thanh toán')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _loadHistory,
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _history.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = _history[index];
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.payments_outlined),
                    ),
                    title: Text('Ngày ${item.month}'),
                    subtitle: Text('Số tiền: ${item.amount}'),
                    trailing: Chip(
                      label: Text(
                        item.isPaid ? 'Đã thanh toán' : 'Chưa thanh toán',
                      ),
                      backgroundColor: item.isPaid
                          ? Colors.green.shade50
                          : Colors.orange.shade50,
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class TenantLogoutScreen extends StatelessWidget {
  const TenantLogoutScreen({required this.onLogout, super.key});

  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đăng xuất')),
      body: Center(
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.logout_outlined,
                  size: 64,
                  color: Colors.orange,
                ),
                const SizedBox(height: 12),
                Text(
                  'Bạn có chắc chắn muốn đăng xuất?',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Hủy'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () async {
                        await onLogout();
                        if (context.mounted) {
                          Navigator.of(
                            context,
                          ).popUntil((route) => route.isFirst);
                        }
                      },
                      child: const Text('Đăng xuất'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RoomDetailScreen extends StatelessWidget {
  const RoomDetailScreen({
    required this.room,
    required this.onSaveRoom,
    super.key,
  });

  final Room room;
  final Future<void> Function(Room room, Room? originalRoom) onSaveRoom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết phòng')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => RoomFormScreen(onSave: onSaveRoom),
                ),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('Thêm phòng'),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Tầng: ${room.floor}'),
                  Text('Giá thuê: ${room.price} / tháng'),
                  Text('Trạng thái: ${room.status}'),
                  Text('Khách thuê: ${room.tenant}'),
                  const SizedBox(height: 8),
                  Text(room.description),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ghi chú',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('• Đã thanh toán tiền phòng tháng này.'),
                  const Text('• Cần kiểm tra hệ thống điện vào tuần sau.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RoomFormScreen extends StatefulWidget {
  const RoomFormScreen({this.room, required this.onSave, super.key});

  final Room? room;
  final Future<void> Function(Room room, Room? originalRoom) onSave;

  @override
  State<RoomFormScreen> createState() => _RoomFormScreenState();
}

class _RoomFormScreenState extends State<RoomFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _floorController;
  late final TextEditingController _priceController;
  late final TextEditingController _statusController;
  late final TextEditingController _tenantController;
  late final TextEditingController _descriptionController;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.room?.name ?? '');
    _floorController = TextEditingController(text: widget.room?.floor ?? '');
    _priceController = TextEditingController(text: widget.room?.price ?? '');
    _statusController = TextEditingController(
      text: widget.room?.status ?? 'Còn trống',
    );
    _tenantController = TextEditingController(text: widget.room?.tenant ?? '-');
    _descriptionController = TextEditingController(
      text: widget.room?.description ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _floorController.dispose();
    _priceController.dispose();
    _statusController.dispose();
    _tenantController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.room != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Sửa phòng' : 'Thêm phòng')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Thông tin phòng',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Tên phòng',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Vui lòng nhập tên phòng'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _floorController,
                  decoration: const InputDecoration(
                    labelText: 'Tầng',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _priceController,
                  decoration: const InputDecoration(
                    labelText: 'Giá thuê',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _statusController,
                  decoration: const InputDecoration(
                    labelText: 'Trạng thái',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _tenantController,
                  decoration: const InputDecoration(
                    labelText: 'Khách thuê',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Mô tả',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _isSubmitting
                      ? null
                      : () async {
                          if (!_formKey.currentState!.validate()) {
                            return;
                          }

                          final savedRoom = Room(
                            id:
                                widget.room?.id ??
                                DateTime.now().millisecondsSinceEpoch
                                    .toString(),
                            name: _nameController.text.trim(),
                            floor: _floorController.text.trim(),
                            price: _priceController.text.trim(),
                            status: _statusController.text.trim(),
                            tenant: _tenantController.text.trim(),
                            description: _descriptionController.text.trim(),
                          );

                          setState(() {
                            _isSubmitting = true;
                          });

                          try {
                            await widget.onSave(savedRoom, widget.room);
                            if (!mounted) {
                              return;
                            }
                            Navigator.of(context).pop(true);
                          } catch (error) {
                            if (!mounted) {
                              return;
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  error.toString().replaceFirst(
                                    'Exception: ',
                                    '',
                                  ),
                                ),
                              ),
                            );
                          } finally {
                            if (mounted) {
                              setState(() {
                                _isSubmitting = false;
                              });
                            }
                          }
                        },
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    _isSubmitting
                        ? 'Đang lưu...'
                        : (isEditing ? 'Lưu thay đổi' : 'Thêm phòng'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class OverviewTab extends StatelessWidget {
  const OverviewTab({
    required this.rooms,
    required this.revenueSeries,
    required this.recentActivities,
    required this.totalRevenueThisMonth,
    required this.onAddRoom,
    super.key,
  });

  final List<Room> rooms;
  final List<RevenueMonthPoint> revenueSeries;
  final List<Map<String, String>> recentActivities;
  final double totalRevenueThisMonth;
  final VoidCallback onAddRoom;

  @override
  Widget build(BuildContext context) {
    final occupiedCount = rooms
        .where((room) => room.status == 'Đã thuê')
        .length;
    final vacantCount = rooms
        .where((room) => room.status == 'Còn trống')
        .length;
    final maintenanceCount = rooms
        .where((room) => room.status == 'Bảo trì')
        .length;
    final totalRevenueText =
        '${(totalRevenueThisMonth / 1000000).toStringAsFixed(1)}M';

    final stats = <Widget>[
      _StatCardWidget(
        stat: _StatCard(
          title: 'Tổng phòng',
          value: '${rooms.length}',
          icon: Icons.home_work_outlined,
          color: Colors.blue,
        ),
      ),
      _StatCardWidget(
        stat: _StatCard(
          title: 'Đã thuê',
          value: '$occupiedCount',
          icon: Icons.check_circle_outline,
          color: Colors.green,
        ),
      ),
      _StatCardWidget(
        stat: _StatCard(
          title: 'Còn trống',
          value: '$vacantCount',
          icon: Icons.hourglass_bottom_outlined,
          color: Colors.orange,
        ),
      ),
      _StatCardWidget(
        stat: _StatCard(
          title: 'Doanh thu',
          value: totalRevenueText,
          icon: Icons.attach_money_outlined,
          color: Colors.teal,
        ),
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tổng quan chủ trọ',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Theo dõi tình trạng phòng và doanh thu gần đây.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: onAddRoom,
              icon: const Icon(Icons.add),
              label: const Text('Thêm phòng'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 12, runSpacing: 12, children: stats),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hoạt động gần đây',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                if (recentActivities.isEmpty)
                  const Text('Chưa có hoạt động nào.')
                else
                  ...recentActivities.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.receipt_long_outlined, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item['title'] ?? ''),
                                const SizedBox(height: 2),
                                Text(
                                  item['time'] ?? '',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Doanh thu 6 tháng gần nhất',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ...revenueSeries.map(
                  (point) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        SizedBox(width: 40, child: Text(point.label)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: LinearProgressIndicator(
                            value: totalRevenueThisMonth <= 0
                                ? 0
                                : (point.amount / totalRevenueThisMonth).clamp(
                                    0,
                                    1,
                                  ),
                            minHeight: 8,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text('${(point.amount / 1000000).toStringAsFixed(1)}M'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class RoomsTab extends StatefulWidget {
  const RoomsTab({super.key});

  @override
  State<RoomsTab> createState() => _RoomsTabState();
}

class _RoomsTabState extends State<RoomsTab> {
  final ApiClient _apiClient = ApiClient();
  late final RoomService _roomService = RoomService(_apiClient);
  late final TenantService _tenantService = TenantService(_apiClient);

  List<Room> _rooms = [];
  Map<String, String> _tenantNameByRoomId = {};
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';
  String _statusFilter = 'Tất cả';

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  String _mapStatus(String? status) {
    switch (status) {
      case 'da_thue':
        return 'Đã thuê';
      case 'bao_tri':
        return 'Bảo trì';
      case 'con_trong':
      case 'trong':
      case 'available':
        return 'Trống';
      default:
        return 'Trống';
    }
  }

  String _backendStatus(String status) {
    switch (status) {
      case 'Đã thuê':
        return 'da_thue';
      case 'Bảo trì':
        return 'bao_tri';
      default:
        return 'trong';
    }
  }

  List<Room> _mapRooms(List<dynamic> data) {
    return data.map((item) {
      final map = item as Map<String, dynamic>;
      final roomId = map['id']?.toString() ?? '';
      return Room(
        id: roomId,
        name: map['name']?.toString() ?? '',
        floor: map['floor']?.toString() ?? '',
        price: _formatPrice(map['price']),
        status: _mapStatus(map['status']?.toString()),
        tenant: _tenantNameByRoomId[roomId] ?? '-',
        description: map['description']?.toString() ?? '',
      );
    }).toList();
  }

  String _formatPrice(dynamic value) {
    final amount = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '') ?? 0;
    if (amount == 0) {
      return '0';
    }
    return '${(amount / 1000000).toStringAsFixed(1)}M';
  }

  double _parsePriceToVnd(String rawPrice) {
    final normalized = rawPrice.trim().replaceAll(RegExp(r'[\s,]'), '');
    if (normalized.isEmpty) {
      return 0;
    }

    if (normalized.toLowerCase().endsWith('m')) {
      final millions = double.tryParse(
        normalized.substring(0, normalized.length - 1),
      );
      return (millions ?? 0) * 1000000;
    }

    final parsed = double.tryParse(normalized) ?? 0;
    if (parsed >= 100000) {
      return parsed;
    }

    return parsed * 1000000;
  }

  Future<void> _loadRooms() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _roomService.getRooms(),
        _tenantService.getTenants(),
      ]);

      final roomsResponse = results[0];
      final tenantsResponse = results[1];

      final tenantMap = <String, String>{};
      final tenantsData = tenantsResponse['data'];
      if (tenantsData is List) {
        for (final item in tenantsData) {
          final map = Map<String, dynamic>.from(item as Map);
          final roomId = map['room_id']?.toString();
          final tenantName = map['tenant_name']?.toString();
          if (roomId != null && tenantName != null && tenantName.isNotEmpty) {
            tenantMap[roomId] = tenantName;
          }
        }
      }

      final roomsData = roomsResponse['data'];
      final mappedRooms = roomsData is List ? _mapRooms(roomsData) : <Room>[];

      if (!mounted) {
        return;
      }

      setState(() {
        _tenantNameByRoomId = tenantMap;
        _rooms = mappedRooms;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Không thể tải danh sách phòng. Vui lòng thử lại.';
        _isLoading = false;
      });
    }
  }

  List<Room> get _filteredRooms {
    return _rooms.where((room) {
      final matchesSearch =
          room.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          room.tenant.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesStatus =
          _statusFilter == 'Tất cả' || room.status == _statusFilter;
      return matchesSearch && matchesStatus;
    }).toList();
  }

  Future<void> _saveRoom(Room room, Room? originalRoom) async {
    final backendStatus = _backendStatus(room.status);
    final price = _parsePriceToVnd(room.price);

    if (originalRoom == null) {
      await _roomService.createRoom(
        name: room.name,
        price: price,
        status: backendStatus,
        description: room.description,
      );
      return;
    }

    await _roomService.updateRoom(
      id: int.parse(originalRoom.id),
      name: room.name,
      price: price,
      status: backendStatus,
      description: room.description,
    );
  }

  Future<void> _openRoomForm({Room? room}) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RoomFormScreen(room: room, onSave: _saveRoom),
      ),
    );

    if (result == true) {
      await _loadRooms();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              room == null
                  ? 'Thêm phòng thành công'
                  : 'Cập nhật phòng thành công',
            ),
          ),
        );
      }
    }
  }

  Future<void> _deleteRoom(Room room) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Xóa phòng'),
          content: Text('Bạn có chắc muốn xóa ${room.name}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Xóa'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await _roomService.deleteRoom(int.parse(room.id));
      if (mounted) {
        setState(() {
          _rooms = _rooms.where((item) => item.id != room.id).toList();
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Đã xóa phòng')));
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  void _openRoomDetail(Room room) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoomDetailScreen(room: room, onSaveRoom: _saveRoom),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _loadRooms, child: const Text('Thử lại')),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quản lý phòng',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Theo dõi trạng thái, khách thuê và chi phí cho từng phòng.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: () => _openRoomForm(),
              icon: const Icon(Icons.add),
              label: const Text('Thêm phòng'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          onChanged: (value) => setState(() => _searchQuery = value),
          decoration: const InputDecoration(
            labelText: 'Tìm kiếm nhanh',
            prefixIcon: Icon(Icons.search_outlined),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['Tất cả', 'Đã thuê', 'Trống', 'Bảo trì'].map((status) {
            return FilterChip(
              label: Text(status),
              selected: _statusFilter == status,
              onSelected: (_) => setState(() => _statusFilter = status),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        ..._filteredRooms.map((room) {
          final isOccupied = room.status == 'Đã thuê';
          final isMaintenance = room.status == 'Bảo trì';
          final color = isOccupied
              ? Colors.teal
              : isMaintenance
              ? Colors.orange
              : Colors.blue;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: color.withValues(alpha: 0.15),
                        child: Icon(Icons.home_outlined, color: color),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              room.name,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text('${room.floor} • Giá: ${room.price} / tháng'),
                          ],
                        ),
                      ),
                      Chip(
                        label: Text(room.status),
                        backgroundColor: color.withValues(alpha: 0.12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('Khách thuê: ${room.tenant}'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _openRoomForm(room: room),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Sửa'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: () => _openRoomDetail(room),
                        icon: const Icon(Icons.info_outline),
                        label: const Text('Chi tiết'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => _deleteRoom(room),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Xóa'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class BillsTab extends StatefulWidget {
  const BillsTab({super.key});

  @override
  State<BillsTab> createState() => _BillsTabState();
}

class _BillsTabState extends State<BillsTab> {
  final ApiClient _apiClient = ApiClient();
  late final InvoiceService _invoiceService = InvoiceService(_apiClient);
  late final RoomService _roomService = RoomService(_apiClient);
  late final TenantService _tenantService = TenantService(_apiClient);

  bool _isLoading = true;
  bool _showCreateForm = false;
  bool _isSaving = false;
  String? _errorMessage;
  List<Bill> _bills = [];
  List<Room> _rooms = [];
  List<Map<String, dynamic>> _tenants = [];

  final _roomController = TextEditingController();
  final _amountController = TextEditingController();
  final _dueDateController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadBills();
  }

  @override
  void dispose() {
    _roomController.dispose();
    _amountController.dispose();
    _dueDateController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _formatAmount(dynamic value) {
    final amount = value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '') ?? 0;
    return amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );
  }

  String _displayMonth(String month) {
    if (month.length == 7 && month.contains('-')) {
      final parts = month.split('-');
      return 'Tháng ${parts[1]}/${parts[0]}';
    }
    return month;
  }

  Future<void> _loadBills() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _invoiceService.getInvoices(),
        _roomService.getRooms(),
        _tenantService.getTenants(),
      ]);

      final invoicesResponse = results[0];
      final roomsResponse = results[1];
      final tenantsResponse = results[2];

      final roomsData = roomsResponse['data'];
      final tenantsData = tenantsResponse['data'];
      final invoicesData = invoicesResponse['data'];

      final rooms = roomsData is List
          ? roomsData.map((item) {
              final map = Map<String, dynamic>.from(item as Map);
              return Room(
                id: map['id']?.toString() ?? '',
                name: map['name']?.toString() ?? '',
                floor: map['floor']?.toString() ?? '',
                price: map['price']?.toString() ?? '',
                status: map['status']?.toString() ?? '',
                tenant: '',
                description: map['description']?.toString() ?? '',
              );
            }).toList()
          : <Room>[];

      final tenants = tenantsData is List
          ? List<Map<String, dynamic>>.from(
              tenantsData.map((item) => Map<String, dynamic>.from(item as Map)),
            )
          : <Map<String, dynamic>>[];

      final bills = invoicesData is List
          ? invoicesData.map((item) {
              Room? _findRoomByName(String roomName) {
                for (final room in _rooms) {
                  if (room.name.toLowerCase() == roomName.toLowerCase()) {
                    return room;
                  }
                }
                return null;
              }

              int? _findTenantIdByRoomId(String roomId) {
                for (final tenant in _tenants) {
                  if (tenant['room_id']?.toString() == roomId) {
                    return int.tryParse(tenant['id']?.toString() ?? '');
                  }
                }
                return null;
              }

              Future<void> _createInvoice() async {
                if (_isSaving) {
                  return;
                }

                final roomName = _roomController.text.trim();
                final room = _findRoomByName(roomName);
                if (room == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Không tìm thấy phòng phù hợp'),
                    ),
                  );
                  return;
                }

                final tenantId = _findTenantIdByRoomId(room.id);
                if (tenantId == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Phòng này chưa có khách thuê'),
                    ),
                  );
                  return;
                }

                final amount =
                    int.tryParse(
                      _amountController.text.replaceAll(RegExp(r'[^\d]'), ''),
                    ) ??
                    0;
                final dueDate = _dueDateController.text.trim();
                final month = dueDate.contains('/') && dueDate.length >= 7
                    ? '${dueDate.split('/').last}-${dueDate.split('/')[1].padLeft(2, '0')}'
                    : DateTime.now().toIso8601String().substring(0, 7);

                setState(() {
                  _isSaving = true;
                });

                try {
                  await _invoiceService.createInvoice(
                    roomId: int.parse(room.id),
                    tenantId: tenantId,
                    amount: amount,
                    month: month,
                    status: 'chua_thu',
                  );

                  await _loadBills();
                  if (!mounted) {
                    return;
                  }

                  setState(() {
                    _showCreateForm = false;
                  });
                  _roomController.clear();
                  _amountController.clear();
                  _dueDateController.clear();
                  _noteController.clear();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Tạo hóa đơn thành công')),
                  );
                } catch (error) {
                  if (!mounted) {
                    return;
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        error.toString().replaceFirst('Exception: ', ''),
                      ),
                    ),
                  );
                } finally {
                  if (mounted) {
                    setState(() {
                      _isSaving = false;
                    });
                  }
                }
              }

              Future<void> _toggleStatus(Bill bill) async {
                try {
                  await _invoiceService.markAsPaid(int.parse(bill.id));
                  if (!mounted) {
                    return;
                  }
                  setState(() {
                    bill.isPaid = true;
                  });
                } catch (error) {
                  if (!mounted) {
                    return;
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        error.toString().replaceFirst('Exception: ', ''),
                      ),
                    ),
                  );
                }
              }

              @override
              Widget build(BuildContext context) {
                if (_isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (_errorMessage != null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_errorMessage!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: _loadBills,
                            child: const Text('Thử lại'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Quản lý hóa đơn',
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Theo dõi và tạo hóa đơn hàng tháng cho từng phòng.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () => setState(
                            () => _showCreateForm = !_showCreateForm,
                          ),
                          icon: const Icon(Icons.add_circle_outline),
                          label: const Text('Tạo hóa đơn'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_showCreateForm)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Thông tin hóa đơn',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _roomController,
                                decoration: const InputDecoration(
                                  labelText: 'Phòng',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _amountController,
                                decoration: const InputDecoration(
                                  labelText: 'Số tiền',
                                  border: OutlineInputBorder(),
                                ),
                                keyboardType: TextInputType.number,
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _dueDateController,
                                decoration: const InputDecoration(
                                  labelText: 'Hạn thanh toán',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _noteController,
                                maxLines: 2,
                                decoration: const InputDecoration(
                                  labelText: 'Ghi chú',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: _isSaving ? null : _createInvoice,
                                icon: _isSaving
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.save_outlined),
                                label: Text(
                                  _isSaving ? 'Đang lưu...' : 'Lưu hóa đơn',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    ..._bills.map((bill) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      bill.room,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Số tiền: ${_formatAmount(bill.amount)}đ',
                                    ),
                                    const SizedBox(height: 4),
                                    Text('Hạn: ${bill.dueDate}'),
                                    const SizedBox(height: 8),
                                    Text(bill.description),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Chip(
                                    label: Text(
                                      bill.isPaid
                                          ? 'Đã thanh toán'
                                          : 'Chưa thanh toán',
                                    ),
                                    backgroundColor: bill.isPaid
                                        ? Colors.green.shade50
                                        : Colors.red.shade50,
                                  ),
                                  TextButton(
                                    onPressed: () => _toggleStatus(bill),
                                    child: Text(
                                      bill.isPaid
                                          ? 'Đánh dấu chưa thu'
                                          : 'Đánh dấu đã thu',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                );
              }

              final map = Map<String, dynamic>.from(item as Map);
              return Bill(
                id: map['id']?.toString() ?? '',
                room: map['room_name']?.toString() ?? '',
                amount: (map['amount'] is num)
                    ? (map['amount'] as num).toInt()
                    : int.tryParse(map['amount']?.toString() ?? '') ?? 0,
                dueDate: _displayMonth(map['month']?.toString() ?? ''),
                description: map['tenant_name']?.toString().isNotEmpty == true
                    ? 'Khách thuê: ${map['tenant_name']}'
                    : 'Hóa đơn tháng ${map['month']?.toString() ?? ''}',
                isPaid: map['status']?.toString() == 'da_thu',
              );
            }).toList()
          : <Bill>[];

      if (!mounted) {
        return;
      }

      setState(() {
        _rooms = rooms;
        _tenants = tenants;
        _bills = bills;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Không thể tải danh sách hóa đơn. Vui lòng thử lại.';
        _isLoading = false;
      });
    }
  }

  Room? _findRoomByName(String roomName) {
    for (final room in _rooms) {
      if (room.name.toLowerCase() == roomName.toLowerCase()) {
        return room;
      }
    }
    return null;
  }

  int? _findTenantIdByRoomId(String roomId) {
    for (final tenant in _tenants) {
      if (tenant['room_id']?.toString() == roomId) {
        return int.tryParse(tenant['id']?.toString() ?? '');
      }
    }
    return null;
  }

  Future<void> _createInvoice() async {
    if (_isSaving) {
      return;
    }

    final roomName = _roomController.text.trim();
    final room = _findRoomByName(roomName);
    if (room == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không tìm thấy phòng phù hợp')),
      );
      return;
    }

    final tenantId = _findTenantIdByRoomId(room.id);
    if (tenantId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Phòng này chưa có khách thuê')),
      );
      return;
    }

    final amount =
        int.tryParse(_amountController.text.replaceAll(RegExp(r'[^\d]'), '')) ??
        0;
    final dueDate = _dueDateController.text.trim();
    final month = dueDate.contains('/') && dueDate.length >= 7
        ? '${dueDate.split('/').last}-${dueDate.split('/')[1].padLeft(2, '0')}'
        : DateTime.now().toIso8601String().substring(0, 7);

    setState(() {
      _isSaving = true;
    });

    try {
      await _invoiceService.createInvoice(
        roomId: int.parse(room.id),
        tenantId: tenantId,
        amount: amount,
        month: month,
        status: 'chua_thu',
      );

      await _loadBills();
      if (!mounted) {
        return;
      }

      setState(() {
        _showCreateForm = false;
      });
      _roomController.clear();
      _amountController.clear();
      _dueDateController.clear();
      _noteController.clear();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Tạo hóa đơn thành công')));
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _toggleStatus(Bill bill) async {
    try {
      await _invoiceService.markAsPaid(int.parse(bill.id));
      if (!mounted) {
        return;
      }
      setState(() {
        bill.isPaid = true;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _loadBills, child: const Text('Thử lại')),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quản lý hóa đơn',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Theo dõi và tạo hóa đơn hàng tháng cho từng phòng.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: () =>
                  setState(() => _showCreateForm = !_showCreateForm),
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('Tạo hóa đơn'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_showCreateForm)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Thông tin hóa đơn',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _roomController,
                    decoration: const InputDecoration(
                      labelText: 'Phòng',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _amountController,
                    decoration: const InputDecoration(
                      labelText: 'Số tiền',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _dueDateController,
                    decoration: const InputDecoration(
                      labelText: 'Hạn thanh toán',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _noteController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Ghi chú',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _createInvoice,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_isSaving ? 'Đang lưu...' : 'Lưu hóa đơn'),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        ..._bills.map((bill) {
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bill.room,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text('Số tiền: ${_formatAmount(bill.amount)}đ'),
                        const SizedBox(height: 4),
                        Text('Hạn: ${bill.dueDate}'),
                        const SizedBox(height: 8),
                        Text(bill.description),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Chip(
                        label: Text(
                          bill.isPaid ? 'Đã thanh toán' : 'Chưa thanh toán',
                        ),
                        backgroundColor: bill.isPaid
                            ? Colors.green.shade50
                            : Colors.red.shade50,
                      ),
                      TextButton(
                        onPressed: () => _toggleStatus(bill),
                        child: Text(
                          bill.isPaid ? 'Đánh dấu chưa thu' : 'Đánh dấu đã thu',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class TenantsTab extends StatefulWidget {
  const TenantsTab({super.key});

  @override
  State<TenantsTab> createState() => _TenantsTabState();
}

class _TenantsTabState extends State<TenantsTab> {
  final ApiClient _apiClient = ApiClient();
  late final TenantService _tenantService = TenantService(_apiClient);

  bool _isLoading = true;
  String? _errorMessage;
  List<Tenant> _tenants = [];

  @override
  void initState() {
    super.initState();
    _loadTenants();
  }

  String _formatContractHistory(Map<String, dynamic> tenant) {
    final start = tenant['contract_start']?.toString();
    final end = tenant['contract_end']?.toString();

    if (start != null && start.isNotEmpty && end != null && end.isNotEmpty) {
      return 'Hợp đồng: $start - $end';
    }

    if (start != null && start.isNotEmpty) {
      return 'Hợp đồng từ $start';
    }

    if (tenant['created_at'] != null) {
      return 'Đã thuê từ ${tenant['created_at']}';
    }

    return 'Đang thuê';
  }

  String _formatDate(dynamic value) {
    final raw = value?.toString() ?? '';
    if (raw.isEmpty) {
      return '-';
    }

    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return raw;
    }

    return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  }

  List<Tenant> _mapTenants(List<dynamic> data) {
    return data.map((item) {
      final tenant = Map<String, dynamic>.from(item as Map);
      return Tenant(
        id: tenant['id']?.toString() ?? '',
        name: tenant['tenant_name']?.toString() ?? '',
        phone: tenant['tenant_phone']?.toString() ?? '',
        room: tenant['room_name']?.toString() ?? '',
        contractStart: _formatDate(tenant['contract_start']),
        contractEnd: _formatDate(tenant['contract_end']),
        history: _formatContractHistory(tenant),
      );
    }).toList();
  }

  Future<void> _loadTenants() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _tenantService.getTenants();
      final data = response['data'];
      final tenants = data is List ? _mapTenants(data) : <Tenant>[];

      if (!mounted) {
        return;
      }

      setState(() {
        _tenants = tenants;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Không thể tải danh sách khách thuê. Vui lòng thử lại.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loadTenants,
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Danh sách khách thuê',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        ..._tenants.map(
          (tenant) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => TenantDetailScreen(tenantId: tenant.id),
                  ),
                );
              },
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(tenant.name),
              subtitle: Text(
                '${tenant.phone}\n${tenant.room} • ${tenant.history}',
              ),
              isThreeLine: true,
            ),
          ),
        ),
      ],
    );
  }
}

class TenantDetailScreen extends StatefulWidget {
  const TenantDetailScreen({required this.tenantId, super.key});

  final String tenantId;

  @override
  State<TenantDetailScreen> createState() => _TenantDetailScreenState();
}

class _TenantDetailScreenState extends State<TenantDetailScreen> {
  final ApiClient _apiClient = ApiClient();
  late final TenantService _tenantService = TenantService(_apiClient);

  bool _isLoading = true;
  String? _errorMessage;
  Tenant? _tenant;

  @override
  void initState() {
    super.initState();
    _loadTenant();
  }

  String _formatDate(dynamic value) {
    final raw = value?.toString() ?? '';
    if (raw.isEmpty) {
      return '-';
    }

    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return raw;
    }

    return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  }

  String _buildHistory(Map<String, dynamic> tenant) {
    final start = _formatDate(tenant['contract_start']);
    final end = _formatDate(tenant['contract_end']);

    if (start == '-' && end == '-') {
      return 'Đang thuê';
    }
    if (start == '-') {
      return 'Hợp đồng đến $end';
    }
    if (end == '-') {
      return 'Hợp đồng từ $start';
    }
    return 'Hợp đồng từ $start đến $end';
  }

  Future<void> _loadTenant() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _tenantService.getTenantById(
        int.parse(widget.tenantId),
      );
      final data = Map<String, dynamic>.from(response['data'] as Map);

      if (!mounted) {
        return;
      }

      setState(() {
        _tenant = Tenant(
          id: data['id']?.toString() ?? widget.tenantId,
          name: data['tenant_name']?.toString() ?? '',
          phone: data['tenant_phone']?.toString() ?? '',
          room: data['room_name']?.toString() ?? '',
          contractStart: _formatDate(data['contract_start']),
          contractEnd: _formatDate(data['contract_end']),
          history: _buildHistory(data),
        );
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Không thể tải chi tiết khách thuê. Vui lòng thử lại.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết khách thuê')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _loadTenant,
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _tenant?.name ?? '',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        Text('Số điện thoại: ${_tenant?.phone ?? '-'}'),
                        const SizedBox(height: 8),
                        Text('Phòng đang ở: ${_tenant?.room ?? '-'}'),
                        const SizedBox(height: 8),
                        Text(
                          'Ngày bắt đầu hợp đồng: ${_tenant?.contractStart ?? '-'}',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Ngày kết thúc hợp đồng: ${_tenant?.contractEnd ?? '-'}',
                        ),
                        const SizedBox(height: 8),
                        Text('Lịch sử thuê: ${_tenant?.history ?? '-'}'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class SettingsTab extends StatelessWidget {
  const SettingsTab({required this.onLogout, super.key});

  final Future<void> Function() onLogout;

  String _formatRange(BuildContext context, DateTimeRange range) {
    final localizations = MaterialLocalizations.of(context);
    return '${localizations.formatShortDate(range.start)} - ${localizations.formatShortDate(range.end)}';
  }

  Future<void> _showExportSheet(BuildContext context) async {
    DateTimeRange? selectedRange;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 8,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Xuất báo cáo',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    selectedRange == null
                        ? 'Chọn khoảng thời gian để xuất file báo cáo.'
                        : _formatRange(context, selectedRange!),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final pickedRange = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                        initialDateRange: selectedRange,
                      );
                      if (pickedRange != null) {
                        setSheetState(() {
                          selectedRange = pickedRange;
                        });
                      }
                    },
                    icon: const Icon(Icons.date_range_outlined),
                    label: const Text('Chọn khoảng thời gian'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: selectedRange == null
                              ? null
                              : () {
                                  Navigator.of(sheetContext).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Đã xuất file Excel cho ${_formatRange(context, selectedRange!)}',
                                      ),
                                    ),
                                  );
                                },
                          icon: const Icon(Icons.table_chart_outlined),
                          label: const Text('Excel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: selectedRange == null
                              ? null
                              : () {
                                  Navigator.of(sheetContext).pop();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Đã xuất file PDF cho ${_formatRange(context, selectedRange!)}',
                                      ),
                                    ),
                                  );
                                },
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: const Text('PDF'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: const Text('Thông tin nhà trọ'),
            subtitle: const Text('Tên, địa chỉ, thông tin liên hệ'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const OwnerInfoEditScreen()),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: const Text('Nhắc hóa đơn'),
            subtitle: const Text('Thông báo trước hạn thanh toán 3 ngày'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const BillReminderSettingsScreen(),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('Xuất báo cáo'),
            subtitle: const Text('Tải thống kê phòng và doanh thu'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showExportSheet(context),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Đăng xuất'),
            subtitle: const Text('Xóa lưu đăng nhập trên thiết bị'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await onLogout();
              if (context.mounted) {
                Navigator.of(context).popUntil((route) => route.isFirst);
              }
            },
          ),
        ),
      ],
    );
  }
}

class NotificationListScreen extends StatelessWidget {
  const NotificationListScreen({
    required this.title,
    required this.notifications,
    super.key,
  });

  final String title;
  final List<Map<String, dynamic>> notifications;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: notifications.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = notifications[index];
          return Card(
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.notifications_outlined),
              ),
              title: Text(item['title'] ?? ''),
              subtitle: Text('${item['desc'] ?? ''}\n${item['time'] ?? ''}'),
              isThreeLine: true,
            ),
          );
        },
      ),
    );
  }
}

class OwnerInfoEditScreen extends StatefulWidget {
  const OwnerInfoEditScreen({super.key});

  @override
  State<OwnerInfoEditScreen> createState() => _OwnerInfoEditScreenState();
}

class _OwnerInfoEditScreenState extends State<OwnerInfoEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController(text: 'Nhà trọ An Phát');
  final _addressController = TextEditingController(
    text: '123 Đường ABC, Quận 7',
  );
  final _phoneController = TextEditingController(text: '0909 111 222');
  final _noteController = TextEditingController(
    text: 'Nhà trọ 4 tầng, 12 phòng',
  );

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Đã lưu thông tin nhà trọ')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chỉnh sửa thông tin nhà trọ')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Tên nhà trọ',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Vui lòng nhập tên nhà trọ'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addressController,
                      decoration: const InputDecoration(
                        labelText: 'Địa chỉ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneController,
                      decoration: const InputDecoration(
                        labelText: 'Số điện thoại',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _noteController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Ghi chú',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _save,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Lưu thay đổi'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class BillReminderSettingsScreen extends StatefulWidget {
  const BillReminderSettingsScreen({super.key});

  @override
  State<BillReminderSettingsScreen> createState() =>
      _BillReminderSettingsScreenState();
}

class _BillReminderSettingsScreenState
    extends State<BillReminderSettingsScreen> {
  bool _enabled = true;
  final _daysController = TextEditingController(text: '3');

  @override
  void dispose() {
    _daysController.dispose();
    super.dispose();
  }

  void _save() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã lưu cấu hình nhắc hóa đơn')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cấu hình nhắc thanh toán')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  SwitchListTile(
                    value: _enabled,
                    title: const Text('Bật nhắc thanh toán'),
                    subtitle: const Text('Gửi nhắc trước hạn cho người thuê'),
                    onChanged: (value) => setState(() => _enabled = value),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _daysController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Nhắc trước bao nhiêu ngày',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Lưu thay đổi'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.label,
    required this.value,
    required this.color,
    super.key,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(label)),
          Text(
            '$value',
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _StatCardWidget extends StatelessWidget {
  const _StatCardWidget({required this.stat, super.key});

  final _StatCard stat;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: stat.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(stat.icon, color: stat.color),
            ),
            const SizedBox(height: 16),
            Text(
              stat.value,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(stat.title),
          ],
        ),
      ),
    );
  }
}
