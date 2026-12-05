import 'error_contract.dart';

/// Unified error presentation decision (E0-05, mobile mirror of the
/// desktop errorPresenter). Pure logic: what to show, whether retry is
/// offered, and how repeated notifications dedupe by error id. System
/// errors are rendered in system UI, never as character messages.
class PresentedError {
  const PresentedError({
    required this.messageKey,
    required this.message,
    required this.canRetry,
    required this.traceId,
    required this.dedupeKey,
    required this.code,
  });

  final String messageKey;
  final String message;
  final bool canRetry;
  final String? traceId;
  final String dedupeKey;
  final String code;
}

const _codeMessages = <String, String>{
  'auth.authentication_failed': '登录已失效，请重新配置连接凭据。',
  'auth.insufficient_scope': '当前凭据权限不足，无法完成这个操作。',
  'auth.rate_limited': '尝试过于频繁，请稍后再试。',
  'resource.node_busy': '节点正忙，请稍后再试。',
  'resource.session_model_budget': '本次会话的模型额度已用完。',
  'sandbox.worker_unavailable': '沙盒暂时无法连接。',
  'llm.provider_unavailable': '模型服务暂时不可用。',
  'llm.authentication_failed': '模型服务鉴权失败，请检查模型配置。',
  'llm.rate_limited': '模型服务限流，请稍后再试。',
  'network.timeout': '网络请求超时。',
  'network.connection_failed': '网络连接失败，请检查后端地址。',
  'network.connection_refused': '连接被拒绝，请确认后端正在运行。',
  'execution.outcome_unknown': '上一次操作结果未知，为避免重复执行，请先核对状态。',
  'internal.unexpected': '发生了未预期的问题。',
};

PresentedError presentError(ParsedErrorContract error, {String fallbackMessage = ''}) {
  final canRetry =
      error.retryable && error.executionState != 'outcome_unknown';
  return PresentedError(
    messageKey: 'errors.${error.code}',
    message: _codeMessages[error.code] ??
        (error.message.isNotEmpty
            ? error.message
            : (fallbackMessage.isNotEmpty ? fallbackMessage : '操作失败。')),
    canRetry: canRetry,
    traceId: error.traceId,
    dedupeKey: error.errorId ?? '${error.code}:${error.executionState}',
    code: error.code,
  );
}

/// Same error id (or same code+state) is only presented once.
class ErrorDeduper {
  final Set<String> _seen = {};

  bool shouldShow(PresentedError presented) => _seen.add(presented.dedupeKey);

  void reset() => _seen.clear();
}
