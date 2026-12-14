import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/bank/bank_repository.dart';
import '../../payment/qr_content_generator.dart';
import '../../payment/vietqr_payload_builder.dart';
import '../common/format.dart';
import '../common/widgets.dart';
import 'bank_settings_screen.dart';
import 'qr_with_logos.dart';

/// Hop thoai thanh toan sau khi ket thuc chuyen: Tien mat hoac QR chuyen khoan.
class PaymentDialog extends ConsumerStatefulWidget {
  const PaymentDialog({
    super.key,
    required this.tripId,
    required this.startedAtMs,
    required this.amountVnd,
    required this.distanceM,
    required this.waitingSec,
  });

  final String tripId;
  final int startedAtMs;
  final int amountVnd;
  final int distanceM;
  final int waitingSec;

  @override
  ConsumerState<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends ConsumerState<PaymentDialog> {
  String? _qr;
  String? _content;
  DriverAccount? _acc;
  List<DriverAccount> _accounts = <DriverAccount>[];
  String? _bankName;
  String? _error;
  bool _paid = false;

  Future<void> _cash() async {
    await ref.read(paymentRepositoryProvider).record(
          tripId: widget.tripId,
          method: 'CASH',
          state: 'PAID',
          amountVnd: widget.amountVnd,
          nowMs: ref.read(clockProvider)(),
        );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _showQr({DriverAccount? use}) async {
    final BankRepository banks = ref.read(bankRepositoryProvider);
    final int now = ref.read(clockProvider)();
    await banks.ensureSeeded(now);
    _accounts = await banks.listAccounts();
    final DriverAccount? acc = use ?? (_accounts.isEmpty ? null : _accounts.first);
    if (acc == null) {
      setState(() => _error = 'Chưa cài tài khoản nhận tiền. Bấm "Cài tài khoản" để nhập.');
      return;
    }
    try {
      final int seq = await ref.read(paymentRepositoryProvider).sequenceInDay(widget.startedAtMs);
      final String content =
          transferContent(tripStartedAtMs: widget.startedAtMs, sequenceInDay: seq);
      final String payload = VietQrPayload.build(
        bin: acc.bin,
        account: acc.accountNumber,
        amountVnd: widget.amountVnd,
        content: content,
      );
      await ref.read(paymentRepositoryProvider).record(
            tripId: widget.tripId,
            method: 'QR',
            state: 'UNPAID',
            amountVnd: widget.amountVnd,
            nowMs: now,
            qrContent: payload,
            bankBin: acc.bin,
            bankAccount: acc.accountNumber,
            accountHolder: acc.holder,
          );
      final BankInfo? bank = await banks.findByBin(acc.bin);
      await ref.read(brightnessProvider).setMax();
      if (!mounted) return;
      setState(() {
        _qr = payload;
        _content = content;
        _acc = acc;
        _bankName = bank?.shortName ?? acc.bin;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Không tạo được mã QR: $e');
    }
  }

  Future<void> _confirmPaid() async {
    await ref.read(paymentRepositoryProvider).markPaid(widget.tripId, ref.read(clockProvider)());
    await ref.read(brightnessProvider).restore();
    if (mounted) {
      setState(() => _paid = true);
      Navigator.pop(context);
    }
  }

  Future<void> _close() async {
    await ref.read(brightnessProvider).restore();
    if (mounted) Navigator.pop(context);
  }

  Widget _header(ThemeData t, bool qrStage) => Row(
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: t.colorScheme.primary.withOpacity(0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              qrStage ? Icons.qr_code_2 : Icons.check_circle_outline,
              color: t.colorScheme.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(qrStage ? 'Quét mã để thanh toán' : 'Đã lưu chuyến',
                    style: t.textTheme.titleLarge),
                const SizedBox(height: 2),
                Text(
                  qrStage ? 'Mở app ngân hàng và quét mã bên dưới' : 'Chọn cách thu tiền của chuyến này',
                  style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _amount(ThemeData t) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            colors: <Color>[
              t.colorScheme.primary.withOpacity(0.16),
              t.colorScheme.primary.withOpacity(0.04),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: t.colorScheme.primary.withOpacity(0.28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'SỐ TIỀN THU',
              style: t.textTheme.labelSmall?.copyWith(
                color: t.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatVnd(widget.amountVnd),
                key: const Key('pay_amount'),
                style: t.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: t.colorScheme.primary,
                  letterSpacing: -1,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _tripInfo(ThemeData t) => InfoCard(
        rows: <Widget>[
          InfoRow(label: 'Quãng đường', value: formatKm(widget.distanceM)),
          InfoRow(label: 'Thời gian chờ', value: formatDuration(widget.waitingSec)),
        ],
      );

  Widget _qrInfo(ThemeData t) => Column(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: QrWithLogos(
              data: _qr!,
              size: 220,
              centerLogo: _acc!.centerLogo,
              bottomLogo: _acc!.bottomLogo,
            ),
          ),
          const SizedBox(height: 10),
          InfoCard(
            rows: <Widget>[
              InfoRow(label: 'Ngân hàng', value: '$_bankName · ${_acc!.accountNumber}'),
              InfoRow(label: 'Chủ tài khoản', value: _acc!.holder),
              InfoRow(label: 'Nội dung', value: _content ?? '', monospace: true),
              if (_accounts.length > 1)
                PopupMenuButton<DriverAccount>(
                  key: const Key('switch_account'),
                  onSelected: (DriverAccount a) => _showQr(use: a),
                  itemBuilder: (_) => <PopupMenuEntry<DriverAccount>>[
                    for (final DriverAccount a in _accounts)
                      PopupMenuItem<DriverAccount>(
                        value: a,
                        child: Text('${a.label.isEmpty ? a.bin : a.label} · ${a.accountNumber}'),
                      ),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(Icons.swap_horiz, size: 18, color: t.colorScheme.primary),
                        const SizedBox(width: 6),
                        Text(
                          'Đổi tài khoản nhận tiền',
                          style: t.textTheme.labelLarge?.copyWith(color: t.colorScheme.primary),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      );

  Widget _actions(ThemeData t, bool qrStage) {
    if (qrStage) {
      return Row(
        children: <Widget>[
          Expanded(
            child: OutlinedButton(
              key: const Key('qr_close'),
              onPressed: _close,
              child: const Text('Đóng (chưa thu)'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              key: const Key('qr_paid'),
              onPressed: _paid ? null : _confirmPaid,
              child: const Text('Đã nhận tiền'),
            ),
          ),
        ],
      );
    }
    return Column(
      children: <Widget>[
        FilledButton.icon(
          key: const Key('pay_cash'),
          onPressed: _cash,
          icon: const Icon(Icons.payments_outlined),
          label: const Text('Thu tiền mặt'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('pay_qr'),
          onPressed: _showQr,
          icon: const Icon(Icons.qr_code_2),
          label: const Text('Chuyển khoản QR'),
        ),
        const SizedBox(height: 4),
        Row(
          children: <Widget>[
            if (_error != null)
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const BankSettingsScreen()),
                  ),
                  child: const Text('Cài tài khoản'),
                ),
              ),
            Expanded(
              child: TextButton(
                key: const Key('pay_later'),
                onPressed: () => Navigator.pop(context),
                child: const Text('Để sau'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData t = Theme.of(context);
    final bool qrStage = _qr != null;
    return PopScope(
      canPop: false,
      // Dung Dialog (khong phai AlertDialog): QrImageView dung LayoutBuilder,
      // khong do duoc intrinsic size cua AlertDialog.
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _header(t, qrStage),
                      const SizedBox(height: 16),
                      _amount(t),
                      const SizedBox(height: 12),
                      if (!qrStage) _tripInfo(t) else _qrInfo(t),
                      if (_error != null)
                        NoticeCard(
                          message: _error!,
                          tone: NoticeTone.error,
                          filled: true,
                          margin: const EdgeInsets.only(top: 12),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: _actions(t, qrStage),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
