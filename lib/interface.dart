import 'package:flutter/material.dart';

const ink = Color(0xff211b32);
const paper = Color(0xfffaf7ef);
const orange = Color(0xffff774b);
const lime = Color(0xffccf773);
const muted = Color(0xff686372);
const rule = Color(0xffdcd7cd);

const units = {
  'eva': (name: 'Eva-01', series: 'Evangelion', color: Color(0xffac8ce9)),
  'gypsy': (
    name: 'Gipsy Danger',
    series: 'Pacific Rim',
    color: Color(0xff87b9d7),
  ),
  'sazabi': (name: 'Sazabi', series: 'Gundam', color: Color(0xffef9180)),
};

TextStyle label([Color color = muted]) => TextStyle(
  fontFamily: 'monospace',
  fontSize: 11,
  letterSpacing: 1.0,
  fontWeight: FontWeight.bold,
  color: color,
);

class SolveInput extends StatefulWidget {
  const SolveInput({super.key});
  @override
  State<SolveInput> createState() => _SolveInputState();
}

class _SolveInputState extends State<SolveInput> {
  final form = GlobalKey<FormState>();
  final numField = TextEditingController();
  final nameField = TextEditingController();
  String difficulty = 'Medium';

  @override
  void dispose() {
    numField.dispose();
    nameField.dispose();
    super.dispose();
  }

  void submit() {
    if (!form.currentState!.validate()) return;
    Navigator.pop(context, (
      number: int.parse(numField.text.trim()),
      name: nameField.text.trim(),
      difficulty: difficulty,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Log a solve',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      tooltip: 'Close',
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                TextFormField(
                  controller: numField,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Question number',
                    hintText: 'e.g. 42',
                  ),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  validator: (v) => (int.tryParse(v?.trim() ?? '') ?? 0) < 1
                      ? 'Enter a positive question number.'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: nameField,
                  decoration: const InputDecoration(
                    labelText: 'Question name',
                    hintText: 'e.g. Trapping Rain Water',
                  ),
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Enter a question name.'
                      : null,
                ),
                const SizedBox(height: 18),
                Text('DIFFICULTY', style: label()),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: [
                    for (final d in ['Easy', 'Medium', 'Hard'])
                      ButtonSegment(value: d, label: Text(d)),
                  ],
                  selected: {difficulty},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) =>
                      setState(() => difficulty = v.first),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: submit,
                  icon: const Icon(Icons.check),
                  label: const Text('Save solve'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
