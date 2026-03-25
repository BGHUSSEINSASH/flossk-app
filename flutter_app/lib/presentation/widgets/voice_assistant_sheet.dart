import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/voice_assistant_service.dart';
import '../../providers/finance_provider.dart';
import '../../providers/settings_provider.dart';
import '../../data/models/expense.dart';
import '../../data/models/income_source.dart';
import '../../data/models/deduction.dart';
import '../../data/models/wallet.dart';
import '../../data/models/savings_goal.dart';
import '../../data/models/budget.dart';

class VoiceAssistantSheet extends StatefulWidget {
  final void Function(int tabIndex) onNavigate;
  const VoiceAssistantSheet({super.key, required this.onNavigate});

  @override
  State<VoiceAssistantSheet> createState() => _VoiceAssistantSheetState();
}

class _VoiceAssistantSheetState extends State<VoiceAssistantSheet>
    with SingleTickerProviderStateMixin {
  final _service = VoiceAssistantService();
  final _scrollController = ScrollController();
  final _textController = TextEditingController();
  final _focusNode = FocusNode();
  final List<AssistantMessage> _messages = [];
  String _partialText = '';
  bool _isListening = false;
  bool _initialized = false;

  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;

  static const _quickCommands = [
    ('💸', 'أضف مصروف'),
    ('💰', 'أضف دخل'),
    ('✂️', 'أضف استقطاع'),
    ('💳', 'كم رصيدي؟'),
    ('📊', 'مصاريفي الشهر'),
    ('📋', 'ملخص اليوم'),
    ('❤️', 'صحتي المالية'),
    ('💡', 'نصيحة مالية'),
    ('⚠️', 'تنبيهات الميزانية'),
    ('🎯', 'أهدافي'),
    ('📱', 'شحن رصيد'),
    ('🔥', 'حفزني'),
    ('🔮', 'توقعات مالية'),
    ('💼', 'حدد ميزانية'),
    ('🎯', 'أضف هدف'),
    ('💳', 'محافظي'),
    ('📝', 'الديون'),
    ('🔍', 'ابحث عن مصروف'),
    ('📅', 'مصاريف أمس'),
    ('📈', 'وتيرة الإنفاق'),
    ('🏆', 'تحدي التوفير'),
    ('😄', 'نكتة مالية'),
    ('❓', 'مساعدة'),
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    _addBotMessageInstant(
      '🎙️ تحدث معي بالصوت أو اكتب سؤالك\n\n'
      'أستطيع:\n'
      '• إضافة مصاريف ("أضف مصروف 25000 طعام")\n'
      '• إضافة دخل ("أضف دخل مليون راتب")\n'
      '• إضافة استقطاعات ("أضف استقطاع 50000 تأمين")\n'
      '• عرض الرصيد والتقارير والصحة المالية\n'
      '• نصائح مالية وتحفيز وملخص اليوم\n\n'
      'اختر أمراً سريعاً من الأزرار أدناه 👇',
    );
    _initVoice();
  }

  Future<void> _initVoice() async {
    final ok = await _service.initialize();
    if (mounted) {
      setState(() => _initialized = ok);
      if (!ok) {
        _addBotMessage(
          '⚠️ لم أتمكن من تفعيل الميكروفون.\n\n'
          'لتفعيل المساعد الصوتي:\n'
          '1️⃣ افتح إعدادات الجهاز\n'
          '2️⃣ اذهب إلى التطبيقات > فلوسك\n'
          '3️⃣ فعّل صلاحية الميكروفون\n\n'
          'يمكنك استخدام الكتابة بدلاً من الصوت 📝',
        );
      }
    }
  }

  @override
  void dispose() {
    _service.stopListening();
    _pulseCtrl.dispose();
    _scrollController.dispose();
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // ── Messaging ─────────────────────────────────────────────────────────────

  bool _isTyping = false;

  void _addBotMessage(String text) {
    // Show typing indicator briefly, then display the message
    setState(() => _isTyping = true);
    _scrollToBottom();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add(
            AssistantMessage(text: text, isUser: false, time: DateTime.now()));
      });
      _scrollToBottom();
    });
  }

  void _addBotMessageInstant(String text) {
    setState(() {
      _messages.add(
          AssistantMessage(text: text, isUser: false, time: DateTime.now()));
    });
    _scrollToBottom();
  }

  void _addUserMessage(String text) {
    setState(() {
      _messages.add(
          AssistantMessage(text: text, isUser: true, time: DateTime.now()));
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ── Voice ──────────────────────────────────────────────────────────────────

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _service.stopListening();
      _pulseCtrl.stop();
      _pulseCtrl.reset();
      setState(() {
        _isListening = false;
        _partialText = '';
      });
    } else {
      setState(() {
        _isListening = true;
        _partialText = '';
      });
      _pulseCtrl.repeat(reverse: true);
      await _service.startListening(
        onPartial: (partial) {
          if (mounted) setState(() => _partialText = partial);
        },
        onFinal: (final_) {
          if (mounted) {
            _pulseCtrl.stop();
            _pulseCtrl.reset();
            setState(() {
              _isListening = false;
              _partialText = '';
            });
            if (final_.trim().isNotEmpty) {
              _processCommand(final_);
            } else {
              _addBotMessage(
                'لم أسمع شيئاً 🎤\n'
                'تأكد من تفعيل الميكروفون وتحدث بوضوح.\n'
                'يمكنك أيضاً كتابة سؤالك في حقل النص.',
              );
            }
          }
        },
      );
    }
  }

  void _processCommand(String command) {
    if (command.trim().isEmpty) return;
    _addUserMessage(command);

    final finance = context.read<FinanceProvider>();
    final settings = context.read<SettingsProvider>();

    final response = _service.process(
      command: command,
      finance: finance,
      settings: settings,
    );

    _addBotMessage(response.message);

    // Execute action — keep sheet open for all actions to allow continued conversation
    final action = response.action;
    if (action.type == AssistantActionType.navigate) {
      final tab = action.data['tab'] as int?;
      if (tab != null) {
        widget.onNavigate(tab);
      }
    } else if (action.type == AssistantActionType.addExpense) {
      _executeAddExpense(action.data, finance, settings);
    } else if (action.type == AssistantActionType.addIncome) {
      _executeAddIncome(action.data, finance, settings);
    } else if (action.type == AssistantActionType.addDeduction) {
      _executeAddDeduction(action.data, finance, settings);
    } else if (action.type == AssistantActionType.deleteExpense) {
      _executeDeleteExpense(action.data, finance);
    } else if (action.type == AssistantActionType.deleteIncome) {
      _executeDeleteIncome(action.data, finance);
    } else if (action.type == AssistantActionType.deleteDeduction) {
      _executeDeleteDeduction(action.data, finance);
    } else if (action.type == AssistantActionType.depositToGoal) {
      _executeDepositToGoal(action.data, finance);
    } else if (action.type == AssistantActionType.withdrawFromGoal) {
      _executeWithdrawFromGoal(action.data, finance);
    } else if (action.type == AssistantActionType.addGoal) {
      _executeAddGoal(action.data, finance);
    } else if (action.type == AssistantActionType.deleteGoal) {
      _executeDeleteGoal(action.data, finance);
    } else if (action.type == AssistantActionType.addToWallet) {
      _executeWalletDeposit(action.data, finance);
    } else if (action.type == AssistantActionType.withdrawFromWallet) {
      _executeWalletWithdraw(action.data, finance);
    } else if (action.type == AssistantActionType.transferWallet) {
      _executeWalletTransfer(action.data, finance);
    } else if (action.type == AssistantActionType.addDebt) {
      _executeAddDebt(action.data, finance);
    } else if (action.type == AssistantActionType.payDebt) {
      _executePayDebt(action.data, finance);
    } else if (action.type == AssistantActionType.settleDebt) {
      _executeSettleDebt(action.data, finance);
    } else if (action.type == AssistantActionType.addBudget) {
      _executeAddBudget(action.data, finance);
    } else if (action.type == AssistantActionType.deleteBudget) {
      _executeDeleteBudget(action.data, finance);
    }
  }

  void _onTextSubmitted(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _textController.clear();
    _focusNode.unfocus();
    _processCommand(trimmed);
  }

  Future<void> _executeAddExpense(
    Map<String, dynamic> data,
    FinanceProvider finance,
    SettingsProvider settings,
  ) async {
    final expense = Expense(
      title: data['title'] as String,
      amount: data['amount'] as double,
      category: data['category'] as String,
      date: DateTime.now(),
    );
    await finance.addExpense(expense);
    if (mounted) {
      _addBotMessage('✅ تم حفظ المصروف بنجاح!');
    }
  }

  Future<void> _executeAddIncome(
    Map<String, dynamic> data,
    FinanceProvider finance,
    SettingsProvider settings,
  ) async {
    final income = IncomeSource(
      name: data['name'] as String,
      amount: data['amount'] as double,
      currency: settings.currency,
      type: (data['type'] as String?) ?? 'salary',
    );
    await finance.addIncome(income);
    if (mounted) {
      _addBotMessage('✅ تم حفظ مصدر الدخل بنجاح!');
    }
  }

  Future<void> _executeAddDeduction(
    Map<String, dynamic> data,
    FinanceProvider finance,
    SettingsProvider settings,
  ) async {
    final deduction = Deduction(
      name: data['name'] as String,
      amount: data['amount'] as double,
      category: (data['category'] as String?) ?? 'أخرى',
    );
    await finance.addDeduction(deduction);
    if (mounted) {
      _addBotMessage('✅ تم حفظ الاستقطاع بنجاح!');
    }
  }

  Future<void> _executeDeleteExpense(
    Map<String, dynamic> data,
    FinanceProvider finance,
  ) async {
    final id = data['id'] as int?;
    if (id != null) {
      await finance.deleteExpense(id);
      if (mounted) {
        _addBotMessage('🗑️ تم حذف المصروف بنجاح!');
      }
    }
  }

  Future<void> _executeDeleteIncome(
    Map<String, dynamic> data,
    FinanceProvider finance,
  ) async {
    final id = data['id'] as int?;
    if (id != null) {
      await finance.deleteIncome(id);
      if (mounted) _addBotMessage('🗑️ تم حذف مصدر الدخل بنجاح!');
    }
  }

  Future<void> _executeDeleteDeduction(
    Map<String, dynamic> data,
    FinanceProvider finance,
  ) async {
    final id = data['id'] as int?;
    if (id != null) {
      await finance.deleteDeduction(id);
      if (mounted) _addBotMessage('🗑️ تم حذف الاستقطاع بنجاح!');
    }
  }

  Future<void> _executeDepositToGoal(
    Map<String, dynamic> data,
    FinanceProvider finance,
  ) async {
    final id = data['id'] as int?;
    final amount = data['amount'] as double?;
    if (id != null && amount != null) {
      await finance.depositToGoal(id, amount);
      if (mounted) {
        _addBotMessage('🎯 تم الإيداع في هدف الادخار بنجاح!');
      }
    }
  }

  Future<void> _executeWithdrawFromGoal(
    Map<String, dynamic> data,
    FinanceProvider finance,
  ) async {
    final id = data['id'] as int?;
    final amount = data['amount'] as double?;
    if (id != null && amount != null) {
      await finance.withdrawFromGoal(id, amount);
      if (mounted) _addBotMessage('🎯 تم السحب من هدف الادخار بنجاح!');
    }
  }

  Future<void> _executeAddGoal(
    Map<String, dynamic> data,
    FinanceProvider finance,
  ) async {
    final name = data['name'] as String? ?? 'هدف ادخار';
    final target = data['targetAmount'] as double? ?? 0;
    final goal = SavingsGoal(
      name: name,
      icon: '🎯',
      targetAmount: target,
      createdAt: DateTime.now().toIso8601String(),
    );
    await finance.addGoal(goal);
    if (mounted) _addBotMessage('🎯 تم إنشاء هدف الادخار بنجاح!');
  }

  Future<void> _executeDeleteGoal(
    Map<String, dynamic> data,
    FinanceProvider finance,
  ) async {
    final id = data['id'] as int?;
    if (id != null) {
      await finance.deleteGoal(id);
      if (mounted) _addBotMessage('🗑️ تم حذف هدف الادخار!');
    }
  }

  Future<void> _executeWalletDeposit(
    Map<String, dynamic> data,
    FinanceProvider finance,
  ) async {
    final walletId = data['walletId'] as int?;
    final amount = data['amount'] as double?;
    if (walletId != null && amount != null) {
      await finance.depositToWallet(walletId, amount);
      if (mounted) _addBotMessage('💳 تم الإيداع في المحفظة بنجاح!');
    }
  }

  Future<void> _executeWalletWithdraw(
    Map<String, dynamic> data,
    FinanceProvider finance,
  ) async {
    final walletId = data['walletId'] as int?;
    final amount = data['amount'] as double?;
    if (walletId != null && amount != null) {
      await finance.withdrawFromWallet(walletId, amount);
      if (mounted) _addBotMessage('💳 تم السحب من المحفظة بنجاح!');
    }
  }

  Future<void> _executeWalletTransfer(
    Map<String, dynamic> data,
    FinanceProvider finance,
  ) async {
    final fromId = data['fromId'] as int?;
    final toId = data['toId'] as int?;
    final amount = data['amount'] as double?;
    if (fromId != null && toId != null && amount != null) {
      await finance.transferBetweenWallets(fromId, toId, amount);
      if (mounted) _addBotMessage('🔄 تم التحويل بين المحافظ بنجاح!');
    }
  }

  Future<void> _executeAddDebt(
    Map<String, dynamic> data,
    FinanceProvider finance,
  ) async {
    final debt = Debt(
      personName: data['personName'] as String,
      amount: data['amount'] as double,
      type: (data['debtType'] as String?) ?? 'i_owe',
    );
    await finance.addDebt(debt);
    if (mounted) _addBotMessage('📋 تم تسجيل الدين بنجاح!');
  }

  Future<void> _executePayDebt(
    Map<String, dynamic> data,
    FinanceProvider finance,
  ) async {
    final debtId = data['debtId'] as int?;
    final amount = data['amount'] as double?;
    if (debtId != null && amount != null) {
      await finance.payDebt(debtId, amount);
      if (mounted) _addBotMessage('✅ تم سداد جزء من الدين بنجاح!');
    }
  }

  Future<void> _executeSettleDebt(
    Map<String, dynamic> data,
    FinanceProvider finance,
  ) async {
    final debtId = data['debtId'] as int?;
    if (debtId != null) {
      await finance.settleDebt(debtId);
      if (mounted) _addBotMessage('✅ تم تسوية الدين بالكامل!');
    }
  }

  Future<void> _executeAddBudget(
    Map<String, dynamic> data,
    FinanceProvider finance,
  ) async {
    final category = data['category'] as String? ?? 'أخرى';
    final amount = data['amount'] as double? ?? 0;
    final now = DateTime.now();
    final budget = Budget(
      category: category,
      amount: amount,
      month: now.month,
      year: now.year,
    );
    await finance.addOrUpdateBudget(budget);
    if (mounted) _addBotMessage('💼 تم تحديد الميزانية بنجاح!');
  }

  Future<void> _executeDeleteBudget(
    Map<String, dynamic> data,
    FinanceProvider finance,
  ) async {
    final id = data['id'] as int?;
    if (id != null) {
      await finance.deleteBudget(id);
      if (mounted) _addBotMessage('🗑️ تم حذف الميزانية!');
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final height = MediaQuery.of(context).size.height * 0.88;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            // ── Drag handle ────────────────────────────────────────────────
            Container(
              width: 44,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // ── Header ────────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: [
                  // Avatar
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: AppColors.assistantGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded,
                        color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'مساعد فلوسك',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Text(
                            'متاح الآن',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded,
                        color: isDark ? Colors.white54 : Colors.grey.shade400),
                  ),
                ],
              ),
            ),

            Divider(
                height: 1,
                color: isDark ? Colors.white10 : Colors.grey.shade100),

            // ── Chat area ──────────────────────────────────────────────────
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                itemCount: _messages.length +
                    (_isListening ? 1 : 0) +
                    (_isTyping ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i < _messages.length) {
                    return _MessageBubble(msg: _messages[i], isDark: isDark);
                  }
                  if (_isTyping &&
                      i == _messages.length + (_isListening ? 0 : 0)) {
                    return _TypingIndicator(isDark: isDark);
                  }
                  if (_isListening) {
                    return _PartialBubble(text: _partialText, isDark: isDark);
                  }
                  return const SizedBox.shrink();
                },
              ),
            ),

            // ── Quick commands ──────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _quickCommands.map((cmd) {
                    final (icon, label) = cmd;
                    return Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: GestureDetector(
                        onTap: () => _processCommand(label),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.06)
                                : AppColors.backgroundLight,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white12
                                  : const Color(0xFFDDE3F8),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(icon, style: const TextStyle(fontSize: 13)),
                              const SizedBox(width: 6),
                              Text(
                                label,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Colors.white70
                                      : AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            // ── Input area: text field + mic button ──────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: Row(
                children: [
                  // Text input field
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : AppColors.backgroundLight,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color:
                              isDark ? Colors.white12 : const Color(0xFFDDE3F8),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _textController,
                              focusNode: _focusNode,
                              textDirection: TextDirection.rtl,
                              decoration: InputDecoration(
                                hintText: 'اكتب سؤالك هنا...',
                                hintStyle: TextStyle(
                                  color: isDark
                                      ? Colors.white38
                                      : AppColors.textHint,
                                  fontSize: 14,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                              ),
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white
                                    : AppColors.textPrimary,
                                fontSize: 14,
                              ),
                              onSubmitted: _onTextSubmitted,
                            ),
                          ),
                          // Send button
                          GestureDetector(
                            onTap: () => _onTextSubmitted(_textController.text),
                            child: Container(
                              width: 36,
                              height: 36,
                              margin: const EdgeInsets.only(left: 4, right: 4),
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                    colors: AppColors.assistantGradient),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.send_rounded,
                                  color: Colors.white, size: 18),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Mic button
                  GestureDetector(
                    onTap: _initialized ? _toggleListening : null,
                    child: AnimatedBuilder(
                      animation: _pulseAnim,
                      builder: (_, child) {
                        return Transform.scale(
                          scale: _isListening ? _pulseAnim.value : 1.0,
                          child: child,
                        );
                      },
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _isListening
                                ? [AppColors.errorLight, AppColors.error]
                                : AppColors.assistantGradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (_isListening
                                      ? AppColors.errorLight
                                      : const Color(0xFF4F46E5))
                                  .withValues(alpha: 0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          _isListening ? Icons.stop_rounded : Icons.mic_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Status label ───────────────────────────────────────────────
            if (_isListening)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  '🎤 جارٍ الاستماع…',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.errorLight,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Message Bubbles ──────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final AssistantMessage msg;
  final bool isDark;
  const _MessageBubble({required this.msg, required this.isDark});

  String _formatTime(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final isUser = msg.isUser;
    return Padding(
      padding: EdgeInsets.only(
        top: 4,
        bottom: 8,
        right: isUser ? 40 : 0,
        left: isUser ? 0 : 40,
      ),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment:
                isUser ? MainAxisAlignment.start : MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isUser)
                Container(
                  width: 32,
                  height: 32,
                  margin: const EdgeInsets.only(left: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: AppColors.assistantGradient),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.auto_awesome_rounded,
                      color: Colors.white, size: 16),
                ),
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: isUser
                        ? const LinearGradient(
                            colors: AppColors.balanceGradient)
                        : null,
                    color: isUser
                        ? null
                        : (isDark
                            ? AppColors.cardDark
                            : AppColors.backgroundLight),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    msg.text,
                    style: TextStyle(
                      fontSize: 14,
                      color: isUser
                          ? Colors.white
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.87)
                              : AppColors.textPrimary),
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              if (isUser)
                Container(
                  width: 32,
                  height: 32,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.person_rounded,
                      color: AppColors.primary, size: 18),
                ),
            ],
          ),
          Padding(
            padding: EdgeInsets.only(
              top: 4,
              right: isUser ? 40 : 0,
              left: isUser ? 0 : 40,
            ),
            child: Text(
              _formatTime(msg.time),
              style: TextStyle(
                fontSize: 10,
                color: isDark ? Colors.white24 : Colors.grey.shade400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PartialBubble extends StatelessWidget {
  final String text;
  final bool isDark;
  const _PartialBubble({required this.text, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8, right: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(left: 8),
            decoration: BoxDecoration(
              color: AppColors.errorLight.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.mic_rounded,
                color: AppColors.errorLight, size: 18),
          ),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.errorLight.withValues(alpha: 0.08)
                    : AppColors.errorLight.withValues(alpha: 0.05),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomRight: Radius.circular(18),
                  bottomLeft: Radius.circular(4),
                ),
                border: Border.all(
                    color: AppColors.errorLight.withValues(alpha: 0.3)),
              ),
              child: Text(
                text.isEmpty ? '…' : text,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.white60 : AppColors.textSecondary,
                  fontStyle: FontStyle.italic,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  final bool isDark;
  const _TypingIndicator({required this.isDark});

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8, left: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(left: 8),
            decoration: BoxDecoration(
              gradient:
                  const LinearGradient(colors: AppColors.assistantGradient),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                color: Colors.white, size: 16),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: widget.isDark
                  ? AppColors.cardDark
                  : AppColors.backgroundLight,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(18),
              ),
            ),
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, __) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (i) {
                    final delay = i * 0.25;
                    final t = ((_ctrl.value - delay) % 1.0).clamp(0.0, 1.0);
                    final y = -4.0 * (t < 0.5 ? t * 2 : (1 - t) * 2);
                    return Transform.translate(
                      offset: Offset(0, y),
                      child: Container(
                        width: 8,
                        height: 8,
                        margin: EdgeInsets.only(left: i > 0 ? 4 : 0),
                        decoration: BoxDecoration(
                          color: widget.isDark
                              ? Colors.white38
                              : AppColors.primary.withValues(alpha: 0.4),
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
