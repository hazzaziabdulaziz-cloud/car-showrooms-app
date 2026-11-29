import '../../core/partner_subscription_and_referral.dart';
import '../../core/atomic_order_guard.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/analytics_and_accounting_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/admin_config.dart';
import '../../core/app_core.dart';
import '../../core/iban_validator.dart';
import '../../core/luxury_theme.dart';
import '../../core/password_policy.dart';
import '../../data/showroom_repository.dart';
import '../shared/state_views.dart';
import 'admin_finance_and_analytics_tab.dart';
import 'dispute_and_subscription_manager.dart';
import 'inspection_report_sheet.dart';
import 'towing_handover_sheet.dart';

class PartnersPortalScreen extends StatefulWidget {
  final ShowroomRepository repository;
  const PartnersPortalScreen({super.key, required this.repository});

  @override
  State<PartnersPortalScreen> createState() => _PartnersPortalScreenState();
}

class _PartnersPortalScreenState extends State<PartnersPortalScreen> {
  final _picker = ImagePicker();
  final _authKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLoginMode = true;
  bool _authLoading = false;
  String _signupPartnerType = 'showroom';
  String? _selectedGateway;

  int _roleTab = 0;
  String _ordersFilter = 'all';
  String _inspFilter = 'all';
  String _towFilter = 'all';
  String? _adminSelectedShowroomId;

  final _showroomKey = GlobalKey<FormState>();
  final _srNameCtrl = TextEditingController();
  final _srCrCtrl = TextEditingController();
  final _srAddressCtrl = TextEditingController();
  final _srPhoneCtrl = TextEditingController();
  final _srCustomHubCtrl = TextEditingController();
  final _srBankCtrl = TextEditingController(text: 'مصرف الراجحي');
  final _srIbanCtrl = TextEditingController();
  final _srReferralCtrl = TextEditingController();
  String _srRegionId = 'riyadh';
  String _srHub = 'معارض القادسية';
  int _locationMode = 0;
  bool _savingShowroom = false;
  String _srIbanCertUrl = '';
  bool _uploadingIbanCert = false;

  final _carKey = GlobalKey<FormState>();
  final _makeCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _yearCtrl = TextEditingController(text: '2026');
  final _priceCtrl = TextEditingController();
  final _mileageCtrl = TextEditingController(text: '0');
  final _bodyCtrl = TextEditingController(text: 'بودي وكالة بالكامل');
  String _carCondition = 'new';
  String _carSpec = 'saudi';
  bool _savingCar = false;
  final List<String> _carImageUrls = [];
  bool _uploadingCarPhoto = false;

  final _towKey = GlobalKey<FormState>();
  final _towNameCtrl = TextEditingController();
  final _towPhoneCtrl = TextEditingController();
  final _towBankCtrl = TextEditingController(text: 'مصرف الراجحي');
  final _towIbanCtrl = TextEditingController();
  String _towType = 'hydraulic';
  String _towRegionId = 'eastern';
  bool _acceptsBackhaul = true;
  bool _savingTow = false;
  final Set<String> _busyDocIds = {};
  String _towCurrentRegion = 'riyadh';
  bool _updatingTowLoc = false;

  final _inspKey = GlobalKey<FormState>();
  final _inspNameCtrl = TextEditingController();
  final _inspPhoneCtrl = TextEditingController();
  final _inspLicenseCtrl = TextEditingController();
  final _inspBankCtrl = TextEditingController(text: 'مصرف الراجحي');
  final _inspIbanCtrl = TextEditingController();
  String _inspRegionId = 'riyadh';
  String _inspSpecialty = 'فحص شامل (كمبيوتر + بودي + شاصي)';
  bool _savingInsp = false;

  static const _saudiBanks = [
    'مصرف الراجحي', 'البنك الأهلي السعودي (SNB)', 'بنك الرياض',
    'مصرف الإنماء', 'بنك البلاد', 'البنك السعودي الأول (SAB)',
    'البنك السعودي الفرنسي (BSF)', 'البنك العربي الوطني (ANB)',
    'بنك الجزيرة', 'البنك السعودي للاستثمار (SAIB)', 'بنك الخليج الدولي (ميم)',
    'بنك STC (stc bank)', 'بنك D360', 'بنك فيجن (Vision Bank)', 'بنك آخر',
  ];

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _srNameCtrl.dispose();
    _srCrCtrl.dispose();
    _srAddressCtrl.dispose();
    _srPhoneCtrl.dispose();
    _srCustomHubCtrl.dispose();
    _srBankCtrl.dispose();
    _srIbanCtrl.dispose();
    _srReferralCtrl.dispose();
    _makeCtrl.dispose();
    _modelCtrl.dispose();
    _yearCtrl.dispose();
    _priceCtrl.dispose();
    _mileageCtrl.dispose();
    _bodyCtrl.dispose();
    _towNameCtrl.dispose();
    _towPhoneCtrl.dispose();
    _towBankCtrl.dispose();
    _towIbanCtrl.dispose();
    _inspNameCtrl.dispose();
    _inspPhoneCtrl.dispose();
    _inspLicenseCtrl.dispose();
    _inspBankCtrl.dispose();
    _inspIbanCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickIbanCertificate() async {
    setState(() => _uploadingIbanCert = true);
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80, maxWidth: 1600);
      if (picked == null) return;
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'partner';
      final bytes = await picked.readAsBytes();
      final ref = FirebaseStorage.instance.ref().child('showroom_docs/$uid/iban_cert_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      final url = await ref.getDownloadURL();
      if (mounted) {
        setState(() => _srIbanCertUrl = url);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(backgroundColor: LuxuryColors.success, content: Text('تم رفع شهادة الآيبان بنجاح ✓')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر رفع الشهادة: $e')));
      }
    } finally {
      if (mounted) setState(() => _uploadingIbanCert = false);
    }
  }

  Future<void> _pickCarPhoto(String showroomId) async {
    if (_carImageUrls.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الحد الأقصى 5 صور لكل سيارة.')));
      return;
    }
    setState(() => _uploadingCarPhoto = true);
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 78, maxWidth: 1600);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final ref = FirebaseStorage.instance.ref().child('cars/$showroomId/${DateTime.now().millisecondsSinceEpoch}.jpg');
      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      final url = await ref.getDownloadURL();
      if (mounted) setState(() => _carImageUrls.add(url));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر رفع الصورة: $e')));
      }
    } finally {
      if (mounted) setState(() => _uploadingCarPhoto = false);
    }
  }

  Future<void> _handleAuth() async {
    if (!_authKey.currentState!.validate()) return;
    setState(() => _authLoading = true);
    try {
      if (_isLoginMode) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
      } else {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
        if (cred.user != null) {
          await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).set({
            'partner_type': _signupPartnerType,
            'created_at': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final msg = e.code == 'user-not-found' || e.code == 'invalid-credential'
          ? 'البريد الإلكتروني أو كلمة المرور غير صحيحة.'
          : e.code == 'email-already-in-use'
              ? 'هذا البريد مسجل مسبقاً. اختر تسجيل الدخول.'
              : 'تعذر إتمام المصادقة: ${e.message ?? e.code}';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _authLoading = false);
    }
  }

  Future<void> _submitShowroom() async {
    if (!_showroomKey.currentState!.validate()) return;
    if (_srIbanCertUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: LuxuryColors.danger, content: Text('يرجى إرفاق صورة شهادة الآيبان من تطبيق البنك أولاً.')),
      );
      return;
    }
    setState(() => _savingShowroom = true);
    try {
      final finalHub = _locationMode == 0 ? _srHub : _srCustomHubCtrl.text.trim();
      await widget.repository.registerShowroom(
        commercialName: _srNameCtrl.text,
        crNumber: _srCrCtrl.text,
        regionId: _srRegionId,
        cityHub: finalHub,
        nationalAddress: _srAddressCtrl.text,
        contactPhone: _srPhoneCtrl.text,
        bankName: _srBankCtrl.text,
        iban: _srIbanCtrl.text,
        ibanCertUrl: _srIbanCertUrl,
      );
      if (!mounted) return;
      _srNameCtrl.clear();
      _srCrCtrl.clear();
      _srAddressCtrl.clear();
      _srPhoneCtrl.clear();
      _srCustomHubCtrl.clear();
      final refCode = _srReferralCtrl.text.trim().toUpperCase();
      if (refCode.isNotEmpty) {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) {
          final latest = await FirebaseFirestore.instance.collection('showrooms').where('owner_uid', isEqualTo: uid).limit(1).get();
          if (latest.docs.isNotEmpty) {
            await latest.docs.first.reference.update({'referral_code': refCode});
          }
        }
      }
      _srIbanCtrl.clear();
      _srReferralCtrl.clear();
      if (!mounted) return;
      setState(() => _srIbanCertUrl = '');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: LuxuryColors.success, content: Text('تم إرسال طلب توثيق المعرض وشهادة الآيبان للمراجعة بنجاح ✓')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(SafeErrorMapper.toUserMessage(e))));
    } finally {
      if (mounted) setState(() => _savingShowroom = false);
    }
  }

  Future<void> _submitCar(ShowroomModel myShowroom) async {
    if (!_carKey.currentState!.validate()) return;
    if (_carImageUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الصور إجبارية: يرجى إضافة صورة واحدة للسيارة على الأقل قبل النشر.'),
          backgroundColor: Color(0xFFB42318),
        ),
      );
      return;
    }
    if (!isAdminEmail(FirebaseAuth.instance.currentUser?.email)) {
      try {
      final srDoc = await FirebaseFirestore.instance.collection('showrooms').doc(myShowroom.id).get();
      final plan = (srDoc.data()?['subscription_plan'] ?? 'free').toString();
      final maxCars = plan == 'pro' ? 999999 : (plan == 'basic' ? 10 : 5);
      final carsSnap = await FirebaseFirestore.instance
          .collection('cars')
          .where('showroom_id', isEqualTo: myShowroom.id)
          .get();
      final activeCount = carsSnap.docs.where((d) => (d.data()['status'] ?? 'available') != 'sold').length;
      if (activeCount >= maxCars) {
        if (!mounted) return;
        final msg = plan == 'basic'
            ? 'وصلت للحد الأقصى للباقة الأساسية (10 سيارات). قم بالترقية للاحترافية (999 ر.س — غير محدود + تثبيت).'
            : 'وصلت للحد الأقصى للباقة المجانية (5 سيارات). قم بالترقية للأساسية (499 ر.س لـ 10 سيارات) أو الاحترافية (999 ر.س غير محدود).';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: const Color(0xFFB42318)));
        return;
      }
    } catch (_) {}
    }
    setState(() => _savingCar = true);
    try {
      final year = int.parse(_yearCtrl.text.trim());
      final price = int.parse(_priceCtrl.text.trim());
      final mileage = _carCondition == 'new' ? 0 : (int.tryParse(_mileageCtrl.text.trim()) ?? 0);
      final photos = List<String>.from(_carImageUrls);
      final newId = await widget.repository.addCarToInventory(
        showroomId: myShowroom.id,
        showroomName: myShowroom.commercialName,
        regionId: myShowroom.regionId,
        cityHub: myShowroom.cityHub,
        make: _makeCtrl.text,
        model: _modelCtrl.text,
        year: year,
        price: price,
        condition: _carCondition,
        mileage: mileage,
        bodyCondition: _bodyCtrl.text,
        specType: _carSpec,
        hasBackhaulTow: false,
        imageUrls: photos,
      );
      final published = CarListingModel(
        id: newId,
        make: _makeCtrl.text.trim(),
        model: _modelCtrl.text.trim(),
        year: year,
        price: price,
        condition: _carCondition,
        mileage: mileage,
        bodyCondition: _bodyCtrl.text.trim(),
        specType: _carSpec,
        regionId: myShowroom.regionId,
        cityHub: myShowroom.cityHub,
        showroomId: myShowroom.id,
        showroomName: myShowroom.commercialName,
        isShowroomVerified: myShowroom.isVerified,
        status: 'available',
        hasBackhaulTow: false,
        imageUrls: photos,
      );
      if (!mounted) return;
      _makeCtrl.clear();
      _modelCtrl.clear();
      _priceCtrl.clear();
      _mileageCtrl.text = '0';
      setState(() => _carImageUrls.clear());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: LuxuryColors.success, content: Text('تم نشر السيارة داخل ${myShowroom.commercialName} بنجاح ✓')),
      );
      showCarQrStickerDialog(context, published);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(SafeErrorMapper.toUserMessage(e))));
    } finally {
      if (mounted) setState(() => _savingCar = false);
    }
  }

  Future<void> _submitTowDriver() async {
    if (!_towKey.currentState!.validate()) return;
    setState(() => _savingTow = true);
    try {
      await widget.repository.registerTowDriver(
        driverName: _towNameCtrl.text,
        phone: _towPhoneCtrl.text,
        truckType: _towType,
        primaryRegionId: _towRegionId,
        acceptsBackhaul: _acceptsBackhaul,
        bankName: _towBankCtrl.text,
        iban: _towIbanCtrl.text,
      );
      if (!mounted) return;
      _towNameCtrl.clear();
      _towPhoneCtrl.clear();
      _towIbanCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: LuxuryColors.success, content: Text('تم تفعيل حساب السطحة وربط الآيبان بنجاح.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(SafeErrorMapper.toUserMessage(e))));
    } finally {
      if (mounted) setState(() => _savingTow = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnap) {
        final user = authSnap.data;
        if (user == null) return _buildAuthView();
        return _buildAuthenticatedPortal(user);
      },
    );
  }

  Widget _buildAuthView() {
    if (_selectedGateway == null) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text(
                'بوابة الشركاء — اختر نوع خدمتك',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: LuxuryColors.navy),
              ),
              const SizedBox(height: 6),
              const Text(
                'لكل خدمة بوابة وتسجيل ولوحة تحكم مستقلة بالكامل.',
                style: TextStyle(fontSize: 13.5, color: LuxuryColors.textSecondary),
              ),
              const SizedBox(height: 20),
              _gatewayCard(
                id: 'showroom',
                icon: Icons.storefront_outlined,
                title: 'صاحب معرض أو وكالة',
                subtitle: 'سجّل معرضك بشهادة الآيبان، أضف سياراتك بالصور وملصق QR، وتابع حجوزات المشترين.',
              ),
              const SizedBox(height: 14),
              _gatewayCard(
                id: 'inspector',
                icon: Icons.fact_check_outlined,
                title: 'فاحص سيارات معتمد',
                subtitle: 'استقبل طلبات الفحص الشامل في منطقتك وارفع التقارير الرسمية المعتمدة.',
              ),
              const SizedBox(height: 14),
              _gatewayCard(
                id: 'tow_driver',
                icon: Icons.local_shipping_outlined,
                title: 'صاحب سطحة',
                subtitle: 'حدّد موقعك الحالي واستقبل رحلات الشحن الموثقة بين المدن والمعارض.',
              ),
            ],
          ),
        ),
      );
    }

    final gwTitle = _selectedGateway == 'showroom'
        ? 'بوابة المعارض والوكالات'
        : (_selectedGateway == 'inspector' ? 'بوابة الفاحصين المعتمدين' : 'بوابة أصحاب السطحات');

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => setState(() => _selectedGateway = null),
                icon: const Icon(Icons.arrow_back, size: 18, color: LuxuryColors.navy),
                label: const Text('تغيير نوع الخدمة', style: TextStyle(color: LuxuryColors.navy, fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(height: 8),
            _luxuryCard(
              child: Form(
                key: _authKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: LuxuryColors.goldSoft, borderRadius: BorderRadius.circular(8)),
                      child: Text(gwTitle, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _isLoginMode ? 'تسجيل الدخول إلى لوحتك' : 'إنشاء حساب جديد واستكمال البيانات',
                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: LuxuryColors.navy),
                    ),

              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () async {
                    final addr = _emailCtrl.text.trim();
                    if (addr.isEmpty || !addr.contains('@')) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('أدخل بريدك الإلكتروني أولاً ثم اضغط نسيت كلمة المرور.')),
                      );
                      return;
                    }
                    try {
                      await FirebaseAuth.instance.sendPasswordResetEmail(email: addr);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم إرسال رابط استعادة كلمة المرور إلى بريدك الإلكتروني.')),
                      );
                    } catch (_) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تعذر إرسال رابط الاستعادة، تأكد من صحة البريد الإلكتروني.')),
                      );
                    }
                  },
                  child: const Text('نسيت كلمة المرور؟', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                ),
              ),
                    const SizedBox(height: 6),
                    const Text(
                      'بعد الدخول ستنتقل مباشرة لاستكمال بيانات خدمتك وإدارة طلباتك.',
                      style: TextStyle(fontSize: 13, color: LuxuryColors.textSecondary),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: luxuryInput('البريد الإلكتروني الرسمي', icon: Icons.email_outlined),
                      validator: (v) => (v == null || !v.contains('@')) ? 'يرجى إدخال بريد إلكتروني صحيح.' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _passCtrl,
                      obscureText: true,
                      decoration: luxuryInput(
                        _isLoginMode ? 'كلمة المرور' : 'كلمة مرور قوية (8+ أحرف، كبير/صغير/رقم/رمز)',
                        icon: Icons.lock_outline,
                      ),
                      validator: (v) => _isLoginMode
                          ? ((v == null || v.isEmpty) ? 'يرجى إدخال كلمة المرور.' : null)
                          : PasswordPolicy.validate(v),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy, foregroundColor: LuxuryColors.gold),
                        onPressed: _authLoading ? null : _handleAuth,
                        child: Text(
                          _authLoading ? 'جاري التحقق...' : (_isLoginMode ? 'دخول إلى لوحتي' : 'إنشاء الحساب واستكمال البيانات'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton(
                        onPressed: () => setState(() => _isLoginMode = !_isLoginMode),
                        child: Text(_isLoginMode ? 'ليس لديك حساب بعد؟ أنشئ حساباً جديداً' : 'لديك حساب بالفعل؟ سجّل الدخول'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gatewayCard({
    required String id,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() {
        _selectedGateway = id;
        _signupPartnerType = id;
        _isLoginMode = false;
      }),
      child: _luxuryCard(
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: LuxuryColors.navy, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: LuxuryColors.gold, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(fontSize: 12.5, color: LuxuryColors.textSecondary, height: 1.45)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16, color: LuxuryColors.gold),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleChooserForLegacyUser(User user) {
    Future<void> pick(String type) async {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'partner_type': type,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _luxuryCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('اختر نوع خدمتك للدخول إلى لوحتك المخصصة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
                  const SizedBox(height: 6),
                  const Text('كل خدمة لها لوحة تحكم مستقلة تماماً عن الخدمات الأخرى.', style: TextStyle(fontSize: 13, color: LuxuryColors.textSecondary)),
                  const SizedBox(height: 18),
                  ListTile(
                    leading: const Icon(Icons.storefront, color: LuxuryColors.gold),
                    title: const Text('لوحة تحكم معرض سيارات', style: TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: const Text('إدارة سيارات المعرض، ملصقات QR، وصندوق الحجوزات'),
                    trailing: FilledButton(style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy, foregroundColor: LuxuryColors.gold), onPressed: () => pick('showroom'), child: const Text('دخول')),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.fact_check_outlined, color: LuxuryColors.gold),
                    title: const Text('لوحة تحكم فاحص سيارات معتمد', style: TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: const Text('استقبال مهام الفحص ورفع التقارير الرسمية (200 ر.س/فحص)'),
                    trailing: FilledButton(style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy, foregroundColor: LuxuryColors.gold), onPressed: () => pick('inspector'), child: const Text('دخول')),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.local_shipping_outlined, color: LuxuryColors.gold),
                    title: const Text('لوحة تحكم كابتن سطحة', style: TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: const Text('تحديث موقعك واستقبال رحلات الشحن وتوثيق الـ 4 صور (80%)'),
                    trailing: FilledButton(style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy, foregroundColor: LuxuryColors.gold), onPressed: () => pick('tow_driver'), child: const Text('دخول')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuthenticatedPortal(User user) {
    final isAdmin = isAdminEmail(user.email);
    if (!isAdmin) {
      return StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final pType = ((snap.data?.data() as Map?)?['partner_type'] ?? '').toString();
          if (pType.isEmpty) return _buildRoleChooserForLegacyUser(user);
          return _buildIsolatedRolePortal(user, pType);
        },
      );
    }
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: LuxuryColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: LuxuryColors.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text('الحساب النشط: ${user.email}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: LuxuryColors.navy)),
                      TextButton.icon(
                        onPressed: () => FirebaseAuth.instance.signOut(),
                    icon: const Icon(Icons.logout, size: 16, color: LuxuryColors.danger),
                        label: const Text('تسجيل الخروج', style: TextStyle(color: LuxuryColors.danger)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: LuxuryColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: LuxuryColors.border),
              ),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _roleButton(0, isAdmin ? 'توثيق وتسجيل المعارض' : 'إدارة معرضي'),
                  if (isAdmin) _roleButton(2, 'إضافة سيارة (لأي معرض)'),
                  if (isAdmin) _roleButton(9, 'مركز النزاعات'),
                  if (isAdmin) _roleButton(10, 'المالية والإحصائيات'),
                  _roleButton(3, 'صندوق الحجوزات'),
                  _roleButton(4, 'الفاحص المعتمد'),
                  _roleButton(1, 'كابتن السطحة'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _buildLiveAlertsBar(),
            if (_roleTab == 0)
              isAdmin
                  ? Column(children: [_buildAdminShowroomsVerificationList(), const SizedBox(height: 18), _buildRegisterShowroomCard()])
                  : StreamBuilder<ShowroomModel?>(
                      stream: widget.repository.watchMyShowroom(user.uid),
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
                          return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
                        }
                        final myShowroom = snap.data;
                        if (myShowroom == null) return _buildRegisterShowroomCard();
                        return _buildMyShowroomDashboard(myShowroom);
                      },
                    )
            else if (_roleTab == 10 && isAdmin)
              const AdminFinanceAndAnalyticsTab()
            else if (_roleTab == 9 && isAdmin)
              const AdminDisputeCenterTab()
            else if (_roleTab == 2 && isAdmin)
              StreamBuilder<List<ShowroomModel>>(
                stream: widget.repository.watchShowrooms(),
                builder: (context, snap) {
                  final list = snap.data ?? const <ShowroomModel>[];
                  if (list.isEmpty) return const Center(child: Text('سجّل معرضاً أولاً من تبويب المعارض.'));
                  if (_adminSelectedShowroomId == null || !list.any((e) => e.id == _adminSelectedShowroomId)) {
                    _adminSelectedShowroomId = list.first.id;
                  }
                  final selected = list.firstWhere((e) => e.id == _adminSelectedShowroomId);
                  return Column(
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _adminSelectedShowroomId,
                        decoration: luxuryInput('اختر أي معرض للتجربة (صلاحية المدير)'),
                        items: list.map((sr) => DropdownMenuItem(value: sr.id, child: Text('${sr.commercialName} (${findRegion(sr.regionId).nameAr})'))).toList(),
                        onChanged: (v) => setState(() => _adminSelectedShowroomId = v),
                      ),
                      const SizedBox(height: 16),
                      _buildMyShowroomDashboard(selected),
                    ],
                  );
                },
              )
            else if (_roleTab == 3)
              _buildOrdersInbox(isAdmin)
            else if (_roleTab == 4)
              _buildInspectorSection(isAdmin)
            else
              Column(children: [_buildTowLocationSwitchCard(), const SizedBox(height: 14), _buildTowTasksList(), const SizedBox(height: 18), _buildRegisterTowCard()]),
          ],
        ),
      ),
    );
  }

  Widget _buildIsolatedRolePortal(User user, String pType) {
    final title = pType == 'showroom'
        ? 'لوحة تحكم المعرض / الوكالة'
        : (pType == 'inspector' ? 'لوحة تحكم الفاحص المعتمد' : 'لوحة تحكم كابتن السطحة');
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(color: LuxuryColors.navy, borderRadius: BorderRadius.circular(14)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: LuxuryColors.gold)),
                      Text(user.email ?? '', style: const TextStyle(fontSize: 12, color: Colors.white70)),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: () => FirebaseAuth.instance.signOut(),
                    icon: const Icon(Icons.logout, size: 16, color: Colors.white),
                    label: const Text('خروج', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (pType == 'showroom') ...[
              Wrap(
                spacing: 8,
                children: [
                  _roleButton(0, 'إدارة معرضي والمخزون'),
                  _roleButton(3, 'صندوق حجوزات طارة'),
                ],
              ),
              const SizedBox(height: 16),
              if (_roleTab == 3)
                _buildOrdersInbox(false)
              else
                StreamBuilder<ShowroomModel?>(
                  stream: widget.repository.watchMyShowroom(user.uid),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
                      return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
                    }
                    final myShowroom = snap.data;
                    return myShowroom == null ? _buildRegisterShowroomCard() : _buildMyShowroomDashboard(myShowroom);
                  },
                ),
            ] else if (pType == 'inspector') ...[
              _buildInspectorSection(false),
            ] else ...[
              _buildTowLocationSwitchCard(),
              const SizedBox(height: 14),
              _buildTowTasksList(),
              const SizedBox(height: 18),
              _buildRegisterTowCard(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _roleButton(int index, String label) {
    final isSelected = _roleTab == index;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() => _roleTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
        decoration: BoxDecoration(
          color: isSelected ? LuxuryColors.navy : LuxuryColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isSelected ? LuxuryColors.gold : LuxuryColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: isSelected ? LuxuryColors.gold : LuxuryColors.navy,
          ),
        ),
      ),
    );
  }

  Widget _buildAdminShowroomsVerificationList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('showrooms').orderBy('created_at', descending: true).limit(30).snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? const [];
        return _luxuryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('لوحة المدير: مراجعة وتوثيق المعارض وشهادات الآيبان', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
              const SizedBox(height: 4),
              const Text('طابق اسم المنشأة في السجل التجاري مع شهادة الآيبان البنكية ثم اضغط اعتماد.', style: TextStyle(fontSize: 12.5, color: LuxuryColors.textSecondary)),
              const Divider(height: 20),
              if (docs.isEmpty)
                const Text('لا توجد معارض مسجلة حالياً.', style: TextStyle(color: LuxuryColors.textSecondary))
              else
                ...docs.map((doc) {
                  final d = (doc.data() as Map?) ?? {};
                  final verified = d['is_verified'] == true;
                  final certUrl = (d['iban_cert_url'] ?? '').toString();
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: LuxuryColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: verified ? LuxuryColors.success.withValues(alpha: 0.4) : LuxuryColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text('${d['commercial_name'] ?? ''} · سجل: ${d['cr_number'] ?? '-'}', style: const TextStyle(fontWeight: FontWeight.w800, color: LuxuryColors.navy))),
                            if (verified)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: LuxuryColors.successBg, borderRadius: BorderRadius.circular(8)),
                                child: const Text('موثق ✓', style: TextStyle(color: LuxuryColors.success, fontWeight: FontWeight.w800, fontSize: 12)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('البنك: ${d['bank_name'] ?? '-'} · الآيبان: ${d['iban'] ?? '-'}', style: const TextStyle(fontSize: 12, color: LuxuryColors.textSecondary)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (certUrl.isNotEmpty)
                              OutlinedButton.icon(
                                icon: const Icon(Icons.receipt_long_outlined, size: 16),
                                label: const Text('عرض شهادة الآيبان'),
                                onPressed: () => showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text('شهادة الآيبان · ${d['commercial_name']}'),
                                    content: Image.network(certUrl, fit: BoxFit.contain),
                                    actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق'))],
                                  ),
                                ),
                              ),
                            if (!verified)
                              FilledButton(
                                style: FilledButton.styleFrom(backgroundColor: LuxuryColors.gold, foregroundColor: LuxuryColors.navy),
                                onPressed: _busyDocIds.contains(doc.id)
                                    ? null
                                    : () => _runSafeDocAction(doc.id, () => doc.reference.update({'is_verified': true, 'status': 'verified'})),
                                child: const Text('اعتماد وتوثيق المعرض ✓', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRegisterShowroomCard() {
    return _luxuryCard(
      child: Form(
        key: _showroomKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('الخطوة 1: تسجيل وتوثيق معرضك أو وكالتك', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
            const SizedBox(height: 4),
            const Text('أرفق شهادة الآيبان من تطبيق بنكك لمطابقتها مع السجل التجاري وتفعيل شارة التوثيق مجاناً.', style: TextStyle(fontSize: 13, color: LuxuryColors.textSecondary)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _srNameCtrl,
                    decoration: luxuryInput('الاسم التجاري للمعرض أو الوكالة'),
                    validator: (v) => SecurityGuard.validateRequiredText(v, 'اسم المعرض'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _srCrCtrl,
                    keyboardType: TextInputType.number,
                    decoration: luxuryInput('السجل التجاري أو الرقم الموحد (700)'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? null : SecurityGuard.validateCrNumber(v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _srRegionId,
                    decoration: luxuryInput('المنطقة'),
                    items: kSaudiRegions.map((r) => DropdownMenuItem(value: r.id, child: Text(r.nameAr))).toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _srRegionId = v;
                          _srHub = findRegion(v).defaultHub;
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _srAddressCtrl,
                    decoration: luxuryInput('العنوان الوطني المختصر'),
                    validator: (v) => SecurityGuard.validateRequiredText(v, 'رابط خرائط قوقل', min: 6, max: 300),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _modeChip(0, 'اختيار من التجمعات')),
                const SizedBox(width: 8),
                Expanded(child: _modeChip(1, 'إدخال المدينة/الحي يدوياً')),
              ],
            ),
            const SizedBox(height: 12),
            if (_locationMode == 0)
              DropdownButtonFormField<String>(
                key: ValueKey(_srRegionId),
                initialValue: _srHub,
                decoration: luxuryInput('التجمع / المدينة المحددة'),
                items: findRegion(_srRegionId).hubs.map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _srHub = v);
                },
              )
            else
              TextFormField(
                controller: _srCustomHubCtrl,
                decoration: luxuryInput('اكتب المدينة أو الحي'),
                validator: (v) => SecurityGuard.validateRequiredText(v, 'المدينة أو الحي'),
              ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _srPhoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: luxuryInput('رقم الجوال الرسمي للمعرض'),
              validator: (v) => SecurityGuard.validateRequiredText(v, 'رقم الجوال', min: 9, max: 15),
            ),
            const Divider(height: 28),
            const Text('الحساب البنكي الرسمي وشهادة الآيبان (باسم المعرض)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _bankDropdown(_srBankCtrl, 'اسم البنك')),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _srIbanCtrl,
                    decoration: luxuryInput('رقم الآيبان الرسمي (SA + 22 رقماً)'),
                    validator: IbanValidator.validateSaudiIban,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: _srIbanCertUrl.isNotEmpty ? LuxuryColors.success : LuxuryColors.navy,
                side: BorderSide(color: _srIbanCertUrl.isNotEmpty ? LuxuryColors.success : LuxuryColors.gold),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              onPressed: _uploadingIbanCert ? null : _pickIbanCertificate,
              icon: Icon(_srIbanCertUrl.isNotEmpty ? Icons.check_circle : Icons.upload_file_outlined),
              label: Text(
                _uploadingIbanCert
                    ? 'جاري رفع شهادة الآيبان...'
                    : (_srIbanCertUrl.isNotEmpty ? 'تم إرفاق شهادة الآيبان ✓ (اضغط للاستبدال)' : 'إرفاق صورة شهادة الآيبان من تطبيق البنك (إلزامي)'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 18),
          TextFormField(
            controller: _srReferralCtrl,
            decoration: luxuryInput('كود الإحالة / الدعوة (اختياري)', icon: Icons.card_giftcard_outlined, hint: 'كود المعرض أو الفاحص أو الكابتن (مكافأة 20 ر.س بعد 5 سيارات)'),
          ),
          const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy, foregroundColor: LuxuryColors.gold),
                onPressed: _savingShowroom ? null : _submitShowroom,
                child: Text(_savingShowroom ? 'جاري الإرسال...' : 'إرسال طلب التوثيق والانتقال لإضافة السيارات', style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMyShowroomDashboard(ShowroomModel myShowroom) {
    return Column(
      children: [
        _luxuryCard(
          child: Form(
            key: _carKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(myShowroom.commercialName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
                        Text('${findRegion(myShowroom.regionId).nameAr} · ${myShowroom.cityHub}', style: const TextStyle(fontSize: 13, color: LuxuryColors.textSecondary)),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: myShowroom.isVerified ? LuxuryColors.successBg : LuxuryColors.goldSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        myShowroom.isVerified ? 'معرض موثق ✓' : 'قيد مراجعة التوثيق',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: myShowroom.isVerified ? LuxuryColors.success : LuxuryColors.navy),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                const Text('إضافة سيارة جديدة إلى صالة معرضك', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _makeCtrl,
                        decoration: luxuryInput('الشركة (مثلاً: تويوتا)'),
                        validator: (v) => SecurityGuard.validateRequiredText(v, 'الشركة'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _modelCtrl,
                        decoration: luxuryInput('الطراز (مثلاً: لاندكروزر GXR)'),
                        validator: (v) => SecurityGuard.validateRequiredText(v, 'الطراز'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _yearCtrl,
                        keyboardType: TextInputType.number,
                        decoration: luxuryInput('سنة الصنع'),
                        validator: SecurityGuard.validateYear,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: luxuryInput('السعر (ر.س)'),
                        validator: (v) => SecurityGuard.validatePositiveInt(v, 'السعر', min: 5000),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _carCondition,
                        decoration: luxuryInput('الحالة'),
                        items: const [
                          DropdownMenuItem(value: 'new', child: Text('جديدة (أصفار)')),
                          DropdownMenuItem(value: 'used', child: Text('مستعملة')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _carCondition = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _carSpec,
                        decoration: luxuryInput('الوارد'),
                        items: const [
                          DropdownMenuItem(value: 'saudi', child: Text('وارد سعودي')),
                          DropdownMenuItem(value: 'gulf', child: Text('وارد خليجي')),
                          DropdownMenuItem(value: 'us', child: Text('وارد أمريكي')),
                          DropdownMenuItem(value: 'korean', child: Text('وارد كوري')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _carSpec = v);
                        },
                      ),
                    ),
                  ],
                ),
                if (_carCondition == 'used') ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _mileageCtrl,
                    keyboardType: TextInputType.number,
                    decoration: luxuryInput('الممشى الفعلي (كم)', icon: Icons.speed),
                    validator: (v) => SecurityGuard.validatePositiveInt(v, 'الممشى', min: 1, max: 1000000),
                  ),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  controller: _bodyCtrl,
                  decoration: luxuryInput('حالة البودي المعلنة'),
                  validator: (v) => SecurityGuard.validateRequiredText(v, 'حالة البودي'),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: LuxuryColors.navy, side: const BorderSide(color: LuxuryColors.gold)),
                      onPressed: _uploadingCarPhoto ? null : () => _pickCarPhoto(myShowroom.id),
                      icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                      label: Text(_uploadingCarPhoto ? 'جاري الرفع...' : 'إضافة صور السيارة · إجباري (${_carImageUrls.length}/5)', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                if (_carImageUrls.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 74,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _carImageUrls.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) => Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(_carImageUrls[idx], width: 96, height: 74, fit: BoxFit.cover),
                          ),
                          Positioned(
                            top: 2,
                            left: 2,
                            child: InkWell(
                              onTap: () => setState(() => _carImageUrls.removeAt(idx)),
                              child: const CircleAvatar(radius: 10, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 12, color: Colors.white)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy, foregroundColor: LuxuryColors.gold),
                    onPressed: _savingCar ? null : () => _submitCar(myShowroom),
                    child: Text(_savingCar ? 'جاري النشر...' : 'نشر السيارة في معرضي وتوليد ملصق QR', style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        _buildShowroomInventoryManager(myShowroom),
      ],
    );
  }

  Widget _buildShowroomInventoryManager(ShowroomModel myShowroom) {
    return StreamBuilder<List<CarListingModel>>(
      stream: widget.repository.watchCars(limit: 100),
      builder: (context, snap) {
        final myCars = (snap.data ?? const <CarListingModel>[])
            .where((c) => c.showroomId == myShowroom.id || c.showroomName == myShowroom.commercialName)
            .toList();
        return _luxuryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('إدارة مخزون ${myShowroom.commercialName} (${myCars.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
              const Divider(height: 20),
              if (myCars.isEmpty)
                const Text('لا توجد سيارات مضافة لهذا المعرض حالياً.', style: TextStyle(color: LuxuryColors.textSecondary))
              else
                ...myCars.map((car) {
                  final isSold = car.status == 'sold';
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: LuxuryColors.background, borderRadius: BorderRadius.circular(10)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${car.title} · ${Formatters.sar(car.price)}', style: const TextStyle(fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
                              Text(isSold ? 'الحالة: تم البيع (مخفية عن التصفح)' : 'الحالة: متاحة للبيع', style: TextStyle(fontSize: 12, color: isSold ? LuxuryColors.danger : LuxuryColors.success, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'ملصق QR للزجاج',
                          icon: const Icon(Icons.qr_code_2, color: LuxuryColors.navy),
                          onPressed: () => showCarQrStickerDialog(context, car),
                        ),
                        TextButton(
                          onPressed: () => widget.repository.updateCarStatus(car.id, isSold ? 'available' : 'sold'),
                          child: Text(isSold ? 'إعادة للإتاحة' : 'تحديد كمباعة', style: TextStyle(color: isSold ? LuxuryColors.success : LuxuryColors.navy, fontWeight: FontWeight.w800)),
                        ),
                        IconButton(
                          tooltip: 'حذف السيارة',
                          icon: const Icon(Icons.delete_outline, color: LuxuryColors.danger),
                          onPressed: () => widget.repository.deleteCar(car.id),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  Widget _modeChip(int mode, String label) {
    final isSelected = _locationMode == mode;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(() => _locationMode = mode),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? LuxuryColors.navy : LuxuryColors.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? LuxuryColors.gold : LuxuryColors.border),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isSelected ? LuxuryColors.gold : LuxuryColors.navy),
        ),
      ),
    );
  }

  Widget _luxuryCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: LuxuryColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LuxuryColors.border),
        boxShadow: [BoxShadow(color: LuxuryColors.navy.withValues(alpha: 0.04), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: child,
    );
  }

  Future<void> _openSubscriptionDialog() async {
    int selectedPlan = 499;
    final couponCtrl = TextEditingController();
    double discount = 0;
    String? appliedCode;
    String? msg;
    bool valid = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final finalPrice = (selectedPlan - discount).clamp(0, selectedPlan.toDouble());
          return AlertDialog(
            title: const Text('تفعيل / تجديد اشتراك المعرض'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChoiceChip(
                    label: const Text('الباقة الأساسية — 499 ر.س / شهرياً (حتى 25 سيارة)'),
                    selected: selectedPlan == 499,
                    onSelected: (_) => setS(() { selectedPlan = 499; discount = 0; appliedCode = null; msg = null; }),
                  ),
                  const SizedBox(height: 8),
                  ChoiceChip(
                    label: const Text('الباقة الاحترافية — 999 ر.س / شهرياً (غير محدود + تثبيت)'),
                    selected: selectedPlan == 999,
                    onSelected: (_) => setS(() { selectedPlan = 999; discount = 0; appliedCode = null; msg = null; }),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: couponCtrl, decoration: luxuryInput('كود خصم الاشتراك'))),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () async {
                          final res = await AnalyticsAndAccountingService.validateDiscount(
                            code: couponCtrl.text.trim(),
                            subtotal: selectedPlan.toDouble(),
                            scope: 'subscription',
                          );
                          setS(() {
                            valid = res['valid'] == true;
                            msg = (res['message'] ?? '').toString();
                            discount = valid ? (res['discountAmount'] as num).toDouble() : 0;
                            appliedCode = valid ? (res['code'] ?? '').toString() : null;
                          });
                        },
                        child: const Text('تطبيق'),
                      ),
                    ],
                  ),
                  if (msg != null) ...[
                    const SizedBox(height: 6),
                    Text(msg!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: valid ? LuxuryColors.success : LuxuryColors.danger)),
                  ],
                  const SizedBox(height: 10),
                  Text('المطلوب بعد الخصم: ${finalPrice.toStringAsFixed(0)} ر.س', style: const TextStyle(fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy, foregroundColor: LuxuryColors.gold),
                onPressed: () async {
                  final u = FirebaseAuth.instance.currentUser;
                  if (u == null) return;
                  Navigator.pop(ctx);
                  await AnalyticsAndAccountingService.issueInvoiceAndRecordLedger(
                    orderId: 'SUB-${DateTime.now().millisecondsSinceEpoch}',
                    customerName: u.email ?? 'معرض',
                    customerUid: u.uid,
                    serviceType: 'subscription',
                    subtotal: selectedPlan.toDouble(),
                    discountAmount: discount,
                    discountCode: appliedCode,
                    notes: selectedPlan == 999 ? 'اشتراك الباقة الاحترافية' : 'اشتراك الباقة الأساسية',
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(backgroundColor: LuxuryColors.success, content: Text('تم تفعيل الباقة وإصدار فاتورة الاشتراك بنجاح ✓')),
                    );
                  }
                },
                child: const Text('اعتماد الاشتراك'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _cancelOrderAfterAccept(DocumentReference ref, Map d) async {
    String reason = 'اعتذار من المعرض / عدم توفر السيارة (استرداد العربون 100%)';
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('إلغاء الحجز بعد القبول'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: reason,
                isExpanded: true,
                decoration: luxuryInput('سبب الإلغاء'),
                items: const [
                  DropdownMenuItem(value: 'اعتذار من المعرض / عدم توفر السيارة (استرداد العربون 100%)', child: Text('اعتذار من المعرض (استرداد العربون 100%)')),
                  DropdownMenuItem(value: 'رفض التمويل البنكي أو عدم استكمال الإجراءات', child: Text('رفض التمويل البنكي أو عدم استكمال الإجراءات')),
                ],
                onChanged: (v) { if (v != null) setS(() => reason = v); },
              ),
              const SizedBox(height: 10),
              TextField(controller: noteCtrl, decoration: luxuryInput('تفاصيل إضافية (اختياري)')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('تراجع')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: LuxuryColors.danger, foregroundColor: Colors.white),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('تأكيد الإلغاء'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final fullReason = noteCtrl.text.trim().isEmpty ? reason : '$reason — ${noteCtrl.text.trim()}';
    final isBuyerBackedOut = reason.contains('تراجع المشتري');
    final isFinancingRejected = reason.contains('رفض التمويل');
    final newStatus = isBuyerBackedOut
        ? 'pending_admin_forfeit_review'
        : (isFinancingRejected ? 'cancelled_financing_rejected' : 'cancelled_after_confirm');
    final refundDecision = isBuyerBackedOut ? 'pending_admin_70_30' : 'refund_buyer_100';

    await ref.update({
      'status': newStatus,
      'refund_decision': refundDecision,
      'cancel_reason': fullReason,
      'cancelled_at': FieldValue.serverTimestamp(),
    });
    final carId = (d['car_id'] ?? '').toString();
    if (carId.isNotEmpty) {
      try {
        await FirebaseFirestore.instance.collection('cars').doc(carId).update({'status': 'available'});
      } catch (_) {}
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: LuxuryColors.danger, content: Text('تم إلغاء الحجز وتوثيق السبب وإعادة السيارة للإتاحة.')),
      );
    }
  }

  String _inboxStatusLabel(String status) {
    switch (status) {
      case 'paid_waiting_showroom':
      case 'pending_showroom':
        return 'بانتظار رد المعرض (ساعتين)';
      case 'confirmed':
        return 'تم تأكيد التوفر ✓';
      case 'path_selected':
        return 'جاري الفحص / الشحن';
      case 'completed':
        return 'مكتمل (تم التسليم)';
      case 'sold_in_showroom_refunded':
        return 'انباعت (استُرجع العربون)';
      case 'cancelled_after_confirm':
        return 'ملغى من المعرض (استرداد 100%)';
      case 'cancelled_financing_rejected':
        return 'رفض تمويل (استرداد 100%)';
      case 'pending_admin_forfeit_review':
        return 'بانتظار اعتماد الإدارة (70% / 30%)';
      case 'cancelled_forfeited_70_30':
        return 'معتمد: 70% معرض · 30% منصة';
      case 'cancelled_refunded_100':
        return 'استرداد 100% للمشتري';
      case 'cancelled_by_buyer':
      case 'cancelled_by_buyer_after_inspection':
        return 'ملغى من المشتري';
      default:
        return status;
    }
  }

  Widget _buildSubscriptionAndPolicyBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LuxuryColors.navy,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: LuxuryColors.gold.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
          
              const Row(
                children: [
                  Icon(Icons.workspace_premium, color: LuxuryColors.gold, size: 20),
                  SizedBox(width: 8),
                  Text('باقة اشتراك المعرض وسياسة الأولوية', style: TextStyle(color: LuxuryColors.gold, fontWeight: FontWeight.w800, fontSize: 14)),
                ],
              ),
                const SizedBox(height: 14),
                const PartnerLaunchPlanBanner(partnerType: 'showroom'),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: LuxuryColors.gold, foregroundColor: LuxuryColors.navy, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6)),
                onPressed: _openSubscriptionDialog,
                child: const Text('تفعيل / كوبون اشتراك', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text('• الباقة الأساسية: 499 ر.س/شهرياً (حتى 25 سيارة) · الاحترافية: 999 ر.س/شهرياً (غير محدود + تثبيت).', style: TextStyle(color: Colors.white, fontSize: 12)),
          const SizedBox(height: 4),
          const Text('• تنبيه مهم: يرجى تحديث مخزون سياراتك أولاً بأول؛ لأن كثرة رفض الطلبات أو التأخر عن مهلة الساعتين يخفض ترتيب ظهور معرضك أمام العملاء.', style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
        ],
      ),
    );
  }

  Future _runSafeDocAction(String docId, Future Function() action) async {
    if (_busyDocIds.contains(docId)) return;
    setState(() => _busyDocIds.add(docId));
    try {
      await action();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر تنفيذ العملية: $e')));
      }
    } finally {
      if (mounted) setState(() => _busyDocIds.remove(docId));
    }
  }

  Widget _buildLiveAlertsBar() {
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection('orders').snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? const [];
        int waitingShowroom = 0;
        int waitingInspector = 0;
        int waitingTow = 0;
        for (final d in docs) {
          final m = d.data();
          if (m['status'] == 'paid_waiting_showroom') waitingShowroom++;
          if (m['inspection_status'] == 'pending_inspector') waitingInspector++;
          if (m['shipping_status'] == 'pending_tow') waitingTow++;
        }
        if (waitingShowroom == 0 && waitingInspector == 0 && waitingTow == 0) {
          return const SizedBox.shrink();
        }
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3F2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: LuxuryColors.danger.withValues(alpha: 0.45)),
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Icon(Icons.notifications_active, color: LuxuryColors.danger, size: 20),
              const Text('تنبيهات فورية:', style: TextStyle(fontWeight: FontWeight.w800, color: LuxuryColors.navy, fontSize: 13)),
              if (waitingShowroom > 0)
                ActionChip(
                  backgroundColor: LuxuryColors.navy,
                  label: Text('حجوزات جديدة ($waitingShowroom)', style: const TextStyle(color: LuxuryColors.gold, fontWeight: FontWeight.w800, fontSize: 12)),
                  onPressed: () => setState(() => _roleTab = 3),
                ),
              if (waitingInspector > 0)
                ActionChip(
                  backgroundColor: LuxuryColors.gold,
                  label: Text('طلبات فحص فوري ($waitingInspector)', style: const TextStyle(color: LuxuryColors.navy, fontWeight: FontWeight.w800, fontSize: 12)),
                  onPressed: () => setState(() => _roleTab = 4),
                ),
              if (waitingTow > 0)
                ActionChip(
                  backgroundColor: LuxuryColors.success,
                  label: Text('طلبات سطحة جديدة ($waitingTow)', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                  onPressed: () => setState(() => _roleTab = 1),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _bankDropdown(TextEditingController ctrl, String label) {
    final current = _saudiBanks.contains(ctrl.text) ? ctrl.text : _saudiBanks.first;
    if (ctrl.text.isEmpty) ctrl.text = current;
    return DropdownButtonFormField<String>(
      initialValue: current,
      isExpanded: true,
      decoration: luxuryInput(label, icon: Icons.account_balance_outlined),
      items: _saudiBanks.map((b) => DropdownMenuItem(value: b, child: Text(b, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) {
        if (v != null) setState(() => ctrl.text = v);
      },
    );
  }

  Widget _buildOrdersInbox(bool isAdmin) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final ordersStream = isAdmin
        ? FirebaseFirestore.instance.collection('orders').orderBy('created_at', descending: true).limit(30).snapshots()
        : FirebaseFirestore.instance.collection('orders').where('showroom_owner_uid', isEqualTo: uid).orderBy('created_at', descending: true).limit(30).snapshots();

    return StreamBuilder<QuerySnapshot>(
      stream: ordersStream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
        }
        final docs = snap.data?.docs ?? const [];
        if (docs.isEmpty) {
          return _luxuryCard(
            child: const Center(
              child: Text('لا توجد حجوزات مدفوعة حالياً. جرّب حجز سيارة من الشاشة الرئيسية لتظهر هنا فوراً.', style: TextStyle(color: LuxuryColors.textSecondary)),
            ),
          );
        }
        bool isWaiting(String s) => s == 'paid_waiting_showroom' || s == 'pending_showroom';
        bool isApproved(String s) => s == 'confirmed' || s == 'path_selected' || s == 'completed';
        bool isRejected(String s) => s.contains('cancel') || s.contains('refund') || s.contains('expired') || s.contains('forfeit');

        final waitCnt = docs.where((x) => isWaiting(((x.data() as Map?)?['status'] ?? '').toString())).length;
        final appCnt = docs.where((x) => isApproved(((x.data() as Map?)?['status'] ?? '').toString())).length;
        final rejCnt = docs.where((x) => isRejected(((x.data() as Map?)?['status'] ?? '').toString())).length;

        final filteredDocs = docs.where((x) {
          final st = ((x.data() as Map?)?['status'] ?? 'paid_waiting_showroom').toString();
          if (_ordersFilter == 'waiting') return isWaiting(st);
          if (_ordersFilter == 'approved') return isApproved(st);
          if (_ordersFilter == 'rejected') return isRejected(st);
          return true;
        }).toList();

        Widget filterBtn(String id, String label) {
          final active = _ordersFilter == id;
          return ChoiceChip(
            label: Text(label),
            selected: active,
            selectedColor: LuxuryColors.navy,
            backgroundColor: LuxuryColors.surface,
            labelStyle: TextStyle(color: active ? LuxuryColors.gold : LuxuryColors.navy, fontWeight: FontWeight.w700, fontSize: 12),
            onSelected: (_) => setState(() => _ordersFilter = id),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSubscriptionAndPolicyBanner(),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  filterBtn('all', 'الكل (${docs.length})'),
                  filterBtn('waiting', 'بانتظار الرد ($waitCnt)'),
                  filterBtn('approved', 'موافق عليها ($appCnt)'),
                  filterBtn('rejected', 'مرفوضة / ملغاة ($rejCnt)'),
                ],
              ),
            ),
            if (filteredDocs.isEmpty)
              _luxuryCard(child: const Center(child: Text('لا توجد طلبات في هذا التصنيف حالياً.', style: TextStyle(color: LuxuryColors.textSecondary))))
            else
            ...filteredDocs.map((doc) {
              final d = (doc.data() as Map?) ?? {};
              final status = (d['status'] ?? 'paid_waiting_showroom').toString();
              final isConfirmed = status == 'confirmed';
              final isCompleted = status == 'completed';
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _luxuryCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text('${d['order_code'] ?? ''} · ${d['car_title'] ?? ''}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isCompleted ? LuxuryColors.successBg : (isConfirmed || status == 'path_selected' ? LuxuryColors.goldSoft : const Color(0xFFFEF3F2)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _inboxStatusLabel(status),
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: isCompleted ? LuxuryColors.success : LuxuryColors.navy),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('المشتري: ${d['buyer_name']} · الجوال: ${status == 'paid_waiting_showroom' ? 'يظهر بعد الموافقة على الطلب' : d['buyer_phone']} · المدينة: ${d['buyer_city']}', style: const TextStyle(fontSize: 13)),
                      const SizedBox(height: 4),
                      Text('المعرض: ${d['showroom_name']} · الدفع: ${d['payment_method']} · العربون المدفوع في الضمان: ${d['total_paid']} ر.س', style: const TextStyle(fontSize: 12.5, color: LuxuryColors.textSecondary)),
                      if (isAdmin) ...[
                        const SizedBox(height: 4),
                        Text('كود التسليم السري (للمدير للتجربة): ${d['handover_pin'] ?? '---'}', style: const TextStyle(fontSize: 12, color: LuxuryColors.gold, fontWeight: FontWeight.w700)),
                      ],
                      const Divider(height: 20),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (status == 'paid_waiting_showroom') ...[
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy),
                              onPressed: _busyDocIds.contains(doc.id) ? null : () => _runSafeDocAction(doc.id, () => doc.reference.update({'status': 'confirmed'})),
                              child: const Text('تأكيد التوفر وتجميد السيارة'),
                            ),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(foregroundColor: LuxuryColors.danger, side: const BorderSide(color: LuxuryColors.danger)),
                              onPressed: _busyDocIds.contains(doc.id) ? null : () => _runSafeDocAction(doc.id, () => doc.reference.update({'status': 'sold_in_showroom_refunded'})),
                              child: const Text('انباعت في الصالة (استرجاع العربون)'),
                            ),
                          ],
                          if ((isConfirmed || status == 'path_selected') && d['invoice_issued'] != true && !isCompleted)
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(foregroundColor: LuxuryColors.navy, side: const BorderSide(color: LuxuryColors.navy)),
                              onPressed: () async {
                                final price = (d['car_price'] is num) ? (d['car_price'] as num).round() : 0;
                                String srBank = 'الحساب التجاري المعتمد للمعرض';
                                String srIban = 'يُراجع من ملف المعرض';
                                final srId = (d['showroom_id'] ?? '').toString();
                                if (srId.isNotEmpty) {
                                  try {
                                    final srDoc = await FirebaseFirestore.instance.collection('showrooms').doc(srId).get();
                                    final sm = srDoc.data();
                                    if (sm != null) {
                                      if ((sm['bank_name'] ?? '').toString().isNotEmpty) srBank = sm['bank_name'].toString();
                                      if ((sm['iban'] ?? '').toString().isNotEmpty) srIban = sm['iban'].toString();
                                    }
                                  } catch (_) {}
                                }
                                await doc.reference.update({
                                  'invoice_issued': true,
                                  'remaining_amount': price,
                                  'showroom_bank': srBank,
                                  'showroom_iban': srIban,
                                });
                              },
                              child: const Text('إصدار فاتورة المبايعة (بالآيبان المسجل)'),
                            ),
                          if (isAdmin && status == 'pending_admin_forfeit_review') ...[
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy, foregroundColor: LuxuryColors.gold),
                              onPressed: () async {
                                final dep = (d['total_paid'] is num) ? (d['total_paid'] as num).toDouble() : 300.0;
                                final srShare = double.parse((dep * 0.70).toStringAsFixed(2));
                                final platShare = double.parse((dep - srShare).toStringAsFixed(2));
                                await doc.reference.update({
                                  'status': 'cancelled_forfeited_70_30',
                                  'refund_decision': 'forfeited_70_30',
                                  'showroom_forfeit_share': srShare,
                                  'platform_forfeit_share': platShare,
                                });
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(backgroundColor: LuxuryColors.success, content: Text('تم الاعتماد: $srShare ر.س للمعرض (70%) و $platShare ر.س رسوم خدمة للمنصة (30%).')),
                                  );
                                }
                              },
                              child: const Text('اعتماد 70% معرض / 30% منصة', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                            ),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(foregroundColor: LuxuryColors.danger, side: const BorderSide(color: LuxuryColors.danger)),
                              onPressed: () => doc.reference.update({'status': 'cancelled_refunded_100', 'refund_decision': 'refund_buyer_100'}),
                              child: const Text('رفض المصادرة (استرداد 100%)', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                          if ((isConfirmed || status == 'path_selected') && !isCompleted) ...[
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: LuxuryColors.gold, foregroundColor: LuxuryColors.navy),
                              onPressed: () => _promptPinAndComplete(doc.reference, (d['handover_pin'] ?? '').toString()),
                              child: const Text('إدخال كود التسليم وإغلاق الصفقة', style: TextStyle(fontWeight: FontWeight.w800)),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(foregroundColor: LuxuryColors.danger, side: const BorderSide(color: LuxuryColors.danger)),
                              onPressed: () => _cancelOrderAfterAccept(doc.reference, d),
                              icon: const Icon(Icons.cancel_outlined, size: 16),
                              label: const Text('إلغاء / اعتذار بعد القبول'),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Future<void> _promptPinAndComplete(DocumentReference ref, String expectedPin) async {
    final pinCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد التسليم وإطلاق الضمان'),
        content: TextField(
          controller: pinCtrl,
          keyboardType: TextInputType.number,
          decoration: luxuryInput('أدخل كود التسليم (4 أرقام) من العميل'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy),
            onPressed: () => Navigator.pop(ctx, pinCtrl.text.trim() == expectedPin),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.update({'status': 'completed'});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(backgroundColor: LuxuryColors.success, content: Text('تم التحقق من الكود وإغلاق الصفقة بنجاح.')),
        );
      }
    } else if (ok == false && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('كود التسليم غير صحيح.')));
    }
  }

  Future<void> _submitInspector() async {
    if (!_inspKey.currentState!.validate()) return;
    setState(() => _savingInsp = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      await FirebaseFirestore.instance.collection('inspectors').add({
        'owner_uid': uid,
        'full_name': _inspNameCtrl.text.trim(),
        'phone': _inspPhoneCtrl.text.trim(),
        'license_or_id': _inspLicenseCtrl.text.trim(),
        'region_id': _inspRegionId,
        'specialty': _inspSpecialty,
        'bank_name': _inspBankCtrl.text.trim(),
        'iban': _inspIbanCtrl.text.trim().toUpperCase(),
        'is_verified': false,
        'status': 'pending_review',
        'created_at': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      _inspNameCtrl.clear();
      _inspPhoneCtrl.clear();
      _inspLicenseCtrl.clear();
      _inspIbanCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: LuxuryColors.success, content: Text('تم إرسال طلب تسجيل الفاحص للمراجعة والتوثيق بنجاح.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر التسجيل: $e')));
    } finally {
      if (mounted) setState(() => _savingInsp = false);
    }
  }

  Widget _buildInspectorSection(bool isAdmin) {
    return Column(
      children: [
        _luxuryCard(
          child: Form(
            key: _inspKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('تسجيل فاحص سيارات مستقل ومعتمد', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
                const SizedBox(height: 4),
                const Text('يخضع كل فاحص لمراجعة وتوثيق إدارة طارة قبل استقبال طلبات الفحص المدفوعة.', style: TextStyle(fontSize: 12.5, color: LuxuryColors.textSecondary)),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(child: TextFormField(controller: _inspNameCtrl, decoration: luxuryInput('الاسم الكامل / اسم المركز'), validator: (v) => SecurityGuard.validateRequiredText(v, 'الاسم'))),
                    const SizedBox(width: 12),
                    Expanded(child: TextFormField(controller: _inspPhoneCtrl, keyboardType: TextInputType.phone, decoration: luxuryInput('رقم الجوال الرسمي'), validator: (v) => SecurityGuard.validateRequiredText(v, 'رقم الجوال', min: 9, max: 15))),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: TextFormField(controller: _inspLicenseCtrl, decoration: luxuryInput('رقم رخصة العمل الحر / السجل / الشهادة'), validator: (v) => SecurityGuard.validateRequiredText(v, 'رقم الرخصة أو الشهادة', min: 4, max: 20))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _inspRegionId,
                        decoration: luxuryInput('منطقة التغطية'),
                        items: kSaudiRegions.map((r) => DropdownMenuItem(value: r.id, child: Text(r.nameAr))).toList(),
                        onChanged: (v) { if (v != null) setState(() => _inspRegionId = v); },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _inspSpecialty,
                  decoration: luxuryInput('تخصص الفحص'),
                  items: const [
                    DropdownMenuItem(value: 'فحص شامل (كمبيوتر + بودي + شاصي)', child: Text('فحص شامل (كمبيوتر + بودي + شاصي)')),
                    DropdownMenuItem(value: 'فحص سيارات فاخرة وأوروبية', child: Text('فحص سيارات فاخرة وأوروبية')),
                    DropdownMenuItem(value: 'فحص ميداني متنقل داخل المعارض', child: Text('فحص ميداني متنقل داخل المعارض')),
                  ],
                  onChanged: (v) { if (v != null) setState(() => _inspSpecialty = v); },
                ),
                const Divider(height: 28),
                Row(
                  children: [
          
                    Expanded(child: _bankDropdown(_inspBankCtrl, 'اسم البنك')),
                    const SizedBox(width: 12),
                    Expanded(flex: 2, child: TextFormField(controller: _inspIbanCtrl, decoration: luxuryInput('الآيبان لتحويل أتعاب الفحص (SA + 22 رقماً)'), validator: IbanValidator.validateSaudiIban)),
                  ],
                ),
                const SizedBox(height: 14),
                const PartnerLaunchPlanBanner(partnerType: 'inspector'),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: _savingInsp ? null : _submitInspector,
                    child: Text(_savingInsp ? 'جاري الإرسال...' : 'إرسال طلب التوثيق كفاحص معتمد', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        _buildInspectorTasksList(),
        const SizedBox(height: 20),
        _buildInspectorSubmittedReportsList(isAdmin),
        if (isAdmin) ...[
          const SizedBox(height: 20),
          _buildAdminInspectorsVerificationList(),
        ],
      ],
    );
  }

  Future<void> _detectGpsRegion({required bool forInspector}) async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(backgroundColor: LuxuryColors.danger, content: Text('يرجى السماح بصلاحية الموقع لتحديد منطقتك تلقائياً.')),
          );
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      RegionInfo nearest = kSaudiRegions.first;
      double bestDist = double.infinity;
      for (final r in kSaudiRegions) {
        final d = Geolocator.distanceBetween(pos.latitude, pos.longitude, r.lat, r.lng);
        if (d < bestDist) {
          bestDist = d;
          nearest = r;
        }
      }
      if (!mounted) return;
      setState(() {
        if (forInspector) {
          _inspRegionId = nearest.id;
        } else {
          _towCurrentRegion = nearest.id;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: LuxuryColors.success, content: Text('تم تحديد منطقتك عبر GPS: ${nearest.nameAr} ✓')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر تحديد الموقع: $e')));
      }
    }
  }

  Future<void> _openShowroomInMaps(String showroomName, String regionId) async {
    final regionName = findRegion(regionId).nameAr;
    final query = Uri.encodeComponent('$showroomName $regionName السعودية');
    await launchUrl(Uri.parse('https://www.google.com/maps/search/?api=1&query=$query'), mode: LaunchMode.externalApplication);
  }

  Widget _buildInspectorTasksList() {
    final activeRegionName = findRegion(_inspRegionId).nameAr;
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection('orders').where('inspection_status', whereIn: ['pending_inspector', 'inspector_accepted', 'report_ready']).snapshots(),
      builder: (context, snap) {
        final regionDocs = (snap.data?.docs ?? const [])
            .where((doc) => (doc.data()['region_id'] ?? 'riyadh').toString() == _inspRegionId)
            .toList();

        bool isNew(Map m) => m['inspection_status'] == 'pending_inspector';
        bool isAcc(Map m) => m['inspection_status'] == 'inspector_accepted';
        bool isApp(Map m) => m['inspection_status'] == 'report_ready' && m['buyer_inspection_decision'] != 'cancelled';
        bool isRej(Map m) => m['buyer_inspection_decision'] == 'cancelled' || (m['status'] ?? '').toString().contains('cancel');

        final docs = regionDocs.where((doc) {
          final m = doc.data();
          if (_inspFilter == 'pending') return isNew(m);
          if (_inspFilter == 'accepted') return isAcc(m);
          if (_inspFilter == 'approved') return isApp(m);
          if (_inspFilter == 'rejected') return isRej(m);
          return true;
        }).toList();

        Widget inspChip(String id, String label) {
          final active = _inspFilter == id;
          return ChoiceChip(
            label: Text(label),
            selected: active,
            selectedColor: LuxuryColors.navy,
            backgroundColor: LuxuryColors.background,
            labelStyle: TextStyle(color: active ? LuxuryColors.gold : LuxuryColors.navy, fontWeight: FontWeight.w700, fontSize: 11.5),
            onSelected: (_) => setState(() => _inspFilter = id),
          );
        }
        return _luxuryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text('مهام الفحص في منطقتك ($activeRegionName) · أتعابك: 200 ر.س', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: LuxuryColors.navy, side: const BorderSide(color: LuxuryColors.gold)),
                    onPressed: () => _detectGpsRegion(forInspector: true),
                    icon: const Icon(Icons.gps_fixed, size: 16, color: LuxuryColors.gold),
                    label: const Text('تحديد موقعي GPS', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _inspRegionId,
                decoration: luxuryInput('منطقتك الحالية لاستقبال طلبات الفحص'),
                items: kSaudiRegions.map((r) => DropdownMenuItem(value: r.id, child: Text(r.nameAr))).toList(),
                onChanged: (v) { if (v != null) setState(() => _inspRegionId = v); },
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  inspChip('all', 'الكل (${regionDocs.length})'),
                  inspChip('pending', 'جديدة (${regionDocs.where((d) => isNew(d.data())).length})'),
                  inspChip('accepted', 'مقبولة 24س (${regionDocs.where((d) => isAcc(d.data())).length})'),
                  inspChip('approved', 'مقبولة من العميل (${regionDocs.where((d) => isApp(d.data())).length})'),
                  inspChip('rejected', 'مرفوضة / ملغاة (${regionDocs.where((d) => isRej(d.data())).length})'),
                ],
              ),
              const Divider(height: 20),
              if (docs.isEmpty)
                Text('لا توجد طلبات فحص جديدة في منطقة $activeRegionName حالياً.', style: const TextStyle(color: LuxuryColors.textSecondary))
              else
                ...docs.map((doc) {
                  final d = doc.data();
                  final srName = (d['showroom_name'] ?? 'المعرض').toString();
                  final rId = (d['region_id'] ?? 'riyadh').toString();
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: LuxuryColors.background, borderRadius: BorderRadius.circular(10)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${d['order_code']} · ${d['car_title']}', style: const TextStyle(fontWeight: FontWeight.w800, color: LuxuryColors.navy, fontSize: 14.5)),
                        const SizedBox(height: 4),
                        Text('المعرض: $srName · المنطقة: ${findRegion(rId).nameAr}', style: const TextStyle(fontSize: 12.5, color: LuxuryColors.textSecondary)),
                        Text('المشتري: ${d['buyer_name'] ?? '-'} · أتعابك الصافية: 200 ر.س (تُحجز 48 ساعة)', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: LuxuryColors.navy)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if ((d['inspection_status'] ?? '') == 'pending_inspector')
                              FilledButton.icon(
                                style: FilledButton.styleFrom(backgroundColor: LuxuryColors.gold, foregroundColor: LuxuryColors.navy),
                                onPressed: () async {
                                  final deadline = DateTime.now().add(const Duration(hours: 24));
                                  await doc.reference.update({
                                    'inspection_status': 'inspector_accepted',
                                    'inspector_uid': FirebaseAuth.instance.currentUser?.uid ?? '',
                                    'inspection_accepted_at': FieldValue.serverTimestamp(),
                                    'inspection_deadline_at': Timestamp.fromDate(deadline),
                                    'inspector_late_penalty_sar': 50,
                                  });
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(backgroundColor: LuxuryColors.navy, content: Text('تم قبول المهمة — لديك 24 ساعة لرفع التقرير (يُخصم 50 ر.س عند التأخير).')),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.check_circle_outline, size: 17),
                                label: const Text('قبول المهمة (مهلة 24س · خصم 50 ر.س للتأخير)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                              )
                            else
                              FilledButton.icon(
                                style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy, foregroundColor: LuxuryColors.gold),
                                onPressed: () => InspectionReportSheet.show(
                                  context,
                                  orderRef: doc.reference,
                                  orderCode: (d['order_code'] ?? '').toString(),
                                  carTitle: (d['car_title'] ?? '').toString(),
                                ),
                                icon: const Icon(Icons.assignment_outlined, size: 17),
                                label: const Text('رفع التقرير الرسمي الآن', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                              ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(foregroundColor: LuxuryColors.navy, side: const BorderSide(color: LuxuryColors.gold)),
                              onPressed: () => _openShowroomInMaps(srName, rId),
                              icon: const Icon(Icons.location_on_outlined, size: 17, color: LuxuryColors.gold),
                              label: const Text('موقع المعرض (خرائط)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInspectorSubmittedReportsList(bool isAdmin) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection('orders').where('inspection_status', isEqualTo: 'report_ready').snapshots(),
      builder: (context, snap) {
        final allDocs = snap.data?.docs ?? const [];
        final docs = isAdmin
            ? allDocs
            : allDocs.where((doc) {
                final inspUid = (doc.data()['inspector_uid'] ?? '').toString();
                return inspUid.isEmpty || inspUid == uid;
              }).toList();
        return _luxuryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('تقاريري المرفوعة وردود العملاء (ومستحقات الـ 48 ساعة)', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
              const Divider(height: 20),
              if (docs.isEmpty)
                const Text('لا توجد تقارير مرفوعة بعد.', style: TextStyle(color: LuxuryColors.textSecondary))
              else
                ...docs.map((doc) {
                  final d = doc.data();
                  final decision = (d['buyer_inspection_decision'] ?? '').toString();
                  final decisionText = decision == 'approved'
                      ? 'رد العميل: وافق على التقرير واعتمد المتابعة ✓'
                      : (decision == 'cancelled'
                          ? 'رد العميل: ألغى الطلب بعد الاطلاع على التقرير'
                          : 'رد العميل: بانتظار قرار المشتري');
                  final decisionColor = decision == 'approved'
                      ? LuxuryColors.success
                      : (decision == 'cancelled' ? LuxuryColors.danger : LuxuryColors.navy);
                  final frozen = d['escrow_frozen'] == true || d['dispute_status'] == 'open';
                  final payout = (d['inspector_payout_status'] ?? 'escrow_held').toString();
                  final payoutText = frozen
                      ? 'المستحقات (200 ر.س): مجمّدة مؤقتاً لوجود نزاع مفتوح'
                      : (payout.contains('released')
                          ? 'المستحقات (200 ر.س): تم تحريرها لحسابك ✓'
                          : 'المستحقات (200 ر.س): محجوزة في الضمان لمدة 48 ساعة');
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: LuxuryColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: LuxuryColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${d['order_code']} · ${d['car_title']}', style: const TextStyle(fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
                        const SizedBox(height: 4),
                        Text(decisionText, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: decisionColor)),
                        const SizedBox(height: 2),
                        Text(payoutText, style: const TextStyle(fontSize: 12, color: LuxuryColors.textSecondary)),
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAdminInspectorsVerificationList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('inspectors').orderBy('created_at', descending: true).limit(30).snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? const [];
        return _luxuryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('لوحة المدير: التحقق وتوثيق الفاحصين', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
              const Divider(height: 22),
              if (docs.isEmpty)
                const Text('لا يوجد فاحصون مسجلون حالياً.', style: TextStyle(color: LuxuryColors.textSecondary))
              else
                ...docs.map((doc) {
                  final d = (doc.data() as Map?) ?? {};
                  final verified = d['is_verified'] == true;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: LuxuryColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: verified ? LuxuryColors.success.withValues(alpha: 0.4) : LuxuryColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${d['full_name'] ?? ''} · ${d['phone'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
                              const SizedBox(height: 2),
                              Text('الرخصة/السجل: ${d['license_or_id'] ?? ''} · ${d['specialty'] ?? ''}', style: const TextStyle(fontSize: 12, color: LuxuryColors.textSecondary)),
                            ],
                          ),
                        ),
                        if (verified)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(color: LuxuryColors.successBg, borderRadius: BorderRadius.circular(8)),
                            child: const Text('فاحص موثق ✓', style: TextStyle(color: LuxuryColors.success, fontWeight: FontWeight.w800, fontSize: 12)),
                          )
                        else
                          FilledButton(
                            style: FilledButton.styleFrom(backgroundColor: LuxuryColors.gold, foregroundColor: LuxuryColors.navy),
                            onPressed: _busyDocIds.contains(doc.id) ? null : () => _runSafeDocAction(doc.id, () => doc.reference.update({'is_verified': true, 'status': 'verified'})),
                            child: const Text('اعتماد وتوثيق', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                          ),
                      const SizedBox(width: 6),
                      PopupMenuButton<String>(
                        tooltip: 'تغيير باقة المعرض',
                        icon: const Icon(Icons.workspace_premium, color: Color(0xFFC5A059), size: 20),
                        onSelected: (plan) async {
                          await AtomicOrderGuard.adminActivatePlan(doc.id, plan);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم تفعيل باقة ($plan) للمعرض لمدة 30 يوماً.')));
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'free', child: Text('تعيين المجانية (5 سيارات)')),
                          PopupMenuItem(value: 'basic', child: Text('تفعيل الأساسية (499 ر.س · 10 سيارات)')),
                          PopupMenuItem(value: 'pro', child: Text('تفعيل الاحترافية (999 ر.س · غير محدود)')),
                        ],
                      ),
                      
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  Future _acceptTowWithPledge(DocumentReference orderRef, String orderId, String orderCode, String carTitle) async {
    bool agreed = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('تعهد سلامة النقل والمسؤولية', style: TextStyle(fontWeight: FontWeight.w800, color: LuxuryColors.navy, fontSize: 16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('الطلب: $orderCode · $carTitle', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: LuxuryColors.goldSoft, borderRadius: BorderRadius.circular(10)),
                child: CheckboxListTile(
                  value: agreed,
                  activeColor: LuxuryColors.navy,
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'أتعهد أمام الله ثم أمام منصة «طارة» بتصوير السيارة 4 صور واضحة قبل التحميل، وأقرّ بأنني بمجرد قبول هذا الطلب أتحمل كامل المسؤولية النظامية والمالية عن أي مشكلة أو تأخير أو ضرر أو عطل يحدث للسيارة أثناء التحميل والنقل وحتى تسليمها للمشتري، مع إخلاء مسؤولية «طارة» كوسيط تقني.',
                    style: TextStyle(fontSize: 12, height: 1.45, fontWeight: FontWeight.w600),
                  ),
                  onChanged: (v) => setDlgState(() => agreed = v ?? false),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy),
              onPressed: agreed ? () => Navigator.pop(ctx, true) : null,
              child: const Text('أوافق وأنتقل لتصوير الـ 4 جهات'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && mounted) {
      await orderRef.update({
        'tow_pledge_accepted': true,
        'tow_pledge_at': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        await TowingHandoverSheet.show(context, orderId: orderId, phase: 'pickup');
      }
    }
  }

  Future _updateTowCurrentLocation() async {
    setState(() => _updatingTowLoc = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'demo_tow';
      await FirebaseFirestore.instance.collection('tow_drivers').doc(uid).set({
        'owner_uid': uid,
        'current_region_id': _towCurrentRegion,
        'current_region_name': findRegion(_towCurrentRegion).nameAr,
        'is_available': true,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: LuxuryColors.success, content: Text('تم تحديث موقعك الحالي إلى: ${findRegion(_towCurrentRegion).nameAr}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر التحديث: $e')));
    } finally {
      if (mounted) setState(() => _updatingTowLoc = false);
    }
  }

  Widget _buildTowLocationSwitchCard() {
    return _luxuryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.my_location, color: LuxuryColors.gold, size: 20),
              SizedBox(width: 8),
              Expanded(child: Text('مدينتك / منطقتك الحالية لاستقبال الطلبات', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: LuxuryColors.navy))),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: LuxuryColors.navy, side: const BorderSide(color: LuxuryColors.gold)),
              onPressed: () => _detectGpsRegion(forInspector: false),
              icon: const Icon(Icons.gps_fixed, size: 16, color: LuxuryColors.gold),
              label: const Text('تحديد موقعي تلقائياً عبر GPS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _towCurrentRegion,
                  decoration: luxuryInput('المنطقة الحالية'),
                  items: kSaudiRegions.map((r) => DropdownMenuItem(value: r.id, child: Text(r.nameAr))).toList(),
                  onChanged: (v) { if (v != null) setState(() => _towCurrentRegion = v); },
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy, foregroundColor: LuxuryColors.gold, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16)),
                onPressed: _updatingTowLoc ? null : _updateTowCurrentLocation,
                child: Text(_updatingTowLoc ? 'جاري التحديث...' : 'تحديث موقعي', style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTowTasksList() {
    final activeRegionName = findRegion(_towCurrentRegion).nameAr;
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection('orders').where('shipping_status', whereIn: ['pending_tow', 'in_transit', 'delivered']).snapshots(),
      builder: (context, snap) {
        final regionDocs = (snap.data?.docs ?? const [])
            .where((doc) => (doc.data()['region_id'] ?? 'riyadh').toString() == _towCurrentRegion)
            .toList();

        bool isNew(Map m) => m['shipping_status'] == 'pending_tow' && !(m['status'] ?? '').toString().contains('cancel');
        bool isActive(Map m) => m['shipping_status'] == 'in_transit' && !(m['status'] ?? '').toString().contains('cancel');
        bool isDone(Map m) => m['shipping_status'] == 'delivered';
        bool isRej(Map m) => (m['status'] ?? '').toString().contains('cancel') || (m['status'] ?? '').toString().contains('refund');

        final docs = regionDocs.where((doc) {
          final m = doc.data();
          if (_towFilter == 'pending') return isNew(m);
          if (_towFilter == 'in_transit') return isActive(m);
          if (_towFilter == 'delivered') return isDone(m);
          if (_towFilter == 'rejected') return isRej(m);
          return true;
        }).toList();

        Widget towChip(String id, String label) {
          final active = _towFilter == id;
          return ChoiceChip(
            label: Text(label),
            selected: active,
            selectedColor: LuxuryColors.navy,
            backgroundColor: LuxuryColors.background,
            labelStyle: TextStyle(color: active ? LuxuryColors.gold : LuxuryColors.navy, fontWeight: FontWeight.w700, fontSize: 11.5),
            onSelected: (_) => setState(() => _towFilter = id),
          );
        }
        return _luxuryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('رحلات الشحن المتاحة في منطقتك ($activeRegionName)', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  towChip('all', 'الكل (${regionDocs.length})'),
                  towChip('pending', 'جديدة (${regionDocs.where((d) => isNew(d.data())).length})'),
                  towChip('in_transit', 'مقبولة / جارية (${regionDocs.where((d) => isActive(d.data())).length})'),
                  towChip('delivered', 'مكتملة (${regionDocs.where((d) => isDone(d.data())).length})'),
                  towChip('rejected', 'مرفوضة / ملغاة (${regionDocs.where((d) => isRej(d.data())).length})'),
                ],
              ),
              const Divider(height: 18),
              if (docs.isEmpty)
                Text('لا توجد رحلات شحن جديدة في منطقة $activeRegionName حالياً.', style: const TextStyle(color: LuxuryColors.textSecondary))
              else
                ...docs.map((doc) {
                  final d = doc.data();
                  final st = (d['shipping_status'] ?? '').toString();
                  final srName = (d['showroom_name'] ?? 'المعرض').toString();
                  final rId = (d['region_id'] ?? 'riyadh').toString();
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: LuxuryColors.background, borderRadius: BorderRadius.circular(10)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${d['order_code']} · ${d['car_title']}', style: const TextStyle(fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
                        const SizedBox(height: 4),
                        Text('التحميل من: $srName (${findRegion(rId).nameAr}) ← التسليم إلى: ${d['buyer_city'] ?? '-'}', style: const TextStyle(fontSize: 12.5, color: LuxuryColors.textSecondary)),
                        Text('المشتري: ${d['buyer_name'] ?? '-'} · صافي أرباحك: ${d['tow_driver_share'] ?? 520} ر.س', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: LuxuryColors.navy)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (st == 'pending_tow')
                              FilledButton(
                                style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy, foregroundColor: LuxuryColors.gold),
                                onPressed: () => _acceptTowWithPledge(doc.reference, doc.id, (d['order_code'] ?? '').toString(), (d['car_title'] ?? '').toString()),
                                child: const Text('قبول + توثيق 4 صور', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                              )
                            else
                              FilledButton(
                                style: FilledButton.styleFrom(backgroundColor: LuxuryColors.success),
                                onPressed: () => TowingHandoverSheet.show(context, orderId: doc.id, phase: 'delivery'),
                                child: const Text('توثيق التسليم (4 صور) ✓', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                              ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(foregroundColor: LuxuryColors.navy, side: const BorderSide(color: LuxuryColors.gold)),
                              onPressed: () => _openShowroomInMaps(srName, rId),
                              icon: const Icon(Icons.location_on_outlined, size: 17, color: LuxuryColors.gold),
                              label: const Text('موقع المعرض (خرائط Google)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRegisterTowCard() {
    return _luxuryCard(
      child: Form(
        key: _towKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('تسجيل كابتن سطحة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: LuxuryColors.navy)),
            const SizedBox(height: 4),
            const Text('التسجيل مجاني — استقبل رحلات الشحن الموثقة في منطقتك.', style: TextStyle(fontSize: 13, color: LuxuryColors.textSecondary)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(child: TextFormField(controller: _towNameCtrl, decoration: luxuryInput('الاسم الكامل'), validator: (v) => SecurityGuard.validateRequiredText(v, 'الاسم'))),
                const SizedBox(width: 12),
                Expanded(child: TextFormField(controller: _towPhoneCtrl, keyboardType: TextInputType.phone, decoration: luxuryInput('رقم الجوال'), validator: (v) => SecurityGuard.validateRequiredText(v, 'رقم الجوال', min: 9, max: 15))),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _towType,
                    decoration: luxuryInput('نوع السطحة'),
                    items: const [
                      DropdownMenuItem(value: 'hydraulic', child: Text('سطحة هيدروليك')),
                      DropdownMenuItem(value: 'standard', child: Text('سطحة عادية')),
                      DropdownMenuItem(value: 'enclosed', child: Text('سطحة مغلقة (فاخرة)')),
                    ],
                    onChanged: (v) { if (v != null) setState(() => _towType = v); },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _towRegionId,
                    decoration: luxuryInput('المنطقة الأساسية'),
                    items: kSaudiRegions.map((r) => DropdownMenuItem(value: r.id, child: Text(r.nameAr))).toList(),
                    onChanged: (v) { if (v != null) setState(() => _towRegionId = v); },
                  ),
                ),
              ],
            ),
            const Divider(height: 26),
            Row(
              children: [
                Expanded(child: _bankDropdown(_towBankCtrl, 'اسم البنك')),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: TextFormField(controller: _towIbanCtrl, decoration: luxuryInput('رقم الآيبان الرسمي (SA + 22 رقماً)'), validator: IbanValidator.validateSaudiIban)),
              ],
            ),
            const SizedBox(height: 10),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _acceptsBackhaul,
              onChanged: (v) => setState(() => _acceptsBackhaul = v ?? true),
              title: const Text('استقبال طلبات خط الرجعة (خصم 30% للعميل بدلاً من العودة فارغاً)'),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: LuxuryColors.navy, foregroundColor: LuxuryColors.gold),
                onPressed: _savingTow ? null : _submitTowDriver,
                child: Text(_savingTow ? 'جاري التسجيل...' : 'تفعيل حساب السطحة', style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
