import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/company.dart';
import '../../state/chat_provider.dart';
import '../../state/workspace_provider.dart';
import '../shared/widgets/app_snackbar.dart';
import '../shared/widgets/error_card.dart';
import '../shared/widgets/loading_view.dart';
import '../shared/widgets/pressable_scale.dart';
import 'widgets/chat_message_bubble.dart';
import 'widgets/chat_welcome_view.dart';

class CopilotChatScreen extends ConsumerStatefulWidget {
  const CopilotChatScreen({super.key, required this.company});

  final Company company;

  @override
  ConsumerState<CopilotChatScreen> createState() => _CopilotChatScreenState();
}

class _CopilotChatScreenState extends ConsumerState<CopilotChatScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();

  int _lastItemCount = 0;
  bool _lastSending = false;

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool jump = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final maxExtent = _scrollController.position.maxScrollExtent;
      if (jump || AppMotion.reduceMotion(context)) {
        _scrollController.jumpTo(maxExtent);
      } else {
        _scrollController.animateTo(
          maxExtent,
          duration: AppMotion.normal,
          curve: AppMotion.standard,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    _inputController.clear();
    try {
      await ref.read(chatProvider.notifier).sendMessage(text);
    } on ApiException catch (e) {
      _restoreInput(text);
      if (mounted) showAppSnackBar(context, e.message);
    } catch (_) {
      _restoreInput(text);
      if (mounted) {
        showAppSnackBar(context, 'Chat could not reach the GTM service.');
      }
    }
  }

  void _restoreInput(String text) {
    if (!mounted) return;
    _inputController.text = text;
    _inputController.selection = TextSelection.collapsed(offset: text.length);
  }

  void _applySuggestion(String suggestion) {
    _inputController.text = suggestion;
    _inputController.selection = TextSelection.collapsed(
      offset: suggestion.length,
    );
    _focusNode.requestFocus();
  }

  Future<void> _confirmClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear chat history?'),
        content: const Text(
          'This removes the saved conversation for this workspace. Reports and plan drafts remain saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(chatProvider.notifier).clearChat();
      if (mounted) showAppSnackBar(context, 'Chat history cleared.');
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.message);
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString());
    }
  }

  void _openSettings() {
    ref.read(navigationTabProvider.notifier).select(3);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final chatAsync = ref.watch(chatProvider);
    final chatState = chatAsync.value;
    final aiConfigured = chatState?.aiConfigured ?? false;
    final hasMessages = chatState?.messages.isNotEmpty ?? false;
    final sending = chatState?.sending ?? false;
    final clearing = chatState?.clearing ?? false;

    final itemCount = chatState?.messages.length ?? 0;
    if (itemCount != _lastItemCount || sending != _lastSending) {
      final firstPopulation = _lastItemCount == 0 && itemCount > 0;
      _lastItemCount = itemCount;
      _lastSending = sending;
      _scrollToBottom(jump: firstPopulation);
    }

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          titleSpacing: 0,
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, thickness: 1, color: AppColors.border),
          ),
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.mintTint,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.green,
                  size: 19,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'GTM Copilot',
                      style: AppTextStyles.cardTitle,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: aiConfigured
                                ? AppColors.green
                                : AppColors.warningText,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            '${widget.company.name} · ${aiConfigured ? 'AI connected' : 'Draft actions ready'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.small,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Clear chat',
              onPressed: (!hasMessages || sending || clearing)
                  ? null
                  : _confirmClear,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
        body: Column(
          children: [
            if (chatState != null && !aiConfigured)
              _AiConfigBanner(onOpenSettings: _openSettings),
            Expanded(
              child: chatAsync.when(
                loading: () => const LoadingView(),
                error: (error, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: ErrorCard(
                      message: error.toString(),
                      onRetry: () => ref.read(chatProvider.notifier).refresh(),
                    ),
                  ),
                ),
                data: (state) {
                  if (state.messages.isEmpty && !state.sending) {
                    return ListView(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      children: [
                        ChatWelcomeView(onSelectSuggestion: _applySuggestion),
                      ],
                    );
                  }

                  final total = state.messages.length + (state.sending ? 1 : 0);
                  return ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    itemCount: total,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      if (index >= state.messages.length) {
                        return const ChatWorkingBubble();
                      }
                      return ChatMessageBubble(message: state.messages[index]);
                    },
                  );
                },
              ),
            ),
            _ChatComposer(
              controller: _inputController,
              focusNode: _focusNode,
              enabled: chatState != null && !sending,
              sending: sending,
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }
}

class _AiConfigBanner extends StatelessWidget {
  const _AiConfigBanner({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: AppColors.warningSurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: AppColors.warningText.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.lightbulb_outline_rounded,
            size: 17,
            color: AppColors.warningText,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Add an OpenAI key in Settings for open-ended answers & live research.',
              style: AppTextStyles.small.copyWith(color: AppColors.warningText),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          TextButton(
            onPressed: onOpenSettings,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.ink,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('Settings'),
          ),
        ],
      ),
    );
  }
}

class _ChatComposer extends StatelessWidget {
  const _ChatComposer({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.sending,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  enabled: enabled,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => enabled ? onSend() : null,
                  decoration: InputDecoration(
                    hintText: 'Ask about your GTM or request an action…',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: 13,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.panel),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.panel),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.panel),
                      borderSide: const BorderSide(
                        color: AppColors.green,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) {
                  final canSend = enabled && value.text.trim().isNotEmpty;
                  return PressableScale(
                    scaleOnly: true,
                    haptic: true,
                    child: AnimatedContainer(
                      duration: AppMotion.fast,
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: canSend
                            ? AppColors.ink
                            : AppColors.neutralSurface,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        tooltip: 'Send message',
                        onPressed: canSend ? onSend : null,
                        icon: sending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.green,
                                ),
                              )
                            : Icon(
                                Icons.arrow_upward_rounded,
                                size: 20,
                                color: canSend ? Colors.white : AppColors.muted,
                              ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
