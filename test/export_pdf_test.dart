import 'dart:io';

import 'package:daylee/data/repositories/money_repository.dart';
import 'package:daylee/data/services/export_service.dart';
import 'package:daylee/data/services/hive_service.dart';
import 'package:daylee/data/services/storage_service.dart';
import 'package:daylee/features/money_management/models/money_transaction.dart';
import 'package:daylee/features/money_management/models/wallet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('the statement PDF is produced, with and without savings', () async {
    SharedPreferences.setMockInitialValues({
      'money_cycle_start_day': 25,
      'money_ledger_v2_done': true,
    });
    await StorageService.init();
    final dir = await Directory.systemTemp.createTemp('daylee_pdf_');
    Hive.init(dir.path);
    for (final name in [
      HiveService.moneyWalletBox,
      HiveService.moneyTransactionBox,
      HiveService.moneyTransferBox,
      HiveService.moneySavingsBox,
      HiveService.moneyMonthlyFundBox,
      HiveService.moneySourceBox,
      HiveService.moneyMetaBox,
    ]) {
      await Hive.openBox(name);
    }
    final repo = MoneyRepository();
    await repo.init();
    final bank = await repo.createWallet(name: 'DBBL', type: WalletType.bank);
    final month = repo.currentMonthId;
    final start = repo.monthStartFromId(month);
    DateTime day(int n) => start.add(Duration(days: n, hours: 12));

    await repo.addTransaction(
      type: MoneyTransactionType.income,
      walletId: MoneyRepository.cashWalletId,
      amount: 8000,
      category: 'allowance',
      date: day(0),
    );
    await repo.addTransaction(
      type: MoneyTransactionType.income,
      walletId: bank.id,
      amount: 12000,
      category: 'allowance',
      date: day(0),
    );
    const cats = ['food', 'transport', 'shopping', 'food', 'bills'];
    for (var i = 0; i < 12; i++) {
      await repo.addTransaction(
        type: MoneyTransactionType.expense,
        walletId: i.isEven ? MoneyRepository.cashWalletId : bank.id,
        amount: 150.0 + i * 85,
        category: cats[i % cats.length],
        date: day(i + 1),
        note: 'Sample expense $i',
      );
    }
    await repo.addSavingsDeposit(walletId: bank.id, amount: 3000, date: day(3));

    final service = ExportService(repo);
    final withSavings = await service.buildPdf(
      ExportOptions(cycleIds: [month], includeSavings: true, title: 'Expense statement', owner: 'Mahmud'),
    );
    final without = await service.buildPdf(ExportOptions(cycleIds: [month], title: 'Expense statement'));
    expect(withSavings.length, greaterThan(2000));
    expect(without.length, greaterThan(2000));

    final out = Platform.environment['DAYLEE_PDF_OUT'];
    if (out != null) {
      await File('$out/with_savings.pdf').writeAsBytes(withSavings);
      await File('$out/without_savings.pdf').writeAsBytes(without);
    }
    await Hive.close();
    await dir.delete(recursive: true);
  });
}
