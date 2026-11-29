import 'package:flutter/material.dart';

/// قائمة المناطق الإدارية الـ 13 في المملكة للإطلاق الصامت الذكي
const List<String> kAll13SaudiRegions = [
  'الرياض',
  'مكة المكرمة',
  'المدينة المنورة',
  'القصيم',
  'الشرقية',
  'عسير',
  'تبوك',
  'حائل',
  'الحدود الشمالية',
  'جازان',
  'نجران',
  'الباحة',
  'الجوف',
];

/// قاعدة صلاحية الإعلان: إخفاء السيارات غير المحدّثة بعد 14 يوماً
bool isListingFresh(DateTime? lastConfirmedAt, {int maxDays = 14}) {
  if (lastConfirmedAt == null) return true;
  return DateTime.now().difference(lastConfirmedAt).inDays <= maxDays;
}

/// شارة توثيق المعرض حسب المرحلة (سجل تجاري أو خرائط قوقل)
class ShowroomVerificationBadge extends StatelessWidget {
  final String? crNumber;
  const ShowroomVerificationBadge({super.key, this.crNumber});

  @override
  Widget build(BuildContext context) {
    final hasCr = crNumber != null && crNumber!.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: hasCr ? const Color(0xFFE6F4EA) : const Color(0xFFF1F3F4),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasCr ? Icons.verified : Icons.location_on_outlined,
            size: 15,
            color: hasCr ? const Color(0xFF0F5C4D) : const Color(0xFF525E6C),
          ),
          const SizedBox(width: 5),
          Text(
            hasCr ? 'معرض موثّق بالسجل ✓' : 'معرض مسجّل (خرائط قوقل)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: hasCr ? const Color(0xFF0F5C4D) : const Color(0xFF353E49),
            ),
          ),
        ],
      ),
    );
  }
}

/// شريط توضيح سياسة الفصل المالي بين العربون ورسوم الفحص في طارة
class TarahPaymentPolicyBanner extends StatelessWidget {
  const TarahPaymentPolicyBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7F6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD0DDD9)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ضمان طارة المالي (شفافية كاملة)',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
          ),
          SizedBox(height: 6),
          Text(
            '• العربون (150–500 ر.س): يُسترد 100% فوراً لو كشف الفحص عيباً أو تبيّن أن السيارة مباعة.\n'
            '• رسوم الفحص (250 ر.س): مقابل تقرير الفاحص المستقل المصوّر، ولا تُسترد بعد تنفيذ الفحص.\n'
            '• نقل الملكية وسداد قيمة السيارة يتم رسمياً وبأمان عبر خدمة المبايعة في أبشر.',
            style: TextStyle(fontSize: 12.5, height: 1.55),
          ),
        ],
      ),
    );
  }
}
