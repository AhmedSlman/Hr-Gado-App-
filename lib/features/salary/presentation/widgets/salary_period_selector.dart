import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../logic/salary_cubit.dart';
import '../../logic/salary_states.dart';

class SalaryPeriodSelector extends StatelessWidget {
  const SalaryPeriodSelector({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<SalaryCubit, SalaryStates>(
    builder: (context, state) {
      final cubit = context.read<SalaryCubit>();
      final period = cubit.selectedPeriod;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    key: ValueKey(period.month),
                    initialValue: period.month,
                    decoration: const InputDecoration(labelText: 'الشهر'),
                    items: [
                      for (var m = 1; m <= 12; m++)
                        DropdownMenuItem(value: m, child: Text('$m')),
                    ],
                    onChanged: (m) {
                      if (m != null) cubit.selectPeriod(m, period.year);
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    key: ValueKey(period.year),
                    initialValue: '${period.year}',
                    decoration: const InputDecoration(
                      labelText: 'السنة',
                      helperText: '1900–9999',
                    ),
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: (text) {
                      final year = int.tryParse(text ?? '');
                      return year == null || year < 1900 || year > 9999
                          ? 'أدخل سنة من 1900 إلى 9999'
                          : null;
                    },
                    onChanged: (text) {
                      final year = int.tryParse(text);
                      if (year != null) cubit.selectPeriod(period.month, year);
                    },
                  ),
                ),
              ],
            ),
            TextButton(
              onPressed: () {
                final now = DateTime.now();
                cubit.selectPeriod(now.month, now.year);
              },
              child: const Text('مسح الفلاتر · الشهر الحالي'),
            ),
          ],
        ),
      );
    },
  );
}
