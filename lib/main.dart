import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------- Teal / Green palette ----------
const kBg = Color(0xFF0B1B1A); // dark background
const kCard = Color(0xFF14292A); // dark cards
const kBlue = Color(0xFF0D9488); // main color (teal)
const kGreen = Color(0xFF22C55E); // genuine / success
const kOrange = Color(0xFFF59E0B); // forged / warning

final themeNotifier = ValueNotifier<ThemeMode>(ThemeMode.dark);
final largeFontNotifier = ValueNotifier<bool>(false);

Color cardOf(BuildContext c) => Theme.of(c).cardColor;
Color dim(BuildContext c) =>
    Theme.of(c).colorScheme.onSurface.withValues(alpha: 0.6);

// ---------- Auth (stored locally on the phone) ----------
class Auth {
  static late SharedPreferences p;
  static Future<void> init() async => p = await SharedPreferences.getInstance();

  static Map<String, dynamic> _users() =>
      Map<String, dynamic>.from(jsonDecode(p.getString('users') ?? '{}'));
  static String? get current => p.getString('current');
  static bool get loggedIn => current != null;
  static String get name => _users()[current]?['name'] ?? '';
  static String get email => current ?? '';

  static Future<String?> signUp(String name, String email, String pass) async {
    email = email.trim().toLowerCase();
    final u = _users();
    if (u.containsKey(email)) return 'This email is already registered';
    u[email] = {'name': name.trim(), 'pass': pass};
    await p.setString('users', jsonEncode(u));
    await p.setString('current', email);
    return null;
  }

  static Future<String?> login(String email, String pass) async {
    email = email.trim().toLowerCase();
    final u = _users();
    if (!u.containsKey(email)) return 'No account found for this email';
    if (u[email]['pass'] != pass) return 'Incorrect password';
    await p.setString('current', email);
    return null;
  }

  static Future<void> logout() => p.remove('current');
}

// After login / signup: onboarding first time, otherwise Home
void goAfterAuth(BuildContext context) {
  final seen = Auth.p.getBool('seenOnboarding') ?? false;
  Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
          builder: (_) => seen ? const HomeScreen() : const OnboardingScreen()),
          (r) => false);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Auth.init();
  themeNotifier.value =
  (Auth.p.getBool('dark') ?? true) ? ThemeMode.dark : ThemeMode.light;
  largeFontNotifier.value = Auth.p.getBool('large') ?? false;
  runApp(const SignatureGuardApp());
}

class SignatureGuardApp extends StatelessWidget {
  const SignatureGuardApp({super.key});

  ThemeData _theme(bool dark) {
    final bg = dark ? kBg : const Color(0xFFF0FDFA);
    final scheme = ColorScheme.fromSeed(
      seedColor: kBlue,
      brightness: dark ? Brightness.dark : Brightness.light,
    ).copyWith(primary: kBlue);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      cardColor: dark ? kCard : Colors.white,
      appBarTheme: AppBarTheme(
          backgroundColor: bg,
          foregroundColor: dark ? Colors.white : const Color(0xFF0F172A),
          elevation: 0,
          centerTitle: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, child) => ValueListenableBuilder<bool>(
        valueListenable: largeFontNotifier,
        builder: (context, large, child) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'SignatureGuard',
          themeMode: mode,
          theme: _theme(false),
          darkTheme: _theme(true),
          builder: (ctx, child) => MediaQuery(
            data: MediaQuery.of(ctx)
                .copyWith(textScaler: TextScaler.linear(large ? 1.25 : 1.0)),
            child: child!,
          ),
          home: const SplashScreen(),
        ),
      ),
    );
  }
}

// ---------- Common widgets ----------
class ShieldLogo extends StatelessWidget {
  final double size;
  const ShieldLogo({super.key, this.size = 110});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size * 1.15), painter: _ShieldPainter());
}

class _ShieldPainter extends CustomPainter {
  Path _shield(double w, double h) => Path()
    ..moveTo(w / 2, 0)
    ..lineTo(w, h * 0.15)
    ..quadraticBezierTo(w, h * 0.7, w / 2, h)
    ..quadraticBezierTo(0, h * 0.7, 0, h * 0.15)
    ..close();

  @override
  void paint(Canvas c, Size s) {
    c.drawPath(
        _shield(s.width, s.height),
        Paint()
          ..shader = const LinearGradient(
              colors: [Color(0xFFCFD8DC), Color(0xFF37474F)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight)
              .createShader(Offset.zero & s));
    c.save();
    c.translate(s.width * 0.1, s.height * 0.08);
    c.drawPath(_shield(s.width * 0.8, s.height * 0.84),
        Paint()..color = const Color(0xFF134E4A));
    c.restore();
    final pen = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.width * 0.05
      ..strokeCap = StrokeCap.round;
    final sig = Path()
      ..moveTo(s.width * 0.25, s.height * 0.62)
      ..quadraticBezierTo(
          s.width * 0.4, s.height * 0.4, s.width * 0.5, s.height * 0.6)
      ..quadraticBezierTo(
          s.width * 0.6, s.height * 0.75, s.width * 0.78, s.height * 0.45);
    c.drawPath(sig, pen);
    c.drawCircle(Offset(s.width * 0.5, s.height * 0.28), s.width * 0.07,
        Paint()..color = const Color(0xFF5EEAD4));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class BrandText extends StatelessWidget {
  final double size;
  const BrandText({super.key, this.size = 32});
  @override
  Widget build(BuildContext context) => RichText(
    text: TextSpan(
        style: TextStyle(fontSize: size, fontWeight: FontWeight.bold),
        children: [
          TextSpan(
              text: 'Signature',
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface)),
          const TextSpan(text: 'Guard', style: TextStyle(color: kBlue)),
        ]),
  );
}

class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final Color color;
  const PrimaryButton(this.text, this.onTap, {super.key, this.color = kBlue});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 50,
    child: ElevatedButton(
      style: ElevatedButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25))),
      onPressed: onTap,
      child: Text(text,
          style: const TextStyle(
              fontSize: 16,
              color: Colors.white,
              fontWeight: FontWeight.w600)),
    ),
  );
}

class AppField extends StatefulWidget {
  final TextEditingController ctrl;
  final String hint;
  final IconData icon;
  final bool password;
  final String? Function(String?)? validator;
  const AppField(this.ctrl, this.hint, this.icon,
      {super.key, this.password = false, this.validator});
  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  bool _hide = true;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: widget.ctrl,
        obscureText: widget.password && _hide,
        validator: widget.validator,
        keyboardType:
        widget.password ? TextInputType.text : TextInputType.emailAddress,
        decoration: InputDecoration(
          hintText: widget.hint,
          prefixIcon: Icon(widget.icon),
          suffixIcon: widget.password
              ? IconButton(
              icon: Icon(_hide ? Icons.visibility_off : Icons.visibility),
              onPressed: () => setState(() => _hide = !_hide))
              : null,
          filled: true,
          fillColor: cardOf(context),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none),
        ),
      ),
    );
  }
}

void snack(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

// ---------- 1. Splash ----------
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      final next = Auth.loggedIn ? const HomeScreen() : const LoginScreen();
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => next));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const ShieldLogo(size: 110),
          const SizedBox(height: 20),
          const BrandText(),
          const SizedBox(height: 8),
          Text('Verify • Detect • Secure',
              style: TextStyle(color: dim(context))),
        ]),
      ),
    );
  }
}

// ---------- 2. Sign In ----------
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final err = await Auth.login(_email.text, _pass.text);
    if (!mounted) return;
    if (err != null) {
      snack(context, err);
    } else {
      goAfterAuth(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(children: [
                const ShieldLogo(size: 80),
                const SizedBox(height: 12),
                const BrandText(size: 28),
                const SizedBox(height: 30),
                const Text('Sign In',
                    style:
                    TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('Welcome back! Please sign in to continue.',
                    style: TextStyle(color: dim(context))),
                const SizedBox(height: 20),
                AppField(_email, 'Email', Icons.email_outlined,
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Enter a valid email'
                        : null),
                AppField(_pass, 'Password', Icons.lock_outline,
                    password: true,
                    validator: (v) =>
                    (v == null || v.isEmpty) ? 'Enter your password' : null),
                const SizedBox(height: 8),
                PrimaryButton('Sign In', _submit),
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text("Don't have an account?",
                      style: TextStyle(color: dim(context))),
                  TextButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const SignUpScreen())),
                      child: const Text('Sign Up')),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- 3. Sign Up ----------
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});
  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final err = await Auth.signUp(_name.text, _email.text, _pass.text);
    if (!mounted) return;
    if (err != null) {
      snack(context, err);
    } else {
      goAfterAuth(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign Up')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(children: [
              const ShieldLogo(size: 70),
              const SizedBox(height: 24),
              AppField(_name, 'Full Name', Icons.person_outline,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter your name'
                      : null),
              AppField(_email, 'Email', Icons.email_outlined,
                  validator: (v) => (v == null || !v.contains('@'))
                      ? 'Enter a valid email'
                      : null),
              AppField(_pass, 'Password', Icons.lock_outline,
                  password: true,
                  validator: (v) => (v == null || v.length < 6)
                      ? 'At least 6 characters'
                      : null),
              AppField(_pass2, 'Confirm Password', Icons.lock_outline,
                  password: true,
                  validator: (v) =>
                  v != _pass.text ? 'Passwords do not match' : null),
              const SizedBox(height: 8),
              PrimaryButton('Create Account', _submit),
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Already have an account? Sign In')),
            ]),
          ),
        ),
      ),
    );
  }
}

// ---------- 4. Onboarding (after login) ----------
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _page = 0;
  final _data = const [
    [Icons.compare, 'Verify with AI',
      'Detect forged signatures using advanced AI technology.'],
    [Icons.search, 'Detect Forgery',
      'Compare genuine and questioned signatures to identify possible forgery.'],
    [Icons.analytics, 'Get Detailed Results',
      'View prediction, confidence score and Grad-CAM heatmap.'],
  ];

  void _finish() {
    Auth.p.setBool('seenOnboarding', true);
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: _finish, child: const Text('Skip'))),
          Expanded(
            child: PageView.builder(
              controller: _pc,
              itemCount: 3,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(_data[i][0] as IconData, size: 120, color: kBlue),
                      const SizedBox(height: 30),
                      Text(_data[i][1] as String,
                          style: const TextStyle(
                              fontSize: 26, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      Text(_data[i][2] as String,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: dim(context), fontSize: 15)),
                    ]),
              ),
            ),
          ),
          Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                  3,
                      (i) => Container(
                    margin: const EdgeInsets.all(4),
                    width: i == _page ? 18 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                        color: i == _page ? kBlue : Colors.grey,
                        borderRadius: BorderRadius.circular(4)),
                  ))),
          Padding(
            padding: const EdgeInsets.all(24),
            child: PrimaryButton(_page == 2 ? 'Get Started' : 'Next', () {
              if (_page == 2) {
                _finish();
              } else {
                _pc.nextPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut);
              }
            }),
          ),
        ]),
      ),
    );
  }
}

// ---------- 5. Home ----------
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _go(BuildContext c, Widget w) =>
      Navigator.push(c, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const Icon(Icons.menu),
        actions: [
          IconButton(
              icon: const Icon(Icons.notifications_none),
              onPressed: () => _go(context, const NotificationsScreen()))
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Hi, ${Auth.name}',
            style: TextStyle(color: dim(context), fontSize: 15)),
        const Text('Main Dashboard',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        InkWell(
          onTap: () => _go(context, const UploadScreen()),
          child: Container(
            height: 56,
            decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF0D9488), Color(0xFF14B8A6)]),
                borderRadius: BorderRadius.circular(14)),
            child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.upload, color: Colors.white),
                  SizedBox(width: 8),
                  Text('Upload Signatures',
                      style: TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontWeight: FontWeight.w600)),
                ]),
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          _tile(context, Icons.info_outline, const AboutScreen()),
          _tile(context, Icons.history, const HistoryScreen()),
          _tile(context, Icons.settings, const SettingsScreen()),
        ]),
        const SizedBox(height: 20),
        Text('Recent Activity',
            style: TextStyle(color: dim(context), fontSize: 15)),
        const SizedBox(height: 8),
        _recent(context, Icons.person, 'Upload Signatures',
                () => _go(context, const UploadScreen())),
        _recent(context, Icons.history, 'View History',
                () => _go(context, const HistoryScreen())),
        _recent(context, Icons.help_outline, 'Help & FAQ',
                () => _go(context, const HelpScreen())),
      ]),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: cardOf(context),
        selectedItemColor: kBlue,
        unselectedItemColor: Colors.grey,
        currentIndex: 0,
        onTap: (i) {
          if (i == 1) _go(context, const HistoryScreen());
          if (i == 2) _go(context, const SettingsScreen());
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
          BottomNavigationBarItem(
              icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }

  Widget _tile(BuildContext c, IconData i, Widget page) => Expanded(
    child: GestureDetector(
      onTap: () => _go(c, page),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        height: 64,
        decoration: BoxDecoration(
            color: cardOf(c), borderRadius: BorderRadius.circular(14)),
        child: Icon(i, color: dim(c)),
      ),
    ),
  );

  Widget _recent(BuildContext c, IconData i, String t, VoidCallback onTap) =>
      Card(
        color: cardOf(c),
        child: ListTile(
            leading: Icon(i, color: kBlue),
            title: Text(t),
            trailing: const Icon(Icons.chevron_right),
            onTap: onTap),
      );
}

// ---------- 6. Upload ----------
class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});
  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  bool _ref = false, _q = false;

  Widget _box(String title, bool done, Color c, VoidCallback onTap) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
            color: cardOf(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c, width: 2)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Icon(done ? Icons.check_circle : Icons.upload,
              size: 44, color: done ? kGreen : c),
          const SizedBox(height: 8),
          Text(done ? 'Selected' : 'Tap to upload',
              style: TextStyle(color: dim(context))),
        ]),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Signatures')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          // TODO: add image_picker here to select real images
          _box('Reference Signature', _ref, kBlue,
                  () => setState(() => _ref = true)),
          _box('Questioned Signature', _q, kOrange,
                  () => setState(() => _q = true)),
          PrimaryButton('Verify Signature', () {
            if (!_ref || !_q) {
              snack(context, 'Please select both signatures first');
              return;
            }
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ProcessingScreen()));
          }),
        ]),
      ),
    );
  }
}

// ---------- 7. Processing ----------
class ProcessingScreen extends StatefulWidget {
  const ProcessingScreen({super.key});
  @override
  State<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends State<ProcessingScreen> {
  final _steps = const [
    'Processing Signatures',
    'Extracting Features',
    'Running AI Model',
    'Generating Result...'
  ];
  int _done = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 900), (t) {
      if (_done >= _steps.length) {
        t.cancel();
        if (!mounted) return;
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const ResultScreen()));
      } else {
        setState(() => _done++);
      }
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Processing')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
                color: cardOf(context),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: kBlue, width: 2)),
            child: const Center(
                child: Text('AI',
                    style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        color: kBlue))),
          ),
          const SizedBox(height: 40),
          for (int i = 0; i < _steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                SizedBox(
                    width: 20,
                    height: 20,
                    child: i < _done
                        ? const Icon(Icons.check_circle, color: kGreen, size: 20)
                        : (i == _done
                        ? const CircularProgressIndicator(strokeWidth: 2)
                        : const Icon(Icons.circle_outlined,
                        color: Colors.grey, size: 20))),
                const SizedBox(width: 12),
                Text(_steps[i]),
              ]),
            ),
        ]),
      ),
    );
  }
}

// ---------- 8. Result ----------
class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Result')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
                color: cardOf(context),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: kGreen.withValues(alpha: 0.6))),
            child: Column(children: [
              const Icon(Icons.verified, color: kGreen, size: 80),
              const SizedBox(height: 12),
              const Text('Genuine Signature:',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              const Text('98.7%',
                  style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold)),
              Text('Confidence', style: TextStyle(color: dim(context))),
            ]),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
              'View Heatmap',
                  () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const HeatmapScreen()))),
          const SizedBox(height: 12),
          PrimaryButton(
              'Verify Another',
                  () => Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                      (r) => false),
              color: Colors.teal.shade700),
        ]),
      ),
    );
  }
}

// ---------- 9. Heatmap ----------
class HeatmapScreen extends StatefulWidget {
  const HeatmapScreen({super.key});
  @override
  State<HeatmapScreen> createState() => _HeatmapScreenState();
}

class _HeatmapScreenState extends State<HeatmapScreen> {
  bool _heat = true;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Heatmap')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Original')),
              ButtonSegment(value: true, label: Text('Heatmap')),
            ],
            selected: {_heat},
            onSelectionChanged: (s) => setState(() => _heat = s.first),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 220,
              width: double.infinity,
              child: CustomPaint(painter: _HeatPainter(_heat)),
            ),
          ),
          const SizedBox(height: 16),
          Text('Heatmap highlights regions used by the AI model.',
              style: TextStyle(color: dim(context))),
        ]),
      ),
    );
  }
}

class _HeatPainter extends CustomPainter {
  final bool heat;
  _HeatPainter(this.heat);
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s,
        Paint()..color = heat ? const Color(0xFF1B3A8C) : Colors.white);
    if (heat) {
      void blob(double x, double y, double r, Color col) {
        final o = Offset(s.width * x, s.height * y);
        c.drawCircle(
            o,
            r,
            Paint()
              ..shader = RadialGradient(
                  colors: [col, col.withValues(alpha: 0)])
                  .createShader(Rect.fromCircle(center: o, radius: r)));
      }

      blob(0.3, 0.5, 70, Colors.cyan);
      blob(0.5, 0.45, 80, Colors.yellow);
      blob(0.65, 0.55, 60, Colors.red);
    }
    final p = Paint()
      ..color = heat ? Colors.black87 : Colors.indigo
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(s.width * 0.1, s.height * 0.65)
      ..cubicTo(s.width * 0.2, s.height * 0.1, s.width * 0.35, s.height * 0.9,
          s.width * 0.45, s.height * 0.4)
      ..cubicTo(s.width * 0.55, s.height * 0.8, s.width * 0.7, s.height * 0.2,
          s.width * 0.9, s.height * 0.6);
    c.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _HeatPainter old) => old.heat != heat;
}

// ---------- 10. History ----------
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final List<List<dynamic>> _items = [
    [true, 'Genuine', 'Nov 1, 2026 - 10:35 AM'],
    [true, 'Genuine', 'Nov 1, 2026 - 10:34 AM'],
    [false, 'Forged', 'Nov 1, 2026 - 11:29 AM'],
    [false, 'Forged', 'Nov 1, 2026 - 11:29 AM'],
    [true, 'Genuine', 'Nov 1, 2026 - 09:12 AM'],
  ];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('History'), actions: [
        IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => setState(() => _items.clear()))
      ]),
      body: _items.isEmpty
          ? const Center(child: Text('No history yet'))
          : ListView(
          padding: const EdgeInsets.all(16),
          children: _items.map((e) {
            final ok = e[0] as bool;
            final col = ok ? kGreen : kOrange;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: cardOf(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: col)),
              child: Row(children: [
                Icon(ok ? Icons.check : Icons.close, color: col),
                const SizedBox(width: 12),
                Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e[1],
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(e[2],
                          style:
                          TextStyle(color: dim(context), fontSize: 12)),
                    ]),
              ]),
            );
          }).toList()),
    );
  }
}

// ---------- 11. About ----------
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        const Center(child: ShieldLogo(size: 80)),
        const SizedBox(height: 16),
        Text(
            'An advanced AI powered application for handwritten signature verification using Deep Learning.',
            style: TextStyle(color: dim(context), fontSize: 15)),
        const SizedBox(height: 20),
        const Text('AI Capabilities',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        for (final t in [
          'Signature Verification',
          'Grad-CAM Heatmap',
          'Confidence Score',
          'Secure & Reliable'
        ])
          ListTile(
              dense: true,
              leading: const Icon(Icons.check_circle, color: kBlue, size: 20),
              title: Text(t)),
      ]),
    );
  }
}

// ---------- 12. Settings ----------
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final dark = themeNotifier.value == ThemeMode.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(children: [
        ListTile(
          leading: const CircleAvatar(
              backgroundColor: kBlue,
              child: Icon(Icons.person, color: Colors.white)),
          title: Text(Auth.name),
          subtitle: Text(Auth.email),
        ),
        const Divider(),
        SwitchListTile(
            title: const Text('Dark Mode'),
            value: dark,
            onChanged: (v) {
              themeNotifier.value = v ? ThemeMode.dark : ThemeMode.light;
              Auth.p.setBool('dark', v);
              setState(() {});
            }),
        SwitchListTile(
            title: const Text('Large Font Size'),
            value: largeFontNotifier.value,
            onChanged: (v) {
              largeFontNotifier.value = v;
              Auth.p.setBool('large', v);
              setState(() {});
            }),
        const Divider(),
        ListTile(
            leading: const Icon(Icons.help_outline),
            title: const Text('Help'),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const HelpScreen()))),
        ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About'),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AboutScreen()))),
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.redAccent),
          title:
          const Text('Logout', style: TextStyle(color: Colors.redAccent)),
          onTap: () async {
            await Auth.logout();
            if (!context.mounted) return;
            Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (r) => false);
          },
        ),
      ]),
    );
  }
}

// ---------- 13. Help ----------
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final faqs = {
      'How to upload a signature?':
      'Tap Upload Signatures on the Home screen and select the reference and questioned signatures.',
      'What is a Reference Signature?':
      'The original genuine signature that the questioned signature is compared against.',
      'What does Genuine mean?':
      'According to the AI, the signature matches the reference signature.',
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Help')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          decoration: InputDecoration(
              hintText: 'Search FAQ...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: cardOf(context),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none)),
        ),
        const SizedBox(height: 12),
        for (final e in faqs.entries)
          Card(
            color: cardOf(context),
            child: ExpansionTile(
                title: Text(e.key),
                childrenPadding: const EdgeInsets.all(12),
                children: [
                  Text(e.value, style: TextStyle(color: dim(context)))
                ]),
          ),
        const SizedBox(height: 16),
        PrimaryButton('Call / Message Support',
                () => snack(context, 'Support will be available soon')),
      ]),
    );
  }
}

// ---------- 14. Notifications ----------
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final List<List<String>> _n = [
    ['Verification Completed', 'Your signature has been verified.', '1 year ago'],
    ['Forgery Detected', 'The signature was flagged as forged.', '1 day ago'],
    ['Update Available', 'A new version is available.', '3 days ago'],
  ];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: Column(children: [
        Expanded(
          child: ListView(
              padding: const EdgeInsets.all(16),
              children: _n
                  .map((e) => Card(
                color: cardOf(context),
                child: ListTile(
                  leading:
                  const Icon(Icons.warning_amber, color: kOrange),
                  title: Text(e[0]),
                  subtitle: Text('${e[1]}\n${e[2]}'),
                  isThreeLine: true,
                ),
              ))
                  .toList()),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: PrimaryButton('Clear All', () => setState(() => _n.clear()),
              color: Colors.red.shade700),
        ),
      ]),
    );
  }
}