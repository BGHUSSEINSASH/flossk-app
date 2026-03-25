import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../../providers/finance_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/expense.dart';
import '../../widgets/voice_text_field.dart';

class AddExpenseScreen extends StatefulWidget {
  final Expense? existing;
  const AddExpenseScreen({super.key, this.existing});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;
  late DateTime _selectedDate;
  late String _selectedCategory;
  String? _attachmentPath;
  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _amountCtrl = TextEditingController(
      text: e != null ? e.amount.toStringAsFixed(2) : '',
    );
    _noteCtrl = TextEditingController(text: e?.note ?? '');
    _selectedDate = e?.date ?? DateTime.now();
    _selectedCategory =
        e?.category ?? Expense.predefinedCategories.first['name'] as String;
    _attachmentPath = e?.attachmentPath;

    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    )..forward();
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);

    // Smart category suggestion based on title keywords
    if (widget.existing == null) {
      _titleCtrl.addListener(_suggestCategory);
    }
  }

  static const _categoryKeywords = <String, List<String>>{
    'طعام ومشروبات': [
      'غداء',
      'عشاء',
      'فطور',
      'مطعم',
      'كافيه',
      'قهوة',
      'شاي',
      'سناك',
      'بيتزا',
      'برجر',
      'دجاج',
      'خبز',
      'بقالة',
      'خضار',
      'فواكه',
      'حلويات',
      'آيسكريم',
      'عصير',
      'ماء',
      'سوبرماركت'
    ],
    'مواصلات': [
      'بنزين',
      'وقود',
      'تاكسي',
      'كريم',
      'أوبر',
      'باص',
      'موقف',
      'مواصلات',
      'سيارة',
      'تأمين سيارة',
      'صيانة سيارة',
      'غسيل سيارة',
      'إطار',
      'زيت'
    ],
    'صحة وطب': [
      'دكتور',
      'طبيب',
      'دواء',
      'صيدلية',
      'مستشفى',
      'عيادة',
      'علاج',
      'تحاليل',
      'أسنان',
      'نظارة',
      'عملية'
    ],
    'تسوق وملابس': [
      'ملابس',
      'أحذية',
      'حقيبة',
      'تسوق',
      'مول',
      'شراء',
      'هدية',
      'عطر',
      'ساعة',
      'إكسسوارات'
    ],
    'ترفيه': [
      'سينما',
      'فيلم',
      'لعبة',
      'ألعاب',
      'رحلة',
      'سفر',
      'فندق',
      'حديقة',
      'ملاهي',
      'نادي',
      'اشتراك',
      'نتفلكس',
      'يوتيوب',
      'سبوتيفاي'
    ],
    'مسكن وفواتير': [
      'إيجار',
      'كهرباء',
      'ماء',
      'غاز',
      'إنترنت',
      'هاتف',
      'صيانة',
      'تنظيف',
      'أثاث',
      'تأمين'
    ],
    'تعليم': [
      'كتاب',
      'دورة',
      'جامعة',
      'مدرسة',
      'قرطاسية',
      'طباعة',
      'تعليم',
      'كورس'
    ],
    'تحويلات': ['تحويل', 'حوالة', 'دين', 'قرض', 'زكاة', 'صدقة', 'تبرع'],
  };

  void _suggestCategory() {
    final text = _titleCtrl.text.trim().toLowerCase();
    if (text.isEmpty) return;
    for (final entry in _categoryKeywords.entries) {
      for (final kw in entry.value) {
        if (text.contains(kw)) {
          if (_selectedCategory != entry.key) {
            setState(() => _selectedCategory = entry.key);
          }
          return;
        }
      }
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final isEdit = widget.existing != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor:
            isDark ? AppColors.backgroundDark : const Color(0xFFF0F4FF),
        body: FadeTransition(
          opacity: _fadeAnim,
          child: CustomScrollView(
            slivers: [
              // ── Gradient Header ──
              SliverToBoxAdapter(
                child: _buildHeader(settings, isEdit),
              ),
              // ── Form Body ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        _sectionLabel('وصف المصروف'),
                        const SizedBox(height: 8),
                        VoiceTextField(
                          controller: _titleCtrl,
                          label: 'مثال: غداء، إيجار، وقود...',
                          prefixIcon: Icons.description_outlined,
                          validator: (v) => v == null || v.isEmpty
                              ? 'أدخل وصف المصروف'
                              : null,
                        ),
                        const SizedBox(height: 20),
                        _sectionLabel('الفئة'),
                        const SizedBox(height: 10),
                        _CategoryGrid(
                          selected: _selectedCategory,
                          onSelect: (cat) =>
                              setState(() => _selectedCategory = cat),
                        ),
                        const SizedBox(height: 20),
                        _sectionLabel('التاريخ'),
                        const SizedBox(height: 8),
                        _DatePicker(
                          date: _selectedDate,
                          onTap: _pickDate,
                        ),
                        const SizedBox(height: 20),
                        _sectionLabel('ملاحظة (اختياري)'),
                        const SizedBox(height: 8),
                        VoiceTextField(
                          controller: _noteCtrl,
                          label: 'أضف ملاحظة...',
                          prefixIcon: Icons.note_outlined,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 20),
                        _sectionLabel('صورة الفاتورة (اختياري)'),
                        const SizedBox(height: 8),
                        _AttachmentPicker(
                          path: _attachmentPath,
                          onPick: (p) => setState(() => _attachmentPath = p),
                          onRemove: () =>
                              setState(() => _attachmentPath = null),
                        ),
                        const SizedBox(height: 28),
                        _SubmitButton(
                          isEdit: isEdit,
                          onTap: _submit,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(SettingsProvider settings, bool isEdit) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: AppColors.expenseGradient,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 52, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                isEdit ? 'تعديل مصروف' : 'مصروف جديد',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              const SizedBox(width: 38),
            ],
          ),
          const SizedBox(height: 24),
          // Amount Input
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    fillColor: Colors.transparent,
                    hintText: '0.00',
                    hintStyle: TextStyle(
                      color: Colors.white38,
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'أدخل المبلغ';
                    if (double.tryParse(v) == null) return 'مبلغ غير صحيح';
                    return null;
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  settings.currencySymbol,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'أدخل المبلغ',
            style: TextStyle(color: Colors.white54, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 14,
        color: AppColors.textSecondary,
        letterSpacing: 0.3,
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      locale: const Locale('ar', 'SA'),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final finance = context.read<FinanceProvider>();

    final expense = Expense(
      id: widget.existing?.id,
      title: _titleCtrl.text.trim(),
      amount: double.parse(_amountCtrl.text),
      category: _selectedCategory,
      date: _selectedDate,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      attachmentPath: _attachmentPath,
    );

    if (widget.existing != null) {
      finance.updateExpense(expense);
    } else {
      finance.addExpense(expense);
    }
    Navigator.pop(context);
  }
}

// ─── Category Grid ─────────────────────────────────────────────────────────

class _CategoryGrid extends StatelessWidget {
  final String selected;
  final void Function(String) onSelect;

  const _CategoryGrid({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: Expense.predefinedCategories.map((cat) {
        final name = cat['name'] as String;
        final icon = cat['icon'] as String;
        final color = Color(cat['color'] as int);
        final isSelected = selected == name;

        return GestureDetector(
          onTap: () => onSelect(name),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? color.withValues(alpha: 0.15)
                  : Colors.grey.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isSelected ? color : Colors.transparent,
                width: 2,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : [],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(icon, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Text(
                  name,
                  style: TextStyle(
                    color: isSelected ? color : AppColors.textSecondary,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ─── Date Picker Row ───────────────────────────────────────────────────────

class _DatePicker extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const _DatePicker({required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.calendar_today_rounded,
                color: AppColors.primary,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${date.day} / ${date.month} / ${date.year}',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            const Spacer(),
            const Icon(Icons.keyboard_arrow_down_rounded,
                color: AppColors.textHint),
          ],
        ),
      ),
    );
  }
}

// ─── Attachment Picker ─────────────────────────────────────────────────────

class _AttachmentPicker extends StatelessWidget {
  final String? path;
  final void Function(String) onPick;
  final VoidCallback onRemove;

  const _AttachmentPicker({
    required this.path,
    required this.onPick,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    if (path != null) {
      return Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.file(
              File(path!),
              height: 160,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            top: 8,
            left: 8,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close_rounded,
                    color: Colors.white, size: 16),
              ),
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: () async {
        final picker = ImagePicker();
        final xFile = await picker.pickImage(source: ImageSource.gallery);
        if (xFile != null) onPick(xFile.path);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.3),
            style: BorderStyle.solid,
          ),
          borderRadius: BorderRadius.circular(14),
          color: AppColors.primary.withValues(alpha: 0.04),
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.add_photo_alternate_outlined,
                  color: AppColors.primary, size: 22),
            ),
            const SizedBox(height: 8),
            const Text(
              'إرفاق صورة الفاتورة',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Submit Button ─────────────────────────────────────────────────────────

class _SubmitButton extends StatelessWidget {
  final bool isEdit;
  final VoidCallback onTap;

  const _SubmitButton({required this.isEdit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: AppColors.expenseGradient,
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.error.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Center(
          child: Text(
            isEdit ? 'حفظ التعديلات' : 'إضافة المصروف',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }
}
