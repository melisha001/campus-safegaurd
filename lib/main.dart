import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const AndroidInitializationSettings initializationSettingsAndroid =
  AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
  );

  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  // போனில் ஏற்கனவே User Data சேமிக்கப்பட்டுள்ளதா என்று சரிபார்க்கிறது
  SharedPreferences prefs = await SharedPreferences.getInstance();
  bool isRegistered = prefs.getBool('isRegistered') ?? false;

  runApp(CampusSafetyApp(isRegistered: isRegistered));
}

class CampusSafetyApp extends StatefulWidget {
  final bool isRegistered;
  const CampusSafetyApp({super.key, required this.isRegistered});

  @override
  State<CampusSafetyApp> createState() => _CampusSafetyAppState();
}

class _CampusSafetyAppState extends State<CampusSafetyApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Campus SOS',
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF4F6F9),
        colorSchemeSeed: Colors.redAccent,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        colorSchemeSeed: Colors.redAccent,
      ),
      // ஏற்கனவே ரெஜிஸ்டர் செய்திருந்தால் நேரடியாக HomeScreen-க்குச் செல்லும்
      home: widget.isRegistered
          ? HomeScreen(onToggleTheme: _toggleTheme, isDarkMode: _themeMode == ThemeMode.dark)
          : AuthScreen(onToggleTheme: _toggleTheme, isDarkMode: _themeMode == ThemeMode.dark),
    );
  }
}

// 1. REGISTER / SETUP SCREEN
class AuthScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final bool isDarkMode;

  const AuthScreen({super.key, required this.onToggleTheme, required this.isDarkMode});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController regNoController = TextEditingController();
  final TextEditingController deptController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  String selectedBloodGroup = 'O+';

  final List<String> bloodGroups = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];

  Future<void> _saveAndProceed() async {
    if (_formKey.currentState!.validate()) {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('userName', nameController.text);
      await prefs.setString('regNo', regNoController.text);
      await prefs.setString('dept', deptController.text);
      await prefs.setString('phone', phoneController.text);
      await prefs.setString('bloodGroup', selectedBloodGroup);
      await prefs.setBool('isRegistered', true);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => HomeScreen(
            onToggleTheme: widget.onToggleTheme,
            isDarkMode: widget.isDarkMode,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Safety - One Time Setup', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.onToggleTheme,
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: Colors.redAccent,
                  child: Icon(Icons.shield_outlined, color: Colors.white, size: 50),
                ),
              ),
              const SizedBox(height: 20),
              const Text('Register Your Profile', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const Text('Enter details once. It will be saved permanently.', style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 25),

              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person), border: OutlineInputBorder()),
                validator: (val) => val!.isEmpty ? 'Please enter your name' : null,
              ),
              const SizedBox(height: 15),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: regNoController,
                      decoration: const InputDecoration(labelText: 'Register No', prefixIcon: Icon(Icons.badge), border: OutlineInputBorder()),
                      validator: (val) => val!.isEmpty ? 'Enter Reg No' : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: deptController,
                      decoration: const InputDecoration(labelText: 'Department', prefixIcon: Icon(Icons.school), border: OutlineInputBorder()),
                      validator: (val) => val!.isEmpty ? 'Enter Dept' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),

              TextFormField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Mobile Number', prefixIcon: Icon(Icons.phone), border: OutlineInputBorder()),
                validator: (val) => val!.isEmpty ? 'Please enter phone number' : null,
              ),
              const SizedBox(height: 15),

              DropdownButtonFormField<String>(
                value: selectedBloodGroup,
                decoration: const InputDecoration(labelText: 'Blood Group', prefixIcon: Icon(Icons.bloodtype, color: Colors.red), border: OutlineInputBorder()),
                items: bloodGroups.map((bg) => DropdownMenuItem(value: bg, child: Text(bg))).toList(),
                onChanged: (val) => setState(() => selectedBloodGroup = val!),
              ),
              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: _saveAndProceed,
                  child: const Text('SAVE & CONTINUE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}

// 2. MAIN DASHBOARD SCREEN
class HomeScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final bool isDarkMode;

  const HomeScreen({
    super.key,
    required this.onToggleTheme,
    required this.isDarkMode,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  final TextEditingController locationController = TextEditingController(text: "Main Building - Room 102");
  String emergencyType = 'General SOS';
  bool isLoadingGPS = false;
  late AnimationController _pulseController;

  // Saved User Profile Data
  String userName = '';
  String regNo = '';
  String dept = '';
  String bloodGroup = '';
  String userPhone = '';

  List<Map<String, String>> emergencyContacts = [
    {'title': 'Campus Security', 'phone': '+919876543210', 'role': 'Security'},
    {'title': 'Campus Medical / Ambulance', 'phone': '+919876543211', 'role': 'Medical'},
    {'title': 'HOD / Faculty Advisor', 'phone': '+919876543212', 'role': 'Faculty'},
  ];

  final List<Map<String, dynamic>> emergencyTypes = [
    {'name': 'Medical', 'icon': Icons.medical_services_rounded, 'color': Colors.green},
    {'name': 'Fire', 'icon': Icons.local_fire_department_rounded, 'color': Colors.orange},
    {'name': 'Harassment / Safety', 'icon': Icons.security_rounded, 'color': Colors.purple},
    {'name': 'General SOS', 'icon': Icons.warning_rounded, 'color': Colors.red},
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);
    _loadUserProfile();
    _requestNotificationPermission();
  }

  // SharedPreferences-லிருந்து சேமிக்கப்பட்ட தகவல்களை லோட் செய்தல்
  Future<void> _loadUserProfile() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      userName = prefs.getString('userName') ?? 'Student';
      regNo = prefs.getString('regNo') ?? 'N/A';
      dept = prefs.getString('dept') ?? 'N/A';
      bloodGroup = prefs.getString('bloodGroup') ?? 'N/A';
      userPhone = prefs.getString('phone') ?? 'N/A';
    });
  }

  void _requestNotificationPermission() {
    flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  Future<void> _showPopUpNotification(String type, String location) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'sos_channel_id',
      'Emergency Alerts',
      channelDescription: 'High priority SOS alerts',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
      color: Colors.red,
      playSound: true,
    );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);

    await flutterLocalNotificationsPlugin.show(
      0,
      '🚨 EMERGENCY SOS ALERT DISPATCHED',
      'Type: $type | Location: $location',
      platformChannelSpecifics,
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    locationController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentGPSLocation() async {
    setState(() => isLoadingGPS = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
        setState(() {
          locationController.text = "GPS: Lat ${position.latitude.toStringAsFixed(4)}, Long ${position.longitude.toStringAsFixed(4)}";
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Location Permission Denied')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error getting GPS: $e')));
    } finally {
      setState(() => isLoadingGPS = false);
    }
  }

  Future<void> _makeCall(String phoneNumber) async {
    final Uri url = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  Future<void> _sendEmergencySMS(String phoneNumber, String message) async {
    final Uri url = Uri(scheme: 'sms', path: phoneNumber, queryParameters: {'body': message});
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  // PROFILE EDIT DIALOG FUNCTION
  void _showEditProfileDialog() {
    TextEditingController nameCtrl = TextEditingController(text: userName);
    TextEditingController regCtrl = TextEditingController(text: regNo);
    TextEditingController deptCtrl = TextEditingController(text: dept);
    TextEditingController phoneCtrl = TextEditingController(text: userPhone);
    String tempBloodGroup = bloodGroup;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Student Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
              TextField(controller: regCtrl, decoration: const InputDecoration(labelText: 'Reg No')),
              TextField(controller: deptCtrl, decoration: const InputDecoration(labelText: 'Department')),
              TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'].contains(tempBloodGroup) ? tempBloodGroup : 'O+',
                decoration: const InputDecoration(labelText: 'Blood Group'),
                items: ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'].map((bg) => DropdownMenuItem(value: bg, child: Text(bg))).toList(),
                onChanged: (val) => tempBloodGroup = val!,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          ElevatedButton(
            onPressed: () async {
              SharedPreferences prefs = await SharedPreferences.getInstance();
              await prefs.setString('userName', nameCtrl.text);
              await prefs.setString('regNo', regCtrl.text);
              await prefs.setString('dept', deptCtrl.text);
              await prefs.setString('phone', phoneCtrl.text);
              await prefs.setString('bloodGroup', tempBloodGroup);

              _loadUserProfile(); // UI Refresh
              if (!mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile Updated Successfully!')));
            },
            child: const Text('SAVE'),
          ),
        ],
      ),
    );
  }

  // ADD / EDIT CONTACT DIALOG
  void _showContactDialog({int? index}) {
    final isEditing = index != null;
    TextEditingController nameCtrl = TextEditingController(text: isEditing ? emergencyContacts[index]['title'] : '');
    TextEditingController phoneCtrl = TextEditingController(text: isEditing ? emergencyContacts[index]['phone'] : '');
    TextEditingController roleCtrl = TextEditingController(text: isEditing ? emergencyContacts[index]['role'] : 'Faculty');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEditing ? 'Edit Contact' : 'Add New Faculty / Helpline'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name / Title')),
            TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone Number')),
            TextField(controller: roleCtrl, decoration: const InputDecoration(labelText: 'Role')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.isNotEmpty && phoneCtrl.text.isNotEmpty) {
                setState(() {
                  if (isEditing) {
                    emergencyContacts[index] = {'title': nameCtrl.text, 'phone': phoneCtrl.text, 'role': roleCtrl.text};
                  } else {
                    emergencyContacts.add({'title': nameCtrl.text, 'phone': phoneCtrl.text, 'role': roleCtrl.text});
                  }
                });
                Navigator.pop(context);
              }
            },
            child: Text(isEditing ? 'UPDATE' : 'ADD'),
          ),
        ],
      ),
    );
  }

  void _triggerSOS() {
    final String currentLoc = locationController.text.isEmpty ? "Unknown Location" : locationController.text;
    final String firstContactPhone = emergencyContacts.isNotEmpty ? emergencyContacts.first['phone']! : userPhone;
    final String emergencyMsg = "EMERGENCY ALERT! Type: $emergencyType. Student: $userName ($regNo). Location: $currentLoc. Phone: $userPhone";

    _showPopUpNotification(emergencyType, currentLoc);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red, size: 36),
            SizedBox(width: 8),
            Text('SOS DISPATCHED', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('🚨 Type: $emergencyType', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
            const SizedBox(height: 8),
            Text('📍 Location: $currentLoc'),
            Text('👤 Student: $userName ($bloodGroup)'),
            const SizedBox(height: 10),
            const Text('🔔 Pop-up Banner Notification Sent!', style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => _sendEmergencySMS(firstContactPhone, emergencyMsg),
            child: const Text('SEND SMS', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL ALERT', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDarkMode;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus SafeGuard', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User Dynamic Profile Card with EDIT button
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: isDark ? [Colors.blueGrey.shade900, Colors.black] : [const Color(0xFF1E3C72), const Color(0xFF2A5298)]),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const CircleAvatar(radius: 26, backgroundColor: Colors.white24, child: Icon(Icons.person, color: Colors.white, size: 30)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(userName.toUpperCase(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                        Text('$dept | Reg: $regNo', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        Text('Blood: $bloodGroup | Mobile: $userPhone', style: const TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.white),
                    onPressed: _showEditProfileDialog,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Location Input
            const Text('1. Emergency Location', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: locationController,
                    decoration: const InputDecoration(
                      hintText: 'Type Room / Block Name...',
                      prefixIcon: Icon(Icons.edit_location, color: Colors.redAccent),
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12)),
                  onPressed: isLoadingGPS ? null : _getCurrentGPSLocation,
                  icon: isLoadingGPS
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.gps_fixed, color: Colors.white),
                  label: const Text('GPS', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Category Selection
            const Text('2. Select Emergency Category', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: emergencyTypes.map((type) {
                final isSelected = emergencyType == type['name'];
                return GestureDetector(
                  onTap: () => setState(() => emergencyType = type['name']),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? type['color'] as Color : (isDark ? Colors.grey.shade900 : Colors.white),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isSelected ? type['color'] as Color : Colors.grey.shade400),
                    ),
                    child: Column(
                      children: [
                        Icon(type['icon'] as IconData, color: isSelected ? Colors.white : type['color'] as Color, size: 22),
                        const SizedBox(height: 4),
                        Text(type['name'] as String, style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : null)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 25),

            // SOS Pulsing Button
            Center(
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    padding: EdgeInsets.all(12 * _pulseController.value),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.red.withOpacity(0.15 * (1 - _pulseController.value))),
                    child: GestureDetector(
                      onTap: _triggerSOS,
                      child: Container(
                        height: 150,
                        width: 150,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: [Color(0xFFFF416C), Color(0xFFFF4B2B)]),
                          boxShadow: [BoxShadow(color: Colors.redAccent, blurRadius: 20, spreadRadius: 3)],
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.touch_app_rounded, size: 45, color: Colors.white),
                            SizedBox(height: 4),
                            Text('PRESS SOS', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 25),

            // Emergency Contacts Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Emergency Contacts & Faculty', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                TextButton.icon(
                  onPressed: () => _showContactDialog(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Contact', style: TextStyle(fontWeight: FontWeight.bold)),
                )
              ],
            ),
            const SizedBox(height: 8),

            // Contacts List
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: emergencyContacts.length,
              itemBuilder: (context, index) {
                final contact = emergencyContacts[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.red.shade100,
                      child: Icon(
                        contact['role'] == 'Security' ? Icons.shield : (contact['role'] == 'Medical' ? Icons.medical_services : Icons.person),
                        color: Colors.redAccent,
                      ),
                    ),
                    title: Text(contact['title']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    subtitle: Text('${contact['phone']} • ${contact['role']}', style: const TextStyle(fontSize: 12)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, size: 18, color: Colors.blue),
                          onPressed: () => _showContactDialog(index: index),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                          onPressed: () {
                            setState(() {
                              emergencyContacts.removeAt(index);
                            });
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.phone, size: 20, color: Colors.green),
                          onPressed: () => _makeCall(contact['phone']!),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}