import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

// ============================================================================
// BULLSEYE (BOE) — MINIMUM VIABLE PRODUCT (DARTPAD EDITION)
// Styling: Classic 2000s Social Blue (#3B5998) + Android 3.0 Honeycomb Accents
// ============================================================================

void main() {
  runApp(const BullsEyeApp());
}

// ============================================================================
// DESIGN TOKENS: CLASSIC 2000s FACEBOOK & ANDROID 3.0 HONEYCOMB PALETTE
// ============================================================================
class ClassicTheme {
  static const Color fbBlue = Color(0xFF3B5998);
  static const Color fbBlueHighlight = Color(0xFF4E69A2);
  static const Color fbDarkNavy = Color(0xFF29487D);
  static const Color fbSubBar = Color(0xFF6D84B4);
  static const Color fbCanvas = Color(0xFFEDEFF4);
  static const Color fbTint = Color(0xFFD8DFEA);
  static const Color fbBorder = Color(0xFFB3BED1);
  static const Color fbLinkBlue = Color(0xFF3B5998);
  static const Color classicGreen = Color(0xFF5B9338);
  static const Color classicGreenDark = Color(0xFF3B6E22);
  static const Color holoCyan = Color(0xFF33B5E5);
  static const Color holoDark = Color(0xFF181818);
  static const Color alertRed = Color(0xFFCC2929);
  static const Color inkBlack = Color(0xFF1D2A3A);
}

// ============================================================================
// DATA MODELS
// ============================================================================
class UserAccount {
  final String username;
  final String email;
  String password;
  int points;
  int completedLegs;
  int completedTasks;

  UserAccount({
    required this.username,
    required this.email,
    required this.password,
    this.points = 1054, // Matches wireframe starting points (1054P)
    this.completedLegs = 0,
    this.completedTasks = 0,
  });

  Map<String, dynamic> toMap() => {
    'username': username,
    'email': email,
    'password': password,
    'points': points,
    'completedLegs': completedLegs,
    'completedTasks': completedTasks,
  };

  factory UserAccount.fromMap(Map<String, dynamic> map) => UserAccount(
    username: map['username'] as String,
    email: map['email'] as String,
    password: map['password'] as String,
    points: map['points'] as int? ?? 1054,
    completedLegs: map['completedLegs'] as int? ?? 0,
    completedTasks: map['completedTasks'] as int? ?? 0,
  );
}

enum TaskStatus { notStarted, inProgress, done }

enum TaskPriority { low, medium, high }

class StudyTask {
  final String id;
  String title;
  String dueLabel;
  String dayOfWeek; // SUN, MON, TUE, WED, THU, FRI, SAT
  TaskPriority priority;
  int totalLegs;
  int completedLegs;
  String method;
  TaskStatus status;

  StudyTask({
    required this.id,
    required this.title,
    required this.dueLabel,
    required this.dayOfWeek,
    required this.priority,
    required this.totalLegs,
    this.completedLegs = 0,
    this.method = 'Pomodoro',
    this.status = TaskStatus.notStarted,
  });

  String get prioritySymbol {
    switch (priority) {
      case TaskPriority.high:
        return '>>>';
      case TaskPriority.medium:
        return '***';
      case TaskPriority.low:
        return '*';
    }
  }

  String get statusLabel {
    switch (status) {
      case TaskStatus.inProgress:
        return 'IN PROGRESS';
      case TaskStatus.notStarted:
        return 'NOT STARTED';
      case TaskStatus.done:
        return 'DONE';
    }
  }
}

// ============================================================================
// DARTPAD LOCAL STORAGE SHIM (Accounts, Session, Tasks & Settings)
// ============================================================================
class LocalStorageService {
  LocalStorageService._();
  static final LocalStorageService instance = LocalStorageService._();

  final Map<String, UserAccount> _accounts = {
    'john@bullseye.app': UserAccount(
      username: 'John Doe',
      email: 'john@bullseye.app',
      password: 'Password1',
      points: 1054,
      completedLegs: 4,
      completedTasks: 1,
    ),
  };

  String? _activeUserEmail;
  bool demoFastTimer =
      true; // Default ON (5s legs) so DartPad testing is snappy

  final List<StudyTask> _tasks = [
    StudyTask(
      id: 't1',
      title: 'TASK 1',
      dueLabel: 'Due tmrw',
      dayOfWeek: 'MON',
      priority: TaskPriority.high,
      totalLegs: 4,
      completedLegs: 0,
      method: 'Pomodoro',
      status: TaskStatus.inProgress,
    ),
    StudyTask(
      id: 't2',
      title: 'TASK 2',
      dueLabel: 'Due Sat',
      dayOfWeek: 'SAT',
      priority: TaskPriority.medium,
      totalLegs: 4,
      completedLegs: 0,
      method: 'Pomodoro',
      status: TaskStatus.notStarted,
    ),
    StudyTask(
      id: 't3',
      title: 'TASK 3',
      dueLabel: 'Due the Rapture',
      dayOfWeek: 'SUN',
      priority: TaskPriority.medium,
      totalLegs: 2,
      completedLegs: 0,
      method: 'Pomodoro',
      status: TaskStatus.notStarted,
    ),
  ];

  UserAccount? get currentUser =>
      _activeUserEmail != null ? _accounts[_activeUserEmail] : null;

  List<StudyTask> get tasks => _tasks;

  /// Validates and registers a new local account. Returns error string or null.
  String? registerAccount({
    required String username,
    required String email,
    required String password,
  }) {
    final cleanUser = username.trim();
    final cleanEmail = email.trim().toLowerCase();

    if (cleanUser.isEmpty || cleanEmail.isEmpty || password.isEmpty) {
      return 'All fields are required!';
    }
    if (!cleanEmail.contains('@')) {
      return 'Enter a valid email address!';
    }
    // Wireframe validation: "Weak Password!!"
    final bool hasMinLength = password.length >= 6;
    final bool hasNumber = password.contains(RegExp(r'[0-9]'));
    if (!hasMinLength || !hasNumber) {
      return 'Weak Password!!';
    }
    if (_accounts.containsKey(cleanEmail)) {
      return 'Email already registered!';
    }

    _accounts[cleanEmail] = UserAccount(
      username: cleanUser,
      email: cleanEmail,
      password: password,
      points: 1054,
    );
    _activeUserEmail = cleanEmail;
    return null;
  }

  /// Logs in using either Username or Email. Returns error string or null.
  String? login({required String identifier, required String password}) {
    final query = identifier.trim().toLowerCase();
    if (query.isEmpty || password.isEmpty) {
      return 'Enter username/email and password';
    }

    UserAccount? found;
    for (final acc in _accounts.values) {
      if (acc.email.toLowerCase() == query ||
          acc.username.toLowerCase() == query) {
        found = acc;
        break;
      }
    }

    if (found == null) {
      return 'Account not found! Register below.';
    }
    if (found.password != password) {
      // Exact wireframe validation message
      return 'Incorrect Password';
    }

    _activeUserEmail = found.email;
    return null;
  }

  /// Resets password for matching username + email (Page 1 Forgot Password flow).
  String? resetPassword({
    required String username,
    required String email,
    required String newPassword,
  }) {
    final cleanEmail = email.trim().toLowerCase();
    final cleanUser = username.trim().toLowerCase();

    final acc = _accounts[cleanEmail];
    if (acc == null || acc.username.toLowerCase() != cleanUser) {
      return 'Username & Email do not match any local account.';
    }
    if (newPassword.length < 6 || !newPassword.contains(RegExp(r'[0-9]'))) {
      return 'Weak Password!! (6+ chars & 1 number)';
    }

    acc.password = newPassword;
    return null;
  }

  void loginDemoUser() {
    _activeUserEmail = 'john@bullseye.app';
  }

  void logout() {
    _activeUserEmail = null;
  }
}

// ============================================================================
// ROOT APPLICATION WIDGET
// ============================================================================
class BullsEyeApp extends StatefulWidget {
  const BullsEyeApp({super.key});

  @override
  State<BullsEyeApp> createState() => _BullsEyeAppState();
}

class _BullsEyeAppState extends State<BullsEyeApp> {
  final LocalStorageService _store = LocalStorageService.instance;

  void _refreshApp() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BullsEye (BOE)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: false, // Classic pre-Material 3 crisp geometry
        primaryColor: ClassicTheme.fbBlue,
        scaffoldBackgroundColor: ClassicTheme.fbCanvas,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: ClassicTheme.fbBlue,
          foregroundColor: Colors.white,
          elevation: 2,
        ),
      ),
      home: _store.currentUser == null
          ? AuthGatewayScreen(onAuthenticated: _refreshApp)
          : BullsEyeShellScreen(onLogout: _refreshApp),
    );
  }
}

// ============================================================================
// CUSTOM VECTOR GRAPHICS (BOE BULLSEYE LOGO & POMODORO ILLUSTRATIONS)
// ============================================================================
class BoeLogo extends StatelessWidget {
  final double size;
  final Color color;

  const BoeLogo({
    super.key,
    this.size = 54,
    this.color = ClassicTheme.inkBlack,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'B',
          style: TextStyle(
            fontSize: size * 0.62,
            fontWeight: FontWeight.w900,
            color: color,
            letterSpacing: -1,
            height: 1,
          ),
        ),
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: _TargetDartPainter(color: color)),
        ),
        Text(
          'E',
          style: TextStyle(
            fontSize: size * 0.62,
            fontWeight: FontWeight.w900,
            color: color,
            letterSpacing: -1,
            height: 1,
          ),
        ),
      ],
    );
  }
}

class _TargetDartPainter extends CustomPainter {
  final Color color;
  _TargetDartPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.48, size.height * 0.54);
    final outerRadius = size.width * 0.40;

    final ringPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.085;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Outer target ring & inner bullseye
    canvas.drawCircle(center, outerRadius, ringPaint);
    canvas.drawCircle(
      center,
      outerRadius * 0.52,
      ringPaint..strokeWidth = size.width * 0.065,
    );
    canvas.drawCircle(center, outerRadius * 0.18, fillPaint);

    // Dart shaft & fletching hitting bullseye from top-right
    final shaftPaint = Paint()
      ..color = color
      ..strokeWidth = size.width * 0.075
      ..strokeCap = StrokeCap.round;

    final dartTail = Offset(size.width * 0.92, size.height * 0.10);
    canvas.drawLine(center, dartTail, shaftPaint);

    // Dart fletching feathers
    final fletchPath = Path()
      ..moveTo(size.width * 0.72, size.height * 0.28)
      ..lineTo(size.width * 0.74, size.height * 0.08)
      ..lineTo(size.width * 0.88, size.height * 0.14)
      ..lineTo(size.width * 0.94, size.height * 0.28)
      ..lineTo(size.width * 0.74, size.height * 0.30)
      ..close();
    canvas.drawPath(fletchPath, fillPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PomodoroTomatoBackdrop extends StatelessWidget {
  final int legNumber;
  final double size;

  const PomodoroTomatoBackdrop({
    super.key,
    required this.legNumber,
    this.size = 128,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: Size(size, size), painter: _TomatoOutlinePainter()),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              '$legNumber',
              style: TextStyle(
                fontSize: size * 0.52,
                fontWeight: FontWeight.w900,
                color: ClassicTheme.inkBlack,
                height: 1.0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TomatoOutlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = const Color(0xFFB8C4D8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final bodyRect = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.58),
      width: size.width * 0.84,
      height: size.height * 0.68,
    );
    canvas.drawOval(bodyRect, stroke);

    // Stem leaves
    final stemPath = Path()
      ..moveTo(size.width * 0.5, size.height * 0.24)
      ..lineTo(size.width * 0.36, size.height * 0.16)
      ..moveTo(size.width * 0.5, size.height * 0.24)
      ..lineTo(size.width * 0.64, size.height * 0.16)
      ..moveTo(size.width * 0.5, size.height * 0.24)
      ..lineTo(size.width * 0.5, size.height * 0.10);
    canvas.drawPath(stemPath, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================================
// CLASSIC BEVELED UI HELPERS (2000s FB + ANDROID 3.0 HONEYCOMB)
// ============================================================================
class ClassicBevelButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool isGreen;
  final bool fullWidth;
  final IconData? icon;

  const ClassicBevelButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isGreen = false,
    this.fullWidth = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final topColor = isGreen
        ? const Color(0xFF75B043)
        : ClassicTheme.fbBlueHighlight;
    final bottomColor = isGreen
        ? ClassicTheme.classicGreen
        : ClassicTheme.fbBlue;
    final borderColor = isGreen
        ? ClassicTheme.classicGreenDark
        : ClassicTheme.fbDarkNavy;

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: fullWidth ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [topColor, bottomColor],
          ),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: borderColor, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x26000000),
              offset: Offset(0, 1),
              blurRadius: 2,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, color: Colors.white, size: 16),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13.5,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ClassicTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final bool obscureText;
  final IconData? prefixIcon;

  const ClassicTextField({
    super.key,
    required this.controller,
    required this.hintText,
    this.obscureText = false,
    this.prefixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: const Color(0xFF8B9DC3), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            offset: Offset(0, 1),
            blurRadius: 1,
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        style: const TextStyle(fontSize: 14, color: ClassicTheme.inkBlack),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(color: Color(0xFF8A95A5), fontSize: 13.5),
          prefixIcon: prefixIcon != null
              ? Icon(prefixIcon, size: 18, color: ClassicTheme.fbBlue)
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 11,
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// PAGE 1 WIREFRAME: AUTHENTICATION GATEWAY (LOGIN / REGISTER / FORGOT PASS)
// ============================================================================
enum AuthMode { login, register, forgotPassword }

class AuthGatewayScreen extends StatefulWidget {
  final VoidCallback onAuthenticated;

  const AuthGatewayScreen({super.key, required this.onAuthenticated});

  @override
  State<AuthGatewayScreen> createState() => _AuthGatewayScreenState();
}

class _AuthGatewayScreenState extends State<AuthGatewayScreen> {
  AuthMode _mode = AuthMode.login;
  String? _errorMessage;
  String? _successMessage;

  final TextEditingController _usernameCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();

  final LocalStorageService _store = LocalStorageService.instance;

  void _switchMode(AuthMode nextMode) {
    setState(() {
      _mode = nextMode;
      _errorMessage = null;
      _successMessage = null;
      _passwordCtrl.clear();
    });
  }

  void _handleSubmit() {
    setState(() {
      _errorMessage = null;
      _successMessage = null;
    });

    if (_mode == AuthMode.register) {
      final err = _store.registerAccount(
        username: _usernameCtrl.text,
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
      if (err != null) {
        setState(() => _errorMessage = err);
      } else {
        widget.onAuthenticated();
      }
    } else if (_mode == AuthMode.login) {
      final err = _store.login(
        identifier: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
      if (err != null) {
        setState(() => _errorMessage = err);
      } else {
        widget.onAuthenticated();
      }
    } else if (_mode == AuthMode.forgotPassword) {
      final err = _store.resetPassword(
        username: _usernameCtrl.text,
        email: _emailCtrl.text,
        newPassword: _passwordCtrl.text,
      );
      if (err != null) {
        setState(() => _errorMessage = err);
      } else {
        setState(() {
          _mode = AuthMode.login;
          _passwordCtrl.clear();
          _successMessage = 'Password updated! Login with your new password.';
        });
      }
    }
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ClassicTheme.fbCanvas,
      body: Column(
        children: [
          // Android 3.0 Honeycomb Dark Status Bar Mock
          Container(
            color: ClassicTheme.holoDark,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'BULLSEYE OS • v3.0',
                  style: TextStyle(
                    color: ClassicTheme.holoCyan,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
                Row(
                  children: [
                    Icon(Icons.wifi, color: ClassicTheme.holoCyan, size: 13),
                    SizedBox(width: 6),
                    Icon(
                      Icons.battery_full,
                      color: ClassicTheme.holoCyan,
                      size: 13,
                    ),
                    SizedBox(width: 6),
                    Text(
                      '12:30PM',
                      style: TextStyle(
                        color: ClassicTheme.holoCyan,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Classic 2000s Facebook Blue Header Bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [ClassicTheme.fbBlueHighlight, ClassicTheme.fbBlue],
              ),
              border: Border(
                bottom: BorderSide(color: ClassicTheme.fbDarkNavy, width: 2),
              ),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'bullseye',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.8,
                  ),
                ),
                Text(
                  'Stay on Target.',
                  style: TextStyle(
                    color: ClassicTheme.fbTint,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: ClassicTheme.fbBorder,
                        width: 1.5,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1A000000),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const BoeLogo(size: 62, color: ClassicTheme.fbBlue),
                        const SizedBox(height: 12),
                        if (_mode == AuthMode.register) ...[
                          const Text(
                            'Are you new?',
                            style: TextStyle(
                              fontSize: 13,
                              color: ClassicTheme.inkBlack,
                            ),
                          ),
                          const Text(
                            'Register here!',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: ClassicTheme.fbBlue,
                            ),
                          ),
                        ] else if (_mode == AuthMode.login) ...[
                          const Text(
                            'Welcome to Bullseye',
                            style: TextStyle(
                              fontSize: 14,
                              color: ClassicTheme.inkBlack,
                            ),
                          ),
                          const Text(
                            'Login Here!',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: ClassicTheme.fbBlue,
                            ),
                          ),
                        ] else ...[
                          const Text(
                            'Reset Account Access',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: ClassicTheme.fbBlue,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Enter new password',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: ClassicTheme.inkBlack,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),

                        // Wireframe Error Validation Banner ("Weak Password!!" / "Incorrect Password")
                        if (_errorMessage != null)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEBE8),
                              border: Border.all(
                                color: ClassicTheme.alertRed,
                                width: 1.2,
                              ),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: ClassicTheme.alertRed,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                              ),
                            ),
                          ),

                        if (_successMessage != null)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE9F6E5),
                              border: Border.all(
                                color: ClassicTheme.classicGreen,
                                width: 1.2,
                              ),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Text(
                              _successMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: ClassicTheme.classicGreenDark,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                              ),
                            ),
                          ),

                        // Form Inputs matching Wireframe Page 1
                        if (_mode != AuthMode.login) ...[
                          ClassicTextField(
                            controller: _usernameCtrl,
                            hintText: 'Username',
                            prefixIcon: Icons.person_outline,
                          ),
                          const SizedBox(height: 10),
                        ],
                        ClassicTextField(
                          controller: _emailCtrl,
                          hintText: _mode == AuthMode.login
                              ? 'Username/Email'
                              : 'Email',
                          prefixIcon: Icons.email_outlined,
                        ),
                        const SizedBox(height: 10),
                        ClassicTextField(
                          controller: _passwordCtrl,
                          hintText: _mode == AuthMode.forgotPassword
                              ? 'New Password (6+ chars & number)'
                              : 'Password',
                          obscureText: true,
                          prefixIcon: Icons.lock_outline,
                        ),
                        const SizedBox(height: 14),

                        // Submit Button
                        ClassicBevelButton(
                          label: _mode == AuthMode.login
                              ? 'Enter'
                              : (_mode == AuthMode.register
                                    ? 'Create Account'
                                    : 'Save & Login'),
                          isGreen: _mode == AuthMode.register,
                          fullWidth: true,
                          onPressed: _handleSubmit,
                        ),
                        const SizedBox(height: 12),

                        // Wireframe Navigation Links
                        if (_mode == AuthMode.login) ...[
                          GestureDetector(
                            onTap: () => _switchMode(AuthMode.forgotPassword),
                            child: const Text(
                              'forgot password?',
                              style: TextStyle(
                                color: ClassicTheme.fbLinkBlue,
                                decoration: TextDecoration.underline,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Are you new? ',
                                style: TextStyle(fontSize: 12.5),
                              ),
                              GestureDetector(
                                onTap: () => _switchMode(AuthMode.register),
                                child: const Text(
                                  'Register here!',
                                  style: TextStyle(
                                    color: ClassicTheme.fbLinkBlue,
                                    decoration: TextDecoration.underline,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          GestureDetector(
                            onTap: () => _switchMode(AuthMode.login),
                            child: const Text(
                              'Login',
                              style: TextStyle(
                                color: ClassicTheme.fbLinkBlue,
                                decoration: TextDecoration.underline,
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],

                        const Divider(height: 24, color: ClassicTheme.fbBorder),

                        // Instant 1-Click Demo Login for DartPad Convenience
                        OutlinedButton.icon(
                          onPressed: () {
                            _store.loginDemoUser();
                            widget.onAuthenticated();
                          },
                          icon: const Icon(
                            Icons.flash_on,
                            size: 16,
                            color: ClassicTheme.fbBlue,
                          ),
                          label: const Text(
                            'Quick Demo Login (John Doe • 1054P)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: ClassicTheme.fbBlue,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: ClassicTheme.fbBlue,
                              width: 1.2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// MAIN SHELL: NAVIGATION, HEADER, AND PLAYFUL ACCOUNTABILITY BANNER
// ============================================================================
enum ActiveRoute { home, kanban, pomodoro, methods, store, account, settings }

class BullsEyeShellScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const BullsEyeShellScreen({super.key, required this.onLogout});

  @override
  State<BullsEyeShellScreen> createState() => _BullsEyeShellScreenState();
}

class _BullsEyeShellScreenState extends State<BullsEyeShellScreen> {
  final LocalStorageService _store = LocalStorageService.instance;
  ActiveRoute _route = ActiveRoute.home;
  StudyTask? _selectedTask;

  // Android 3.0 Push Notification Banner state (Page 2 Bottom Wireframe)
  bool _showPushBanner = false;
  String _pushTaskTitle = 'TASK 1';
  Timer? _bannerAutoHideTimer;

  @override
  void initState() {
    super.initState();
    // Trigger the playful accountability notification 1.5s after login
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) _triggerAccountabilityNotification();
    });
  }

  void _triggerAccountabilityNotification() {
    final pendingTasks = _store.tasks
        .where((t) => t.status != TaskStatus.done)
        .toList();
    final targetTask = pendingTasks.isNotEmpty
        ? pendingTasks.first.title
        : 'TASK 1';

    setState(() {
      _pushTaskTitle = targetTask;
      _showPushBanner = true;
    });

    _bannerAutoHideTimer?.cancel();
    _bannerAutoHideTimer = Timer(const Duration(seconds: 7), () {
      if (mounted) {
        setState(() => _showPushBanner = false);
      }
    });
  }

  void _openTaskInPomodoro(StudyTask task) {
    setState(() {
      if (task.status == TaskStatus.notStarted) {
        task.status = TaskStatus.inProgress;
      }
      _selectedTask = task;
      _route = ActiveRoute.pomodoro;
    });
  }

  @override
  void dispose() {
    _bannerAutoHideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = _store.currentUser!;

    return Scaffold(
      backgroundColor: ClassicTheme.fbCanvas,
      body: Stack(
        children: [
          Column(
            children: [
              // Android 3.0 Honeycomb Top Status Strip
              Container(
                color: ClassicTheme.holoDark,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.gps_fixed,
                          color: ClassicTheme.holoCyan,
                          size: 12,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'BOE • ${user.username.toUpperCase()}',
                          style: const TextStyle(
                            color: ClassicTheme.holoCyan,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _triggerAccountabilityNotification,
                          child: const Icon(
                            Icons.notifications_active,
                            color: ClassicTheme.holoCyan,
                            size: 13,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          '12:30PM',
                          style: TextStyle(
                            color: ClassicTheme.holoCyan,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Classic 2000s Facebook Blue Navigation Bar
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [ClassicTheme.fbBlueHighlight, ClassicTheme.fbBlue],
                  ),
                  border: Border(
                    bottom: BorderSide(
                      color: ClassicTheme.fbDarkNavy,
                      width: 2,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    if (_route != ActiveRoute.home)
                      GestureDetector(
                        onTap: () => setState(() => _route = ActiveRoute.home),
                        child: Container(
                          margin: const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: ClassicTheme.fbDarkNavy,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: ClassicTheme.fbTint,
                              width: 1,
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.arrow_back,
                                color: Colors.white,
                                size: 14,
                              ),
                              SizedBox(width: 3),
                              Text(
                                'Home',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    GestureDetector(
                      onTap: () => setState(() => _route = ActiveRoute.home),
                      child: const BoeLogo(size: 32, color: Colors.white),
                    ),
                    const Spacer(),
                    // Points Pill matching wireframe "1054P Keep it up!"
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: ClassicTheme.fbDarkNavy,
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(
                              color: ClassicTheme.holoCyan,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            '${user.points}P',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const Text(
                          'Keep it up!',
                          style: TextStyle(
                            color: ClassicTheme.fbTint,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Active Screen Content
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: _buildBody(),
                  ),
                ),
              ),
            ],
          ),

          // Wireframe Page 2 Bottom: Playful Notification Toast ("Bullseye 20:13")
          if (_showPushBanner)
            Positioned(
              top: 26,
              left: 12,
              right: 12,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _showPushBanner = false;
                        _route = ActiveRoute.kanban;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xF0242424),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: ClassicTheme.holoCyan,
                          width: 1.5,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black45,
                            blurRadius: 8,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: const Icon(
                              Icons.gps_fixed,
                              color: ClassicTheme.inkBlack,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Text(
                                      'Bullseye',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      '20:13',
                                      style: TextStyle(
                                        color: ClassicTheme.holoCyan,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'You have a task due [$_pushTaskTitle]. When ya doing?',
                                  style: const TextStyle(
                                    color: Color(0xFFE2E8F0),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.close,
                              color: Colors.white60,
                              size: 16,
                            ),
                            onPressed: () =>
                                setState(() => _showPushBanner = false),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_route) {
      case ActiveRoute.home:
        return HomeDashboardView(
          onNavigate: (r) => setState(() => _route = r),
          onQuickStartTask: _openTaskInPomodoro,
        );
      case ActiveRoute.kanban:
        return CalendarKanbanView(
          onStartTask: _openTaskInPomodoro,
          onDataChanged: () => setState(() {}),
        );
      case ActiveRoute.pomodoro:
        final task =
            _selectedTask ??
            (_store.tasks.isNotEmpty
                ? _store.tasks.first
                : StudyTask(
                    id: 'quick',
                    title: 'FOCUS SESSION',
                    dueLabel: 'Today',
                    dayOfWeek: 'MON',
                    priority: TaskPriority.high,
                    totalLegs: 4,
                  ));
        return PomodoroSessionView(
          task: task,
          onPointsEarned: () => setState(() {}),
          onTaskCompleted: () {
            setState(() {
              _route = ActiveRoute.kanban;
            });
          },
          onExitSession: () => setState(() => _route = ActiveRoute.kanban),
        );
      case ActiveRoute.methods:
        return MethodsView(
          onLaunchPomodoro: () {
            final pending = _store.tasks
                .where((t) => t.status != TaskStatus.done)
                .toList();
            if (pending.isNotEmpty) {
              _openTaskInPomodoro(pending.first);
            } else {
              setState(() => _route = ActiveRoute.kanban);
            }
          },
        );
      case ActiveRoute.store:
        return StoreView(
          onEquipPomodoro: () => setState(() => _route = ActiveRoute.methods),
        );
      case ActiveRoute.account:
        return AccountView(
          onLogout: () {
            _store.logout();
            widget.onLogout();
          },
        );
      case ActiveRoute.settings:
        return SettingsView(
          onToggleSetting: () => setState(() {}),
          onTestNotification: _triggerAccountabilityNotification,
        );
    }
  }
}

// ============================================================================
// PAGE 2 WIREFRAME (LEFT): HOME BENTO DASHBOARD
// ============================================================================
class HomeDashboardView extends StatelessWidget {
  final ValueChanged<ActiveRoute> onNavigate;
  final ValueChanged<StudyTask> onQuickStartTask;

  const HomeDashboardView({
    super.key,
    required this.onNavigate,
    required this.onQuickStartTask,
  });

  @override
  Widget build(BuildContext context) {
    final store = LocalStorageService.instance;
    final user = store.currentUser!;
    final nextTasks = store.tasks
        .where((t) => t.status != TaskStatus.done)
        .toList();
    final StudyTask? urgentTask = nextTasks.isNotEmpty ? nextTasks.first : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Classic 2000s Profile Welcome Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: ClassicTheme.fbBorder, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Classic square blue silhouette avatar
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: ClassicTheme.fbTint,
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(
                          color: ClassicTheme.fbSubBar,
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.person,
                        size: 46,
                        color: ClassicTheme.fbBlue,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Welcome,',
                            style: TextStyle(
                              fontSize: 14,
                              color: ClassicTheme.fbSubBar,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            user.username,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              fontStyle: FontStyle.italic,
                              color: ClassicTheme.inkBlack,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: ClassicTheme.fbCanvas,
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: ClassicTheme.fbBorder),
                  ),
                  child: Text(
                    urgentTask != null
                        ? "There's a task due tomorrow! Better get going???"
                        : "All caught up? Doubt it. Add another task!",
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w600,
                      color: ClassicTheme.inkBlack,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Quick Pomodoro Hero Launcher (Page 1 Top-Right Wireframe)
          _ClassicBentoTile(
            onTap: () {
              if (urgentTask != null) {
                onQuickStartTask(urgentTask);
              } else {
                onNavigate(ActiveRoute.pomodoro);
              }
            },
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: ClassicTheme.fbTint,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: ClassicTheme.fbBlue, width: 1.5),
                  ),
                  child: const Icon(
                    Icons.timer,
                    size: 34,
                    color: ClassicTheme.fbBlue,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pomodoro',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: ClassicTheme.inkBlack,
                        ),
                      ),
                      Text(
                        urgentTask != null
                            ? 'Timer • Ready for ${urgentTask.title} (${urgentTask.dueLabel})'
                            : 'Timer • Tap to start focus legs',
                        style: const TextStyle(
                          fontSize: 12,
                          color: ClassicTheme.fbBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.play_circle_fill,
                  color: ClassicTheme.classicGreen,
                  size: 32,
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Row 1 of Bento Grid: Methods | Kanban
          Row(
            children: [
              Expanded(
                child: _ClassicBentoTile(
                  height: 128,
                  onTap: () => onNavigate(ActiveRoute.methods),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.fact_check_outlined,
                        size: 40,
                        color: ClassicTheme.fbBlue,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Methods',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: ClassicTheme.inkBlack,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'You have! (Pomodoro)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: ClassicTheme.fbSubBar,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ClassicBentoTile(
                  height: 128,
                  onTap: () => onNavigate(ActiveRoute.kanban),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.view_kanban_outlined,
                        size: 40,
                        color: ClassicTheme.fbBlue,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Kanban',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: ClassicTheme.inkBlack,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        urgentTask != null
                            ? '${urgentTask.title} (To do!)'
                            : 'Board DD:MM:YY',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: ClassicTheme.alertRed,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Row 2 of Bento Grid: My Account | Stg.
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _ClassicBentoTile(
                  height: 78,
                  onTap: () => onNavigate(ActiveRoute.account),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.account_box,
                        size: 28,
                        color: ClassicTheme.fbBlue,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'My Account',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                          color: ClassicTheme.inkBlack,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _ClassicBentoTile(
                  height: 78,
                  onTap: () => onNavigate(ActiveRoute.settings),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.settings,
                        size: 26,
                        color: ClassicTheme.fbBlue,
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Stg.',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: ClassicTheme.inkBlack,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Bottom Wide Tile: 1054P | The Store ("Looking for new methods?")
          _ClassicBentoTile(
            onTap: () => onNavigate(ActiveRoute.store),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: ClassicTheme.fbTint,
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: ClassicTheme.fbBorder),
                  ),
                  child: Text(
                    '${user.points}P',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      color: ClassicTheme.fbBlue,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Icon(
                            Icons.storefront,
                            size: 24,
                            color: ClassicTheme.fbBlue,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'The Store',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: ClassicTheme.inkBlack,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Looking for new methods?',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontStyle: FontStyle.italic,
                          color: ClassicTheme.fbSubBar,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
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

class _ClassicBentoTile extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final double? height;

  const _ClassicBentoTile({
    required this.child,
    required this.onTap,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          height: height,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: ClassicTheme.fbBorder, width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12000000),
                offset: Offset(0, 1),
                blurRadius: 2,
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

// ============================================================================
// PAGE 2 WIREFRAME (CENTER): CALENDAR / KANBAN & + ADD A TASK
// ============================================================================
class CalendarKanbanView extends StatefulWidget {
  final ValueChanged<StudyTask> onStartTask;
  final VoidCallback onDataChanged;

  const CalendarKanbanView({
    super.key,
    required this.onStartTask,
    required this.onDataChanged,
  });

  @override
  State<CalendarKanbanView> createState() => _CalendarKanbanViewState();
}

class _CalendarKanbanViewState extends State<CalendarKanbanView> {
  final LocalStorageService _store = LocalStorageService.instance;
  final List<String> _days = [
    'ALL',
    'SUN',
    'MON',
    'TUE',
    'WED',
    'THU',
    'FRI',
    'SAT',
  ];
  String _selectedDay = 'ALL';
  bool _kanbanBoardMode =
      false; // False = Wireframe List View, True = 3-Column Kanban

  void _showAddTaskDialog() {
    final nameCtrl = TextEditingController();
    final dueCtrl = TextEditingController(text: 'Due tmrw');
    String chosenDay = 'MON';
    TaskPriority chosenPriority = TaskPriority.high;
    int chosenLegs = 4;
    String chosenMethod = 'Pomodoro';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(5),
            side: const BorderSide(color: ClassicTheme.fbBlue, width: 2),
          ),
          titlePadding: EdgeInsets.zero,
          title: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: ClassicTheme.fbBlue,
            child: const Row(
              children: [
                Icon(Icons.add_task, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text(
                  '+ ADD A TASK',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Task Name',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
                const SizedBox(height: 4),
                ClassicTextField(
                  controller: nameCtrl,
                  hintText: 'e.g. Finish Physics Lab Report',
                ),
                const SizedBox(height: 12),

                const Text(
                  'Due Date & Calendar Day',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: ClassicTextField(
                        controller: dueCtrl,
                        hintText: 'Due tmrw / Due Fri',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(
                            color: const Color(0xFF8B9DC3),
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: chosenDay,
                            isExpanded: true,
                            items:
                                [
                                      'SUN',
                                      'MON',
                                      'TUE',
                                      'WED',
                                      'THU',
                                      'FRI',
                                      'SAT',
                                    ]
                                    .map(
                                      (d) => DropdownMenuItem(
                                        value: d,
                                        child: Text(
                                          d,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() => chosenDay = val);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                const Text(
                  'Priority Level',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _priorityChip(
                      label: 'Low (*)',
                      selected: chosenPriority == TaskPriority.low,
                      onTap: () => setModalState(
                        () => chosenPriority = TaskPriority.low,
                      ),
                    ),
                    const SizedBox(width: 6),
                    _priorityChip(
                      label: 'Med (***)',
                      selected: chosenPriority == TaskPriority.medium,
                      onTap: () => setModalState(
                        () => chosenPriority = TaskPriority.medium,
                      ),
                    ),
                    const SizedBox(width: 6),
                    _priorityChip(
                      label: 'High (>>>)',
                      selected: chosenPriority == TaskPriority.high,
                      onTap: () => setModalState(
                        () => chosenPriority = TaskPriority.high,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    // Pomodoro Legs Selector
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pomodoro Legs',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              border: Border.all(
                                color: const Color(0xFF8B9DC3),
                                width: 1.5,
                              ),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int>(
                                value: chosenLegs,
                                isExpanded: true,
                                items: [1, 2, 3, 4, 5, 6, 8]
                                    .map(
                                      (n) => DropdownMenuItem(
                                        value: n,
                                        child: Text(
                                          '$n Leg${n > 1 ? 's' : ''}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setModalState(() => chosenLegs = val);
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Study Method Selector (Pomodoro only per MVP scope)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Study Method',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: ClassicTheme.fbCanvas,
                              border: Border.all(
                                color: const Color(0xFF8B9DC3),
                                width: 1.5,
                              ),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: chosenMethod,
                                isExpanded: true,
                                items: const [
                                  DropdownMenuItem(
                                    value: 'Pomodoro',
                                    child: Text(
                                      'Pomodoro',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setModalState(() => chosenMethod = val);
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'Cancel',
                style: TextStyle(color: ClassicTheme.fbSubBar),
              ),
            ),
            ClassicBevelButton(
              label: 'Save Task',
              isGreen: true,
              onPressed: () {
                final title = nameCtrl.text.trim().isEmpty
                    ? 'TASK ${_store.tasks.length + 1}'
                    : nameCtrl.text.trim().toUpperCase();
                final due = dueCtrl.text.trim().isEmpty
                    ? 'Due $chosenDay'
                    : dueCtrl.text.trim();

                setState(() {
                  _store.tasks.add(
                    StudyTask(
                      id: 't_${DateTime.now().millisecondsSinceEpoch}',
                      title: title,
                      dueLabel: due,
                      dayOfWeek: chosenDay,
                      priority: chosenPriority,
                      totalLegs: chosenLegs,
                      method: chosenMethod,
                    ),
                  );
                });
                widget.onDataChanged();
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _priorityChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: selected ? ClassicTheme.fbBlue : Colors.white,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(
              color: selected ? ClassicTheme.fbDarkNavy : ClassicTheme.fbBorder,
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: selected ? Colors.white : ClassicTheme.inkBlack,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredTasks = _selectedDay == 'ALL'
        ? _store.tasks
        : _store.tasks.where((t) => t.dayOfWeek == _selectedDay).toList();

    return Column(
      children: [
        // Sub-header: View Toggle (Calendar List vs. Kanban Columns)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: ClassicTheme.fbTint,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'CALENDAR / KANBAN',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13.5,
                  color: ClassicTheme.inkBlack,
                ),
              ),
              Row(
                children: [
                  _modeToggleTab(
                    label: 'Schedule List',
                    active: !_kanbanBoardMode,
                    onTap: () => setState(() => _kanbanBoardMode = false),
                  ),
                  const SizedBox(width: 4),
                  _modeToggleTab(
                    label: 'Kanban Board',
                    active: _kanbanBoardMode,
                    onTap: () => setState(() => _kanbanBoardMode = true),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Wireframe SUN MON TUE WED THU FRI SAT Strip
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              top: BorderSide(color: ClassicTheme.fbBorder, width: 1.5),
              bottom: BorderSide(color: ClassicTheme.inkBlack, width: 1.5),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: _days.map((day) {
              final isSelected = _selectedDay == day;
              return GestureDetector(
                onTap: () => setState(() => _selectedDay = day),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    border: isSelected
                        ? const Border(
                            bottom: BorderSide(
                              color: ClassicTheme.fbBlue,
                              width: 2.5,
                            ),
                          )
                        : null,
                  ),
                  child: Text(
                    day,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: isSelected
                          ? FontWeight.w900
                          : FontWeight.w600,
                      color: isSelected
                          ? ClassicTheme.fbBlue
                          : ClassicTheme.inkBlack,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        // Main Task List or Kanban Board
        Expanded(
          child: _kanbanBoardMode
              ? _buildKanbanColumns(filteredTasks)
              : _buildWireframeTaskList(filteredTasks),
        ),
      ],
    );
  }

  Widget _modeToggleTab({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active ? ClassicTheme.fbBlue : Colors.white,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: ClassicTheme.fbDarkNavy, width: 1),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: active ? Colors.white : ClassicTheme.fbBlue,
          ),
        ),
      ),
    );
  }

  Widget _buildWireframeTaskList(List<StudyTask> tasks) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        if (tasks.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: ClassicTheme.fbBorder),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'No tasks scheduled for this day.\nTap "+ ADD A TASK" below to lock one in!',
              textAlign: TextAlign.center,
              style: TextStyle(color: ClassicTheme.fbSubBar, fontSize: 13),
            ),
          )
        else
          ...tasks.map((task) => _buildTaskRowCard(task)),

        const SizedBox(height: 8),

        // Wireframe "+ ADD A TASK" grey/classic bar button
        GestureDetector(
          onTap: _showAddTaskDialog,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: const Color(0xFFD9DEE8),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: ClassicTheme.fbBorder, width: 1.5),
            ),
            child: const Row(
              children: [
                Icon(Icons.add, color: ClassicTheme.fbBlue, size: 22),
                SizedBox(width: 8),
                Text(
                  'ADD A TASK',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13.5,
                    color: ClassicTheme.fbBlue,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTaskRowCard(StudyTask task) {
    final bool isDone = task.status == TaskStatus.done;
    final bool isInProgress = task.status == TaskStatus.inProgress;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDone ? const Color(0xFFF3F6FA) : Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: isInProgress ? ClassicTheme.fbBlue : ClassicTheme.fbBorder,
          width: isInProgress ? 1.8 : 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14.5,
                        decoration: isDone ? TextDecoration.lineThrough : null,
                        color: ClassicTheme.inkBlack,
                      ),
                    ),
                    Text(
                      task.statusLabel,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: isDone
                            ? ClassicTheme.classicGreen
                            : (isInProgress
                                  ? ClassicTheme.fbBlue
                                  : ClassicTheme.fbSubBar),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${task.dueLabel} • ${task.dayOfWeek} • ${task.completedLegs}/${task.totalLegs} legs (${task.method})',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: ClassicTheme.inkBlack,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                task.prioritySymbol,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  color: task.priority == TaskPriority.high
                      ? ClassicTheme.fbBlue
                      : ClassicTheme.fbSubBar,
                ),
              ),
              const SizedBox(height: 4),
              if (isDone)
                const Text(
                  'Done!',
                  style: TextStyle(
                    color: ClassicTheme.classicGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                  ),
                )
              else
                GestureDetector(
                  onTap: () => widget.onStartTask(task),
                  child: Text(
                    isInProgress ? 'Continue!' : 'Start!',
                    style: const TextStyle(
                      color: ClassicTheme.fbLinkBlue,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKanbanColumns(List<StudyTask> tasks) {
    final todo = tasks.where((t) => t.status == TaskStatus.notStarted).toList();
    final progress = tasks
        .where((t) => t.status == TaskStatus.inProgress)
        .toList();
    final done = tasks.where((t) => t.status == TaskStatus.done).toList();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _kanbanSection('IN PROGRESS (${progress.length})', progress),
        const SizedBox(height: 10),
        _kanbanSection('TO DO (${todo.length})', todo),
        const SizedBox(height: 10),
        _kanbanSection('COMPLETED (${done.length})', done),
        const SizedBox(height: 10),
        ClassicBevelButton(
          label: '+ ADD A TASK',
          fullWidth: true,
          onPressed: _showAddTaskDialog,
        ),
      ],
    );
  }

  Widget _kanbanSection(String heading, List<StudyTask> items) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ClassicTheme.fbTint,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: ClassicTheme.fbBorder, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            heading,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 12,
              color: ClassicTheme.fbDarkNavy,
            ),
          ),
          const SizedBox(height: 6),
          if (items.isEmpty)
            const Text(
              'No tasks in this column.',
              style: TextStyle(fontSize: 11.5, color: ClassicTheme.fbSubBar),
            )
          else
            ...items.map((t) => _buildTaskRowCard(t)),
        ],
      ),
    );
  }
}

// ============================================================================
// PAGE 1 & 2 WIREFRAME: POMODORO TASK SESSION + 4-STEP COMPLETE CONFIRMATION
// ============================================================================
enum PomodoroPhase { work, shortBreak, longBreak }

class PomodoroSessionView extends StatefulWidget {
  final StudyTask task;
  final VoidCallback onPointsEarned;
  final VoidCallback onTaskCompleted;
  final VoidCallback onExitSession;

  const PomodoroSessionView({
    super.key,
    required this.task,
    required this.onPointsEarned,
    required this.onTaskCompleted,
    required this.onExitSession,
  });

  @override
  State<PomodoroSessionView> createState() => _PomodoroSessionViewState();
}

class _PomodoroSessionViewState extends State<PomodoroSessionView> {
  final LocalStorageService _store = LocalStorageService.instance;

  late int _currentLeg;
  PomodoroPhase _phase = PomodoroPhase.work;
  late int _secondsRemaining;
  bool _isRunning = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _currentLeg = (widget.task.completedLegs + 1).clamp(
      1,
      widget.task.totalLegs,
    );
    _secondsRemaining = _durationForPhase(PomodoroPhase.work);
  }

  int _durationForPhase(PomodoroPhase phase) {
    if (_store.demoFastTimer) {
      // Demo Speed Mode: 5s work leg, 3s short break, 4s long break
      switch (phase) {
        case PomodoroPhase.work:
          return 5;
        case PomodoroPhase.shortBreak:
          return 3;
        case PomodoroPhase.longBreak:
          return 4;
      }
    } else {
      // Classic Pomodoro intervals: 25m / 5m / 15m
      switch (phase) {
        case PomodoroPhase.work:
          return 25 * 60;
        case PomodoroPhase.shortBreak:
          return 5 * 60;
        case PomodoroPhase.longBreak:
          return 15 * 60;
      }
    }
  }

  void _toggleTimer() {
    if (_isRunning) {
      _ticker?.cancel();
      setState(() => _isRunning = false);
    } else {
      setState(() => _isRunning = true);
      _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        if (_secondsRemaining > 1) {
          setState(() => _secondsRemaining--);
        } else {
          timer.cancel();
          _handlePhaseComplete();
        }
      });
    }
  }

  void _handlePhaseComplete() {
    setState(() => _isRunning = false);

    if (_phase == PomodoroPhase.work) {
      // Award +25P per completed Pomodoro leg (1054P -> 1079P -> 1104P -> 1129P -> 1154P)
      final user = _store.currentUser!;
      user.points += 25;
      user.completedLegs += 1;
      if (widget.task.completedLegs < widget.task.totalLegs) {
        widget.task.completedLegs += 1;
      }
      widget.onPointsEarned();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Leg $_currentLeg complete! +25P tallied (${user.points}P total)',
          ),
          backgroundColor: ClassicTheme.classicGreen,
          duration: const Duration(seconds: 2),
        ),
      );

      // Determine Short Break vs. Long Break (Leg 4 or final leg)
      if (_currentLeg >= widget.task.totalLegs || _currentLeg % 4 == 0) {
        setState(() {
          _phase = PomodoroPhase.longBreak;
          _secondsRemaining = _durationForPhase(PomodoroPhase.longBreak);
        });
      } else {
        setState(() {
          _phase = PomodoroPhase.shortBreak;
          _secondsRemaining = _durationForPhase(PomodoroPhase.shortBreak);
        });
      }
    } else if (_phase == PomodoroPhase.shortBreak) {
      // Advance to next leg
      setState(() {
        _currentLeg += 1;
        _phase = PomodoroPhase.work;
        _secondsRemaining = _durationForPhase(PomodoroPhase.work);
      });
    } else {
      // Long break finished -> prompt 4-step Task Complete Confirm
      _launchTaskCompleteConfirmFlow();
    }
  }

  String _formatClock(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  // ==========================================================================
  // PAGE 2 WIREFRAME: 4-STEP PLAYFUL ACCOUNTABILITY TASK COMPLETE CONFIRM
  // Step 1: "...did you get it done?" -> [Not yet] | [Yes]
  // Step 2: "Are you sure?" -> [No] | [Yes]
  // Step 3: "Really sure?" -> [Yes] | [No]  <-- SWAPPED BUTTONS PER WIREFRAME!
  // Step 4: Randomized message ("I will find out.", etc.) -> [No] | [Yes]
  // ==========================================================================
  void _launchTaskCompleteConfirmFlow() {
    _ticker?.cancel();
    setState(() => _isRunning = false);

    final List<String> step4Messages = [
      'I will find out.',
      'My dart is aimed at your excuses.',
      'Honesty builds character. Lying loses P.',
      'Okay, I trust you... for now.',
    ];
    final String chosenStep4Message =
        step4Messages[Random().nextInt(step4Messages.length)];

    int step = 1;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          String promptText;
          String leftBtnLabel;
          String rightBtnLabel;
          bool leftIsConfirm = false;

          if (step == 1) {
            promptText = '...did you get it done?';
            leftBtnLabel = 'Not yet';
            rightBtnLabel = 'Yes';
          } else if (step == 2) {
            promptText = 'Are you sure?';
            leftBtnLabel = 'No';
            rightBtnLabel = 'Yes';
          } else if (step == 3) {
            // Wireframe trick: "Really sure?" swaps Yes to the LEFT and No to the RIGHT!
            promptText = 'Really sure?';
            leftBtnLabel = 'Yes';
            rightBtnLabel = 'No';
            leftIsConfirm = true;
          } else {
            promptText = chosenStep4Message;
            leftBtnLabel = 'No';
            rightBtnLabel = 'Yes';
          }

          void onConfirmTap() {
            if (step < 4) {
              setDialogState(() => step++);
            } else {
              // Confirmed done!
              Navigator.pop(ctx);
              widget.task.status = TaskStatus.done;
              _store.currentUser!.completedTasks += 1;
              widget.onPointsEarned();
              ScaffoldMessenger.of(this.context).showSnackBar(
                SnackBar(
                  content: Text(
                    '${widget.task.title} marked DONE! Total: ${_store.currentUser!.points}P',
                  ),
                  backgroundColor: ClassicTheme.fbBlue,
                ),
              );
              widget.onTaskCompleted();
            }
          }

          void onRejectTap() {
            Navigator.pop(ctx);
            ScaffoldMessenger.of(this.context).showSnackBar(
              const SnackBar(
                content: Text('Caught ya! Back to the Pomodoro grind!'),
                backgroundColor: ClassicTheme.alertRed,
                duration: Duration(seconds: 2),
              ),
            );
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
              side: const BorderSide(color: ClassicTheme.inkBlack, width: 2),
            ),
            titlePadding: EdgeInsets.zero,
            title: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: ClassicTheme.fbBlue,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'TASK COMPLETE CONFIRM',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Step $step / 4',
                    style: const TextStyle(
                      color: ClassicTheme.holoCyan,
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            content: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                promptText,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: ClassicTheme.inkBlack,
                ),
              ),
            ),
            actionsAlignment: MainAxisAlignment.spaceEvenly,
            actions: [
              TextButton(
                onPressed: leftIsConfirm ? onConfirmTap : onRejectTap,
                child: Text(
                  leftBtnLabel,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: ClassicTheme.inkBlack,
                  ),
                ),
              ),
              TextButton(
                onPressed: leftIsConfirm ? onRejectTap : onConfirmTap,
                child: Text(
                  rightBtnLabel,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: ClassicTheme.fbBlue,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String phaseHeadline;
    final IconData phaseIllustration;
    final Color phaseAccent;

    switch (_phase) {
      case PomodoroPhase.work:
        phaseHeadline = 'Its go time!';
        phaseIllustration = Icons.directions_run;
        phaseAccent = ClassicTheme.fbBlue;
        break;
      case PomodoroPhase.shortBreak:
        final nextLeg = (_currentLeg + 1).clamp(1, widget.task.totalLegs);
        phaseHeadline = 'Short break!\nPrepare for leg $nextLeg';
        phaseIllustration = Icons.access_time_filled;
        phaseAccent = ClassicTheme.holoCyan;
        break;
      case PomodoroPhase.longBreak:
        phaseHeadline = 'Long break!\nEnjoy the coffee.';
        phaseIllustration = Icons.coffee;
        phaseAccent = ClassicTheme.classicGreen;
        break;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          // Top Active Task Strip matching Page 2 Wireframe
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: ClassicTheme.fbBorder, width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          widget.task.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                            color: ClassicTheme.inkBlack,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          widget.task.statusLabel,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: ClassicTheme.fbSubBar,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${widget.task.dueLabel} • Goal: ${widget.task.totalLegs} legs (+25P/leg)',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: ClassicTheme.inkBlack,
                      ),
                    ),
                  ],
                ),
                if (_store.demoFastTimer)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: ClassicTheme.holoDark,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: const Text(
                      'DEMO 5S',
                      style: TextStyle(
                        color: ClassicTheme.holoCyan,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Main Pomodoro Frame matching Page 1 & 2 Wireframes
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: ClassicTheme.inkBlack, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A000000),
                  offset: Offset(0, 2),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Column(
              children: [
                // Large Leg Number inside Tomato Outline + "Pomodoro"
                PomodoroTomatoBackdrop(legNumber: _currentLeg, size: 118),
                const Text(
                  'Pomodoro',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: ClassicTheme.inkBlack,
                  ),
                ),

                const SizedBox(height: 12),

                // Digital Countdown Clock
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: ClassicTheme.holoDark,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: phaseAccent, width: 2),
                  ),
                  child: Text(
                    _formatClock(_secondsRemaining),
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: ClassicTheme.holoCyan,
                      letterSpacing: 2,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Phase Illustration (Runner / Clock / Coffee)
                Container(
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(
                    color: ClassicTheme.fbCanvas,
                    shape: BoxShape.circle,
                    border: Border.all(color: ClassicTheme.fbBorder, width: 2),
                  ),
                  child: Icon(
                    phaseIllustration,
                    size: 48,
                    color: ClassicTheme.inkBlack,
                  ),
                ),

                const SizedBox(height: 12),

                // Wireframe Phase Copy ("Its go time!" / "Short break!..." / "Long break!...")
                Text(
                  phaseHeadline,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.bold,
                    color: ClassicTheme.inkBlack,
                  ),
                ),

                const SizedBox(height: 18),

                // Timer Controls: Start/Pause + Fast-Complete Leg Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ClassicBevelButton(
                      label: _isRunning ? 'Pause' : 'Start Timer',
                      isGreen: !_isRunning,
                      icon: _isRunning ? Icons.pause : Icons.play_arrow,
                      onPressed: _toggleTimer,
                    ),
                    const SizedBox(width: 10),
                    ClassicBevelButton(
                      label: 'Complete Leg',
                      icon: Icons.fast_forward,
                      onPressed: () {
                        _ticker?.cancel();
                        _handlePhaseComplete();
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Wireframe "End session?" Link (Triggers 4-Step Task Complete Confirm)
                GestureDetector(
                  onTap: _launchTaskCompleteConfirmFlow,
                  child: const Text(
                    'End session?',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: ClassicTheme.inkBlack,
                      decoration: TextDecoration.underline,
                    ),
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

// ============================================================================
// SECONDARY MVP SCREENS: METHODS, THE STORE, MY ACCOUNT, SETTINGS
// ============================================================================
class MethodsView extends StatelessWidget {
  final VoidCallback onLaunchPomodoro;

  const MethodsView({super.key, required this.onLaunchPomodoro});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: ClassicTheme.fbBorder, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.timer, color: ClassicTheme.fbBlue, size: 28),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Active Study Method: Pomodoro',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: ClassicTheme.inkBlack,
                      ),
                    ),
                  ),
                  Chip(
                    label: Text(
                      'EQUIPPED',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    backgroundColor: ClassicTheme.classicGreen,
                  ),
                ],
              ),
              const Divider(height: 20),
              const Text(
                'How BullsEye Pomodoro Works:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 6),
              const Text(
                '• Focus Leg: 25 minutes (or 5s in Demo Speed Mode)\n'
                '• Short Break: 5 minutes after Legs 1, 2, and 3\n'
                '• Long Break: 15 minutes after Leg 4 ("Enjoy the coffee.")\n'
                '• Point Yield: +25P tallied per completed Pomodoro leg!',
                style: TextStyle(fontSize: 12.5, height: 1.45),
              ),
              const SizedBox(height: 16),
              ClassicBevelButton(
                label: 'Start a Pomodoro Session',
                isGreen: true,
                fullWidth: true,
                icon: Icons.play_arrow,
                onPressed: onLaunchPomodoro,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class StoreView extends StatelessWidget {
  final VoidCallback onEquipPomodoro;

  const StoreView({super.key, required this.onEquipPomodoro});

  @override
  Widget build(BuildContext context) {
    final user = LocalStorageService.instance.currentUser!;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: ClassicTheme.fbBorder, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'THE STORE',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: ClassicTheme.inkBlack,
                    ),
                  ),
                  Text(
                    'Balance: ${user.points}P',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: ClassicTheme.fbBlue,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Looking for new methods? Pomodoro is unlocked and ready for MVP.',
                style: TextStyle(fontSize: 12, color: ClassicTheme.fbSubBar),
              ),
              const Divider(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ClassicTheme.fbCanvas,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: ClassicTheme.fbBlue, width: 1.5),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.timer,
                      size: 36,
                      color: ClassicTheme.fbBlue,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pomodoro Technique',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 14.5,
                            ),
                          ),
                          Text(
                            'Classic 4-leg focus & coffee break cycle • +25P/leg',
                            style: TextStyle(fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    ClassicBevelButton(
                      label: 'Owned',
                      isGreen: true,
                      onPressed: onEquipPomodoro,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class AccountView extends StatelessWidget {
  final VoidCallback onLogout;

  const AccountView({super.key, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final user = LocalStorageService.instance.currentUser!;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: ClassicTheme.fbBorder, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: ClassicTheme.fbTint,
                      border: Border.all(color: ClassicTheme.fbBlue),
                    ),
                    child: const Icon(
                      Icons.person,
                      size: 40,
                      color: ClassicTheme.fbBlue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.username,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        user.email,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: ClassicTheme.fbSubBar,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 24),
              _statRow('Total Bullseye Points', '${user.points}P'),
              _statRow('Completed Pomodoro Legs', '${user.completedLegs}'),
              _statRow('Tasks Verified Done', '${user.completedTasks}'),
              const SizedBox(height: 18),
              ClassicBevelButton(
                label: 'Log Out',
                fullWidth: true,
                icon: Icons.logout,
                onPressed: onLogout,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13)),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 14,
              color: ClassicTheme.fbBlue,
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsView extends StatelessWidget {
  final VoidCallback onToggleSetting;
  final VoidCallback onTestNotification;

  const SettingsView({
    super.key,
    required this.onToggleSetting,
    required this.onTestNotification,
  });

  @override
  Widget build(BuildContext context) {
    final store = LocalStorageService.instance;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: ClassicTheme.fbBorder, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SETTINGS (STG.)',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                  color: ClassicTheme.inkBlack,
                ),
              ),
              const Divider(height: 18),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: ClassicTheme.fbBlue,
                title: const Text(
                  'Demo Speed Timer (5s Legs)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                ),
                subtitle: const Text(
                  'ON = 5s focus / 3s break for quick testing.\nOFF = Classic 25m focus / 5m & 15m breaks.',
                  style: TextStyle(fontSize: 11.5),
                ),
                value: store.demoFastTimer,
                onChanged: (val) {
                  store.demoFastTimer = val;
                  onToggleSetting();
                },
              ),
              const Divider(height: 18),
              ClassicBevelButton(
                label: 'Test Accountability Push Banner',
                fullWidth: true,
                icon: Icons.notifications_active,
                onPressed: onTestNotification,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
